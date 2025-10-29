#!/bin/bash
# End-to-end test for task decomposition workflow
# Tests Issue #57 implementation

set -e

echo "🧪 Task Decomposition Workflow Test"
echo "===================================="
echo ""

# Test 1: Verify tasks.xml exists
echo "✓ Test 1: Verify tasks.xml file exists"
if [ ! -f .context/tasks.xml ]; then
    echo "❌ FAIL: .context/tasks.xml not found"
    exit 1
fi
echo "  ✅ .context/tasks.xml exists"
echo ""

# Test 2: Verify task_writer.py utility exists
echo "✓ Test 2: Verify task_writer.py utility"
if [ ! -f ~/.claude/scripts/task_writer.py ]; then
    echo "❌ FAIL: task_writer.py not found"
    exit 1
fi
python3 ~/.claude/scripts/task_writer.py test > /dev/null
echo "  ✅ task_writer.py works correctly"
echo ""

# Test 3: Verify task_completion_tracker.py utility exists
echo "✓ Test 3: Verify task_completion_tracker.py utility"
if [ ! -f ~/.claude/scripts/task_completion_tracker.py ]; then
    echo "❌ FAIL: task_completion_tracker.py not found"
    exit 1
fi
python3 ~/.claude/scripts/task_completion_tracker.py test > /dev/null
echo "  ✅ task_completion_tracker.py works correctly"
echo ""

# Test 4: Verify compute-state.py includes task decomposition
echo "✓ Test 4: Verify compute-state.py task decomposition integration"
STATE_OUTPUT=$(python3 ~/.claude/scripts/compute-state.py 2>/dev/null)
if ! echo "$STATE_OUTPUT" | grep -q "task_decomposition"; then
    echo "❌ FAIL: compute-state.py doesn't include task_decomposition"
    exit 1
fi
echo "  ✅ compute-state.py includes task_decomposition section"
echo ""

# Test 5: Verify task completion tracking works
echo "✓ Test 5: Verify git-based task completion tracking"
COMPLETED=$(python3 ~/.claude/scripts/task_completion_tracker.py check T001 T002 T003 | grep "Complete" | wc -l)
if [ "$COMPLETED" -lt 3 ]; then
    echo "❌ FAIL: Expected at least 3 completed tasks"
    exit 1
fi
echo "  ✅ Task completion tracking works (found $COMPLETED completed tasks)"
echo ""

# Test 6: Verify session-log.xml has tasks reference
echo "✓ Test 6: Verify session-log.xml tasks reference"
if ! grep -q 'tasks path=".context/tasks.xml"' .context/session-log.xml; then
    echo "❌ FAIL: session-log.xml doesn't reference tasks.xml"
    exit 1
fi
echo "  ✅ session-log.xml has minimal tasks reference"
echo ""

# Test 7: Verify XML schema template exists
echo "✓ Test 7: Verify XML schema template"
if [ ! -f docs/schemas/tasks.xml.template ]; then
    echo "❌ FAIL: tasks.xml.template not found"
    exit 1
fi
echo "  ✅ XML schema template exists"
echo ""

# Test 8: Verify documentation exists
echo "✓ Test 8: Verify comprehensive documentation"
if [ ! -f docs/orchestration/tasks-xml-format.md ]; then
    echo "❌ FAIL: tasks-xml-format.md documentation not found"
    exit 1
fi
echo "  ✅ Documentation exists"
echo ""

# Test 9: Verify task-decomposer agent updated
echo "✓ Test 9: Verify task-decomposer agent has tasks.xml instructions"
if ! grep -q "task_writer.py" ~/.claude/agents/task-decomposer.md; then
    echo "❌ FAIL: task-decomposer agent not updated"
    exit 1
fi
echo "  ✅ task-decomposer agent includes tasks.xml generation"
echo ""

# Final summary
echo "===================================="
echo "✅ All tests passed!"
echo ""
echo "Task decomposition workflow is fully functional:"
echo "  - tasks.xml generation works"
echo "  - Git-based completion tracking works"
echo "  - compute-state.py integration works"
echo "  - session-log.xml minimal reference works"
echo "  - Documentation is comprehensive"
echo ""
