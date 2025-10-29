#!/bin/bash
# Integration test for hierarchical orchestration system
# Tests: orchestrator-manager.sh, compute-state.py, active-orchestrations.xml

set -euo pipefail

# Test configuration
TEST_DIR=$(mktemp -d)
TEST_STATE_FILE="$TEST_DIR/active-orchestrations.xml"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MANAGER_SCRIPT="$SCRIPT_DIR/scripts/orchestrator-manager.sh"
COMPUTE_STATE="$SCRIPT_DIR/scripts/compute-state.py"
TEMPLATE_FILE="$SCRIPT_DIR/.orchestration/active-orchestrations.xml"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Setup test environment
setup_test_env() {
    echo "Setting up test environment..."

    # Create test project directory structure
    mkdir -p "$TEST_DIR/.orchestration"

    # Copy template file
    if [ ! -f "$TEMPLATE_FILE" ]; then
        echo -e "${RED}❌ Template file not found: $TEMPLATE_FILE${NC}"
        exit 1
    fi

    cp "$TEMPLATE_FILE" "$TEST_DIR/.orchestration/active-orchestrations.xml"
    echo "✓ Copied template to test directory"

    # Update TEST_STATE_FILE to use the proper location
    TEST_STATE_FILE="$TEST_DIR/.orchestration/active-orchestrations.xml"

    # Verify required scripts exist
    if [ ! -f "$MANAGER_SCRIPT" ]; then
        echo -e "${RED}❌ orchestrator-manager.sh not found${NC}"
        exit 1
    fi

    if [ ! -f "$COMPUTE_STATE" ]; then
        echo -e "${RED}❌ compute-state.py not found${NC}"
        exit 1
    fi

    echo "✓ All required scripts found"
    echo ""
}

# Cleanup test environment
cleanup_test_env() {
    echo ""
    echo "Cleaning up test environment..."
    rm -rf "$TEST_DIR"
    echo "✓ Removed $TEST_DIR"
}

# Test helper functions
assert_equals() {
    local expected="$1"
    local actual="$2"
    local description="$3"

    TESTS_RUN=$((TESTS_RUN + 1))

    if [ "$expected" == "$actual" ]; then
        echo -e "${GREEN}✓${NC} $description"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}✗${NC} $description"
        echo -e "  Expected: $expected"
        echo -e "  Actual:   $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

assert_file_contains() {
    local file="$1"
    local pattern="$2"
    local description="$3"

    TESTS_RUN=$((TESTS_RUN + 1))

    if grep -q "$pattern" "$file" 2>/dev/null; then
        echo -e "${GREEN}✓${NC} $description"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}✗${NC} $description"
        echo -e "  Pattern not found: $pattern"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

assert_success() {
    local command="$1"
    local description="$2"

    TESTS_RUN=$((TESTS_RUN + 1))

    if eval "$command" > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC} $description"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}✗${NC} $description"
        echo -e "  Command failed: $command"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# Test 1: Verify initial state
test_initial_state() {
    echo "Test 1: Verify initial state"
    echo "----------------------------"

    assert_file_contains "$TEST_STATE_FILE" '<active-orchestrations version="1.0">' \
        "State file has correct root element"

    assert_file_contains "$TEST_STATE_FILE" '<max_concurrent>3</max_concurrent>' \
        "State file has max_concurrent limit"

    assert_file_contains "$TEST_STATE_FILE" '<total_spawned>0</total_spawned>' \
        "Initial total_spawned is 0"

    assert_file_contains "$TEST_STATE_FILE" '<orchestrations>' \
        "State file has orchestrations section"

    echo ""
}

# Test 2: Spawn operation
test_spawn_operation() {
    echo "Test 2: Spawn operation"
    echo "----------------------"

    # Note: orchestrator-manager.sh expects to be run from project root
    # and reads STATE_FILE from .orchestration/active-orchestrations.xml
    # So we need to run it from TEST_DIR
    (cd "$TEST_DIR" && bash "$MANAGER_SCRIPT" spawn 100) || true

    assert_file_contains "$TEST_STATE_FILE" 'issue="100"' \
        "Spawned orchestration has correct issue number"

    assert_file_contains "$TEST_STATE_FILE" 'status="active"' \
        "Spawned orchestration has active status"

    assert_file_contains "$TEST_STATE_FILE" 'phase="discussion"' \
        "Spawned orchestration starts in discussion phase"

    # Check that metadata section was created
    assert_file_contains "$TEST_STATE_FILE" '<metadata>' \
        "Orchestration has metadata section"

    echo ""
}

# Test 3: Update operation
test_update_operation() {
    echo "Test 3: Update operation"
    echo "----------------------"

    # Update progress
    bash "$MANAGER_SCRIPT" update \
        --state-file "$TEST_STATE_FILE" \
        --issue 100 \
        --phase execute \
        --tasks-completed 3 \
        --tasks-total 5 \
        --current-task "Implement feature X"

    assert_file_contains "$TEST_STATE_FILE" 'phase="execute"' \
        "Updated phase to execute"

    assert_file_contains "$TEST_STATE_FILE" '<tasks_completed>3</tasks_completed>' \
        "Updated tasks_completed"

    assert_file_contains "$TEST_STATE_FILE" '<tasks_total>5</tasks_total>' \
        "Updated tasks_total"

    assert_file_contains "$TEST_STATE_FILE" '<current_task>Implement feature X</current_task>' \
        "Updated current_task"

    assert_file_contains "$TEST_STATE_FILE" '<percent_complete>60</percent_complete>' \
        "Calculated correct percent_complete"

    echo ""
}

# Test 4: Complete operation
test_complete_operation() {
    echo "Test 4: Complete operation"
    echo "-------------------------"

    # Complete orchestration
    bash "$MANAGER_SCRIPT" complete \
        --state-file "$TEST_STATE_FILE" \
        --issue 100 \
        --pr-number 101 \
        --outcome success \
        --cycle-time-minutes 120

    # Should be moved to history
    if grep -q 'issue="100"' "$TEST_STATE_FILE" | grep -q '<orchestrations>'; then
        echo -e "${RED}✗${NC} Orchestration should be removed from active section"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_FAILED=$((TESTS_FAILED + 1))
    else
        echo -e "${GREEN}✓${NC} Orchestration removed from active section"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_PASSED=$((TESTS_PASSED + 1))
    fi

    assert_file_contains "$TEST_STATE_FILE" 'pr_number="101"' \
        "Completed orchestration has PR number in history"

    assert_file_contains "$TEST_STATE_FILE" 'cycle_time_minutes="120"' \
        "Completed orchestration has cycle time in history"

    assert_file_contains "$TEST_STATE_FILE" '<total_completed>1</total_completed>' \
        "Metrics updated with completion"

    echo ""
}

# Test 5: Compute project state
test_compute_project_state() {
    echo "Test 5: Compute project state"
    echo "----------------------------"

    # First spawn a few orchestrations for capacity test
    bash "$MANAGER_SCRIPT" spawn \
        --state-file "$TEST_STATE_FILE" \
        --issue 200 \
        --title "Issue 200" \
        --priority medium \
        --worktree "worktrees/issue-200" \
        --labels "test"

    bash "$MANAGER_SCRIPT" spawn \
        --state-file "$TEST_STATE_FILE" \
        --issue 201 \
        --title "Issue 201" \
        --priority low \
        --worktree "worktrees/issue-201" \
        --labels "test"

    # Run compute-state.py at project level (file path is positional, not --state-file flag)
    output=$(python3 "$COMPUTE_STATE" --level=project "$TEST_STATE_FILE" 2>&1)

    # Check active_orchestrations array length is 2
    active_count=$(echo "$output" | python3 -c "import sys, json; data=json.load(sys.stdin); print(len(data['active_orchestrations']))" 2>/dev/null || echo "0")
    if [ "$active_count" = "2" ]; then
        echo -e "${GREEN}✓${NC} Compute state reports 2 active orchestrations"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗${NC} Compute state did not report correct active count (got $active_count)"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi

    # Check capacity.available is 1
    if echo "$output" | grep -q '"available": 1'; then
        echo -e "${GREEN}✓${NC} Compute state reports 1 available capacity"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗${NC} Compute state did not report correct available capacity"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi

    echo ""
}

# Test 6: Status operation
test_status_operation() {
    echo "Test 6: Status operation"
    echo "----------------------"

    output=$(bash "$MANAGER_SCRIPT" status --state-file "$TEST_STATE_FILE" 2>&1)

    if echo "$output" | grep -q "Currently active: 2"; then
        echo -e "${GREEN}✓${NC} Status shows correct active count"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗${NC} Status did not show correct active count"
        echo -e "  Output: $output"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi

    if echo "$output" | grep -q "#200"; then
        echo -e "${GREEN}✓${NC} Status lists issue #200"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗${NC} Status did not list issue #200"
        echo -e "  Output: $output"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi

    echo ""
}

# Test 7: Capacity enforcement
test_capacity_enforcement() {
    echo "Test 7: Capacity enforcement"
    echo "---------------------------"

    # First spawn 3rd orchestration (should succeed)
    bash "$MANAGER_SCRIPT" spawn \
        --state-file "$TEST_STATE_FILE" \
        --issue 202 \
        --title "Issue 202" \
        --priority high \
        --worktree "worktrees/issue-202" \
        --labels "test" 2>&1 || true

    # Verify 3rd orchestration was added
    if grep -q 'issue="202"' "$TEST_STATE_FILE"; then
        echo -e "${GREEN}✓${NC} 3rd orchestration spawned successfully"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗${NC} 3rd orchestration failed to spawn"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi

    # Now try to spawn 4th orchestration (should fail with 3 max)
    output=$(bash "$MANAGER_SCRIPT" spawn \
        --state-file "$TEST_STATE_FILE" \
        --issue 203 \
        --title "Issue 203" \
        --priority high \
        --worktree "worktrees/issue-203" \
        --labels "test" 2>&1 || true)

    # Verify orchestration was NOT added
    if ! grep -q 'issue="203"' "$TEST_STATE_FILE"; then
        echo -e "${GREEN}✓${NC} Capacity limit enforced (rejected 4th orchestration)"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗${NC} Capacity limit not enforced (accepted 4th orchestration)"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi

    # Verify error message
    if echo "$output" | grep -q "At capacity"; then
        echo -e "${GREEN}✓${NC} Capacity error message shown"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗${NC} No capacity error message"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi

    echo ""
}

# Main test execution
main() {
    echo "========================================="
    echo "Hierarchical Orchestration Integration Test"
    echo "========================================="
    echo ""

    setup_test_env

    # Run all tests
    test_initial_state
    test_spawn_operation
    test_update_operation
    test_complete_operation
    test_compute_project_state
    test_status_operation
    test_capacity_enforcement

    # Print summary
    echo "========================================="
    echo "Test Summary"
    echo "========================================="
    echo "Tests run:    $TESTS_RUN"
    echo -e "Tests passed: ${GREEN}$TESTS_PASSED${NC}"

    if [ $TESTS_FAILED -gt 0 ]; then
        echo -e "Tests failed: ${RED}$TESTS_FAILED${NC}"
    else
        echo -e "Tests failed: $TESTS_FAILED"
    fi

    if [ $TESTS_FAILED -eq 0 ]; then
        echo -e "\n${GREEN}✓ All tests passed!${NC}"
        cleanup_test_env
        exit 0
    else
        echo -e "\n${RED}✗ Some tests failed${NC}"
        echo "Test state file preserved at: $TEST_STATE_FILE"
        exit 1
    fi
}

# Run main test suite
main "$@"
