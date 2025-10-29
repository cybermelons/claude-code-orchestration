#!/bin/bash
# Test suite for pre-edit logging hook

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
HOOK_PATH="$REPO_ROOT/hooks/pre-edit.sh"

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Helper functions
pass() {
    echo -e "${GREEN}✓ $1${NC}"
    ((TESTS_PASSED++))
    ((TESTS_RUN++))
}

fail() {
    echo -e "${RED}✗ $1${NC}"
    echo -e "${RED}  $2${NC}"
    ((TESTS_FAILED++))
    ((TESTS_RUN++))
}

info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

# Setup test environment
setup_test_worktree() {
    TEST_WORKTREE="/tmp/test-issue-99-pre-edit-hook-$$"
    mkdir -p "$TEST_WORKTREE/worktrees/issue-99/.orchestration"
    cd "$TEST_WORKTREE/worktrees/issue-99"

    # Create minimal session-log.xml
    cat > .orchestration/session-log.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<issue-session>
  <metadata>
    <issue-number>99</issue-number>
  </metadata>
  <tasks>
    <task id="T1" status="in_progress">
      <assign>Test task T1</assign>
    </task>
    <task id="T2" status="pending">
      <assign>Test task T2</assign>
    </task>
  </tasks>
</issue-session>
EOF
}

cleanup_test_worktree() {
    cd /tmp
    rm -rf "$TEST_WORKTREE"
}

# Run tests
echo "========================================="
echo "Pre-Edit Hook Test Suite"
echo "========================================="
echo ""

# Test 1: Hook exists and is executable
info "Test 1: Hook file exists and is executable"
if [ -f "$HOOK_PATH" ]; then
    if [ -x "$HOOK_PATH" ]; then
        pass "Hook is executable"
    else
        fail "Hook exists but is not executable" "Run: chmod +x $HOOK_PATH"
    fi
else
    fail "Hook file not found" "Expected at: $HOOK_PATH"
fi

# Test 2: Hook runs successfully in worktree
info "Test 2: Hook runs in issue worktree"
setup_test_worktree
export EDIT_FILE_PATH="test-file.txt"
if bash "$HOOK_PATH" >/dev/null 2>&1; then
    if [ -f .orchestration/edit-log.xml ]; then
        pass "Hook creates edit-log.xml"
    else
        fail "Hook ran but didn't create edit-log.xml" "Check hook implementation"
    fi
else
    fail "Hook failed to run" "Exit code: $?"
fi
cleanup_test_worktree

# Test 3: Hook logs file path correctly
info "Test 3: Hook logs file path"
setup_test_worktree
export EDIT_FILE_PATH="agents/test-agent.md"
bash "$HOOK_PATH" >/dev/null 2>&1
if grep -q 'file="agents/test-agent.md"' .orchestration/edit-log.xml; then
    pass "File path logged correctly"
else
    fail "File path not logged correctly" "Expected: agents/test-agent.md"
fi
cleanup_test_worktree

# Test 4: Hook captures task context
info "Test 4: Hook captures task context"
setup_test_worktree
export EDIT_FILE_PATH="test.txt"
bash "$HOOK_PATH" >/dev/null 2>&1
if grep -q 'task="T1: Test task T1"' .orchestration/edit-log.xml; then
    pass "Task context captured"
else
    fail "Task context not captured" "Expected: T1: Test task T1"
fi
cleanup_test_worktree

# Test 5: Hook handles missing session-log.xml
info "Test 5: Hook handles missing session-log.xml"
setup_test_worktree
rm .orchestration/session-log.xml
export EDIT_FILE_PATH="test.txt"
if bash "$HOOK_PATH" >/dev/null 2>&1; then
    if grep -q 'task="none"' .orchestration/edit-log.xml; then
        pass "Fallback to task='none' when session-log missing"
    else
        fail "Didn't fallback correctly" "Should log task='none'"
    fi
else
    fail "Hook failed with missing session-log.xml" "Should be non-blocking"
fi
cleanup_test_worktree

# Test 6: Hook skips outside worktree
info "Test 6: Hook skips when not in worktree"
cd /tmp
export EDIT_FILE_PATH="test.txt"
bash "$HOOK_PATH" >/dev/null 2>&1
EXIT_CODE=$?
if [ $EXIT_CODE -eq 0 ] && [ ! -f .orchestration/edit-log.xml ]; then
    pass "Hook skips execution outside worktree"
else
    fail "Hook should skip outside worktree" "Created log in wrong location"
fi

# Test 7: Multiple edits append correctly
info "Test 7: Multiple edits append to log"
setup_test_worktree
export EDIT_FILE_PATH="file1.txt"
bash "$HOOK_PATH" >/dev/null 2>&1
export EDIT_FILE_PATH="file2.txt"
bash "$HOOK_PATH" >/dev/null 2>&1
export EDIT_FILE_PATH="file3.txt"
bash "$HOOK_PATH" >/dev/null 2>&1

EDIT_COUNT=$(grep -c '<edit ' .orchestration/edit-log.xml)
if [ "$EDIT_COUNT" -eq 3 ]; then
    pass "Multiple edits appended correctly"
else
    fail "Edit count mismatch" "Expected: 3, Got: $EDIT_COUNT"
fi
cleanup_test_worktree

# Test 8: Hook always exits 0 (non-blocking)
info "Test 8: Hook is non-blocking (always exits 0)"
setup_test_worktree
# Simulate error condition - corrupt session-log
echo "INVALID XML" > .orchestration/session-log.xml
export EDIT_FILE_PATH="test.txt"
bash "$HOOK_PATH" >/dev/null 2>&1
EXIT_CODE=$?
if [ $EXIT_CODE -eq 0 ]; then
    pass "Hook exits 0 even with errors"
else
    fail "Hook returned non-zero exit code" "Exit code: $EXIT_CODE"
fi
cleanup_test_worktree

# Summary
echo ""
echo "========================================="
echo "Test Summary"
echo "========================================="
echo "Tests run:    $TESTS_RUN"
echo -e "${GREEN}Tests passed: $TESTS_PASSED${NC}"
echo -e "${RED}Tests failed: $TESTS_FAILED${NC}"
echo ""

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ All tests passed!${NC}"
    exit 0
else
    echo -e "${RED}✗ Some tests failed${NC}"
    exit 1
fi
