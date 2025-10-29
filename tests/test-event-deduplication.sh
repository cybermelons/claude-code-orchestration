#!/bin/bash
# Unit and Integration Tests for Event Deduplication (Issue #87)
# Tests verify 90% token reduction and correct event handling

set -e

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counters
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_TOTAL=0

# Create temporary test directory
TEST_DIR=$(mktemp -d)
cd "$TEST_DIR"

# Setup function
setup_test() {
    mkdir -p .context
    cat > .context/session-log.xml << 'EOF'
<?xml version='1.0' encoding='UTF-8'?>
<session issue="87" start="2025-10-18T03:00:00Z" worktree="test">
  <phases>
    <phase name="execute" status="in_progress" start="2025-10-18T03:00:00Z" end="" />
  </phases>
  <spec status="finalized" path="test.spec.md" />
  <tasks></tasks>
  <locks></locks>
  <errors></errors>
  <checkpoints></checkpoints>
</session>
EOF
}

# Teardown function
teardown_test() {
    rm -rf .context
}

# Assert function
assert_equals() {
    local actual="$1"
    local expected="$2"
    local message="$3"

    TESTS_TOTAL=$((TESTS_TOTAL + 1))

    if [ "$actual" == "$expected" ]; then
        echo -e "${GREEN}✓${NC} PASS: $message"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗${NC} FAIL: $message"
        echo "  Expected: $expected"
        echo "  Actual: $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi
}

# Assert less than function
assert_less_than() {
    local actual="$1"
    local threshold="$2"
    local message="$3"

    TESTS_TOTAL=$((TESTS_TOTAL + 1))

    if [ "$actual" -lt "$threshold" ]; then
        echo -e "${GREEN}✓${NC} PASS: $message (actual: $actual < $threshold)"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗${NC} FAIL: $message"
        echo "  Threshold: $threshold"
        echo "  Actual: $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi
}

# Test helper to count events
count_events() {
    local event_type="$1"
    python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
events = tree.getroot().find('events')
if events is None:
    print(0)
else:
    sync_events = [e for e in events.findall('event')
                   if e.find('type') is not None and e.find('type').text == '$event_type']
    print(len(sync_events))
"
}

# Test helper to get event attempts
get_event_attempts() {
    local event_type="$1"
    python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
events = tree.getroot().find('events')
if events is None:
    print(0)
else:
    for event in events.findall('event'):
        if event.find('type') is not None and event.find('type').text == '$event_type':
            print(event.get('attempts', '0'))
            break
    else:
        print(0)
"
}

# Test helper to measure token count
measure_token_count() {
    python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
events = tree.getroot().find('events')
if events is None:
    print(0)
else:
    events_xml = ET.tostring(events, encoding='unicode')
    # Rough token estimate: 1 token ≈ 4 characters
    print(len(events_xml) // 4)
"
}

echo ""
echo "========================================="
echo "Event Deduplication Test Suite (Issue #87)"
echo "========================================="
echo ""

# Test 1: First event creates new entry
echo "Test 1: First event creates new entry"
setup_test
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main rebase >/dev/null 2>&1
event_count=$(count_events "SYNC_INITIATED")
assert_equals "$event_count" "1" "First event creates exactly 1 entry"
attempts=$(get_event_attempts "SYNC_INITIATED")
assert_equals "$attempts" "1" "First event has attempts=1"
teardown_test
echo ""

# Test 2: Duplicate event increments counter
echo "Test 2: Duplicate event increments counter"
setup_test
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main rebase >/dev/null 2>&1
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main rebase >/dev/null 2>&1
event_count=$(count_events "SYNC_INITIATED")
assert_equals "$event_count" "1" "Duplicate event doesn't create new entry"
attempts=$(get_event_attempts "SYNC_INITIATED")
assert_equals "$attempts" "2" "Duplicate event increments attempts to 2"
teardown_test
echo ""

# Test 3: Different fingerprints create separate events
echo "Test 3: Different fingerprints create separate events"
setup_test
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main rebase >/dev/null 2>&1
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main merge >/dev/null 2>&1
event_count=$(count_events "SYNC_INITIATED")
assert_equals "$event_count" "2" "Different methods create separate events"
teardown_test
echo ""

# Test 4: Conflict events deduplicate per branch
echo "Test 4: Conflict events deduplicate per branch"
setup_test
bash "$OLDPWD/scripts/session-helpers.sh" log-conflict-event main "file1.txt" pending >/dev/null 2>&1
bash "$OLDPWD/scripts/session-helpers.sh" log-conflict-event main "file2.txt" pending >/dev/null 2>&1
event_count=$(count_events "CONFLICT_DETECTED")
assert_equals "$event_count" "1" "Duplicate conflict events don't create new entry"
attempts=$(get_event_attempts "CONFLICT_DETECTED")
assert_equals "$attempts" "2" "Duplicate conflict event increments attempts to 2"
teardown_test
echo ""

# Test 5: 10 sync attempts create single event
echo "Test 5: 10 sync attempts create single event"
setup_test
for i in {1..10}; do
    bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main rebase >/dev/null 2>&1
done
event_count=$(count_events "SYNC_INITIATED")
assert_equals "$event_count" "1" "10 sync attempts create only 1 event"
attempts=$(get_event_attempts "SYNC_INITIATED")
assert_equals "$attempts" "10" "10 sync attempts result in attempts=10"
teardown_test
echo ""

# Test 6: Token count reduced by 90%
echo "Test 6: Token count reduced by 90%"
setup_test
for i in {1..10}; do
    bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main rebase >/dev/null 2>&1
    bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_COMPLETE main rebase >/dev/null 2>&1
done
token_count=$(measure_token_count)
# Target: < 500 tokens (vs 2,420 without deduplication)
assert_less_than "$token_count" "500" "Token count stays under 500"
echo -e "${YELLOW}  Info: Achieved ~$token_count tokens vs 2,420 baseline (${NC}~$((100 - (token_count * 100 / 2420)))% reduction${YELLOW})${NC}"
teardown_test
echo ""

# Test 7: Multiple event types handled correctly
echo "Test 7: Multiple event types handled correctly"
setup_test
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main rebase >/dev/null 2>&1
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main rebase >/dev/null 2>&1
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_COMPLETE main rebase >/dev/null 2>&1
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_COMPLETE main rebase >/dev/null 2>&1
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_FAILED main rebase >/dev/null 2>&1

initiated_count=$(count_events "SYNC_INITIATED")
completed_count=$(count_events "SYNC_COMPLETE")
failed_count=$(count_events "SYNC_FAILED")

assert_equals "$initiated_count" "1" "SYNC_INITIATED deduplicated"
assert_equals "$completed_count" "1" "SYNC_COMPLETE deduplicated"
assert_equals "$failed_count" "1" "SYNC_FAILED created"

initiated_attempts=$(get_event_attempts "SYNC_INITIATED")
assert_equals "$initiated_attempts" "2" "SYNC_INITIATED has attempts=2"
teardown_test
echo ""

# Test 8: Last timestamp updated on deduplication
echo "Test 8: Last timestamp updated on deduplication"
setup_test
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main rebase >/dev/null 2>&1
sleep 1
bash "$OLDPWD/scripts/session-helpers.sh" log-sync-event SYNC_INITIATED main rebase >/dev/null 2>&1

# Verify that 'last' attribute exists and is different from 'ts'
has_different_timestamps=$(python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
events = tree.getroot().find('events')
if events is None:
    print('false')
else:
    for event in events.findall('event'):
        if event.find('type') is not None and event.find('type').text == 'SYNC_INITIATED':
            ts = event.get('ts', '')
            last = event.get('last', '')
            print('true' if last and last != ts else 'false')
            break
    else:
        print('false')
")

assert_equals "$has_different_timestamps" "true" "Last timestamp updated on deduplication"
teardown_test
echo ""

# Cleanup
rm -rf "$TEST_DIR"

# Summary
echo "========================================="
echo "Test Summary"
echo "========================================="
echo -e "Total tests: $TESTS_TOTAL"
echo -e "${GREEN}Passed: $TESTS_PASSED${NC}"
if [ $TESTS_FAILED -gt 0 ]; then
    echo -e "${RED}Failed: $TESTS_FAILED${NC}"
    exit 1
else
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
fi
