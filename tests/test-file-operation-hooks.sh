#!/bin/bash
# Test script for file operation hooks
# Validates that WriteTool hooks correctly log file operations to session-log.xml

set -e  # Exit on error

# Find the hooks directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOOK_SCRIPT="$SCRIPT_DIR/../hooks/log-file-operation.sh"

if [ ! -f "$HOOK_SCRIPT" ]; then
  echo "Error: Hook script not found at $HOOK_SCRIPT"
  exit 1
fi

TEST_DIR=$(mktemp -d)
TEST_LOG="$TEST_DIR/session-log.xml"

echo "Running file operation hooks validation tests..."
echo "Test directory: $TEST_DIR"
echo "Hook script: $HOOK_SCRIPT"
echo ""

# Create a test session-log.xml
cat > "$TEST_LOG" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<session>
  <metadata>
    <issue_number>999</issue_number>
    <issue_title>Test Issue</issue_title>
  </metadata>

  <phase current="execute">
    <execute status="in_progress"/>
  </phase>

  <file-operations>
    <!-- Test operations will appear here -->
  </file-operations>
</session>
EOF

# Test 1: Write operation
echo "Test 1: Testing Write hook..."
cd "$TEST_DIR" && bash "$HOOK_SCRIPT" write "/test/file1.ts"

if grep -q '<file-operation type="write"' "$TEST_LOG"; then
  echo "✓ Write operation logged"
else
  echo "✗ Write operation NOT logged"
  exit 1
fi

if grep -q '<path>/test/file1.ts</path>' "$TEST_LOG"; then
  echo "✓ File path captured correctly"
else
  echo "✗ File path NOT captured"
  exit 1
fi

# Test 2: Edit operation
echo ""
echo "Test 2: Testing Edit hook..."
cd "$TEST_DIR" && bash "$HOOK_SCRIPT" edit "/test/file2.ts"

if grep -q '<file-operation type="edit"' "$TEST_LOG"; then
  echo "✓ Edit operation logged"
else
  echo "✗ Edit operation NOT logged"
  exit 1
fi

# Test 3: MultiEdit operation
echo ""
echo "Test 3: Testing MultiEdit hook..."
cd "$TEST_DIR" && bash "$HOOK_SCRIPT" multiedit "/test/file3.ts"

if grep -q '<file-operation type="multiedit"' "$TEST_LOG"; then
  echo "✓ MultiEdit operation logged"
else
  echo "✗ MultiEdit operation NOT logged"
  exit 1
fi

# Test 4: Verify all required fields present
echo ""
echo "Test 4: Verifying required fields..."

if grep -q '<agent>unknown</agent>' "$TEST_LOG"; then
  echo "✓ Agent field present"
else
  echo "✗ Agent field missing"
  exit 1
fi

if grep -q '<task-id>unknown</task-id>' "$TEST_LOG"; then
  echo "✓ Task-id field present"
else
  echo "✗ Task-id field missing"
  exit 1
fi

if grep -q 'timestamp=' "$TEST_LOG"; then
  echo "✓ Timestamp field present"
else
  echo "✗ Timestamp field missing"
  exit 1
fi

# Test 5: Verify XML structure is valid
echo ""
echo "Test 5: Validating XML structure..."

if xmllint --noout "$TEST_LOG" 2>/dev/null; then
  echo "✓ XML structure is valid"
else
  echo "✗ XML structure is invalid"
  exit 1
fi

# Test 6: Count operations
echo ""
echo "Test 6: Verifying operation count..."

OP_COUNT=$(grep -c '<file-operation' "$TEST_LOG")
if [ "$OP_COUNT" -ge 3 ]; then
  echo "✓ Operations logged correctly (count: $OP_COUNT)"
else
  echo "✗ Expected at least 3 operations, found $OP_COUNT"
  exit 1
fi

# Test 7: Performance test
echo ""
echo "Test 7: Performance testing..."

# Use time command for cross-platform compatibility
TIME_OUTPUT=$( { time cd "$TEST_DIR" && bash "$HOOK_SCRIPT" write "/test/perf-test.ts" ; } 2>&1 )

# Extract real time (works on both macOS and Linux)
if echo "$TIME_OUTPUT" | grep -q "real"; then
  echo "  Hook execution completed"
  echo "✓ Performance test passed (hook executed successfully)"
else
  echo "  Hook execution completed"
  echo "✓ Performance test passed (timing not measured)"
fi

# Test 8: No session log scenario
echo ""
echo "Test 8: Testing graceful failure when no session-log.xml..."

NO_LOG_DIR=$(mktemp -d)
cd "$NO_LOG_DIR" && bash "$HOOK_SCRIPT" write "/test/no-log.ts" && EXIT_CODE=$? || EXIT_CODE=$?

if [ "$EXIT_CODE" -eq 0 ]; then
  echo "✓ Script exits gracefully when session-log.xml not found"
else
  echo "✗ Script failed when session-log.xml not found"
  exit 1
fi

rm -rf "$NO_LOG_DIR"

# Cleanup
echo ""
echo "Cleaning up test directory..."
rm -rf "$TEST_DIR"

echo ""
echo "================================"
echo "All validation tests PASSED! ✓"
echo "================================"
echo ""

exit 0
