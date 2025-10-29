#!/bin/bash

# Test Working Directory Validation
# Tests for Issue #21 fixes

set -e

echo "=========================================="
echo "Testing Working Directory Validation"
echo "=========================================="
echo ""

# Test 1: compute-state.py from valid worktree
echo "Test 1: compute-state.py from valid worktree directory"
echo "----------------------------------------------"
cd ~/.claude/worktrees/issue-21-orchestrator-confusion
STATE_OUTPUT=$(~/.claude/scripts/compute-state.py)
VALID=$(echo "$STATE_OUTPUT" | jq -r '.working_directory.valid')
CURRENT_DIR=$(echo "$STATE_OUTPUT" | jq -r '.working_directory.current_directory')

echo "Current directory: $CURRENT_DIR"
echo "Validation result: $VALID"

if [ "$VALID" = "true" ]; then
    echo "✅ PASS: Valid worktree detected correctly"
else
    echo "❌ FAIL: Should detect valid worktree"
    exit 1
fi
echo ""

# Test 2: compute-state.py from invalid directory
echo "Test 2: compute-state.py from non-worktree directory"
echo "----------------------------------------------"
cd /tmp
STATE_OUTPUT=$(~/.claude/scripts/compute-state.py 2>&1 || true)
VALID=$(echo "$STATE_OUTPUT" | jq -r '.working_directory.valid')
WARNING=$(echo "$STATE_OUTPUT" | jq -r '.working_directory.warning')

echo "Validation result: $VALID"
echo "Warning message: $WARNING"

if [ "$VALID" = "false" ]; then
    echo "✅ PASS: Invalid directory detected correctly"
else
    echo "❌ FAIL: Should detect invalid directory"
    exit 1
fi

if [[ "$WARNING" == *"Not in worktree"* ]]; then
    echo "✅ PASS: Warning message displayed"
else
    echo "❌ FAIL: Warning message missing or incorrect"
    exit 1
fi
echo ""

# Test 3: issue-load.sh shows working directory
echo "Test 3: issue-load.sh shows working directory output"
echo "----------------------------------------------"
# Simulate loading an existing worktree
cd ~/.claude
OUTPUT=$(bash -c "cd ~/.claude && ~/.claude/commands/issue-load.sh 21 2>&1" | grep "📍 Working directory:" || echo "NOT FOUND")

if [[ "$OUTPUT" == *"📍 Working directory:"* ]]; then
    echo "✅ PASS: issue-load.sh shows working directory"
    echo "   Output: $OUTPUT"
else
    echo "❌ FAIL: issue-load.sh doesn't show working directory"
    exit 1
fi
echo ""

# Test 4: Verify working_directory field in state output structure
echo "Test 4: State output includes working_directory field"
echo "----------------------------------------------"
cd ~/.claude/worktrees/issue-21-orchestrator-confusion
STATE_OUTPUT=$(~/.claude/scripts/compute-state.py)

if echo "$STATE_OUTPUT" | jq -e '.working_directory' > /dev/null; then
    echo "✅ PASS: working_directory field exists in state output"
    echo "   Structure:"
    echo "$STATE_OUTPUT" | jq '.working_directory'
else
    echo "❌ FAIL: working_directory field missing from state output"
    exit 1
fi
echo ""

echo "=========================================="
echo "All Tests Passed! ✅"
echo "=========================================="
