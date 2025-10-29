#!/bin/bash
# Comprehensive test suite for enforcement pipeline
# Tests hook enforcement, event validation, and end-to-end pipeline flow

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test configuration
TEST_DIR="/tmp/claude-enforcement-tests"
CLAUDE_DIR="/home/cybermelon/.claude"
HOOK_SCRIPT="$CLAUDE_DIR/hooks/enforce-pipeline.sh"
TEST_RESULTS=()
TEST_COUNT=0
PASS_COUNT=0
FAIL_COUNT=0

# Utility functions
log() {
    echo -e "${BLUE}[TEST]${NC} $1"
}

success() {
    echo -e "${GREEN}✓ PASS:${NC} $1"
    TEST_RESULTS+=("PASS: $1")
    ((PASS_COUNT++))
}

fail() {
    echo -e "${RED}✗ FAIL:${NC} $1"
    TEST_RESULTS+=("FAIL: $1")
    ((FAIL_COUNT++))
}

warn() {
    echo -e "${YELLOW}⚠ WARN:${NC} $1"
}

run_test() {
    ((TEST_COUNT++))
    local test_name="$1"
    local test_func="$2"

    log "Running test $TEST_COUNT: $test_name"

    # Run test function and capture result
    local test_result=0
    $test_func || test_result=$?

    if [[ $test_result -eq 0 ]]; then
        success "$test_name"
    else
        fail "$test_name"
    fi
    echo
}

# Setup test environment
setup_test_env() {
    log "Setting up test environment..."
    
    # Clean up any existing test directory
    rm -rf "$TEST_DIR"
    mkdir -p "$TEST_DIR"
    
    # Verify hook script exists
    if [[ ! -f "$HOOK_SCRIPT" ]]; then
        echo -e "${RED}ERROR:${NC} Hook script not found at $HOOK_SCRIPT"
        exit 1
    fi
    
    # Make hook executable
    chmod +x "$HOOK_SCRIPT"
    
    log "Test environment ready at $TEST_DIR"
}

# Create mock worktree with session log
create_mock_worktree() {
    local worktree_dir="$1"
    local events="$2"  # Space-separated list of events to include
    
    mkdir -p "$worktree_dir/.context"
    
    cat > "$worktree_dir/.context/session-log.xml" <<EOF
<?xml version='1.0' encoding='UTF-8'?>
<session issue="999" start="2025-09-29T20:00:00Z" worktree="test-worktree">
  <phases>
    <phase name="discussion" status="completed" start="2025-09-29T20:00:00Z" end="2025-09-29T20:30:00Z" />
    <phase name="execute" status="completed" start="2025-09-29T20:30:00Z" end="2025-09-29T21:00:00Z" />
  </phases>
  
  <spec status="finalized" path="docs/specs/test.spec.md" />
  
  <tasks>
EOF

    # Add events to session log
    for event in $events; do
        case $event in
            "COMPACT_COMPLETE")
                echo "    <task id=\"T001\" status=\"completed\"><complete ts=\"2025-09-29T21:30:00Z\">COMPACT_COMPLETE: Test compaction complete</complete></task>" >> "$worktree_dir/.context/session-log.xml"
                ;;
            "MERGE_COMPLETE")
                echo "    <task id=\"T002\" status=\"completed\"><complete ts=\"2025-09-29T22:00:00Z\">MERGE_COMPLETE: Test merge complete</complete></task>" >> "$worktree_dir/.context/session-log.xml"
                ;;
        esac
    done
    
    cat >> "$worktree_dir/.context/session-log.xml" <<EOF
  </tasks>
  
  <locks></locks>
  <errors></errors>
  <checkpoints></checkpoints>
</session>
EOF
}

# Test framework functions
test_hook_with_command() {
    local worktree_dir="$1"
    local command="$2"
    local expected_exit_code="$3"
    
    # Set up environment for the hook
    export CLAUDE_CODE_TOOL_INPUT="{\"command\": \"$command\"}"
    
    # Change to worktree directory and run hook
    cd "$worktree_dir"
    
    # Run the hook and capture exit code
    local exit_code=0
    "$HOOK_SCRIPT" || exit_code=$?
    
    # Clean up environment
    unset CLAUDE_CODE_TOOL_INPUT
    
    # Return to original directory
    cd "$TEST_DIR"
    
    # Check if exit code matches expected
    [[ $exit_code -eq $expected_exit_code ]]
}

# Test functions
test_block_gh_pr_merge_without_compaction() {
    local test_dir="$TEST_DIR/test1"
    create_mock_worktree "$test_dir" ""

    # Should block (exit code 1) because no COMPACT_COMPLETE event
    test_hook_with_command "$test_dir" "gh pr merge --squash" 1
    return $?
}

test_allow_gh_pr_merge_with_compaction() {
    local test_dir="$TEST_DIR/test2"
    create_mock_worktree "$test_dir" "COMPACT_COMPLETE"
    
    # Should allow (exit code 0) because COMPACT_COMPLETE event exists
    test_hook_with_command "$test_dir" "gh pr merge --squash" 0
}

test_block_git_worktree_remove_without_merge() {
    local test_dir="$TEST_DIR/test3"
    create_mock_worktree "$test_dir" "COMPACT_COMPLETE"
    
    # Should block (exit code 1) because no MERGE_COMPLETE event
    test_hook_with_command "$test_dir" "git worktree remove /path/to/worktree" 1
}

test_allow_git_worktree_remove_with_merge() {
    local test_dir="$TEST_DIR/test4"
    create_mock_worktree "$test_dir" "COMPACT_COMPLETE MERGE_COMPLETE"
    
    # Should allow (exit code 0) because MERGE_COMPLETE event exists
    test_hook_with_command "$test_dir" "git worktree remove /path/to/worktree" 0
}

test_block_direct_gh_issue_close() {
    local test_dir="$TEST_DIR/test5"
    create_mock_worktree "$test_dir" "COMPACT_COMPLETE MERGE_COMPLETE"
    
    # Should always block direct gh issue close
    test_hook_with_command "$test_dir" "gh issue close 123" 1
}

test_no_enforcement_outside_worktree() {
    # Test that hook doesn't enforce when not in a worktree context
    mkdir -p "$TEST_DIR/test6"
    cd "$TEST_DIR/test6"
    
    export CLAUDE_CODE_TOOL_INPUT="{\"command\": \"gh pr merge --squash\"}"
    
    local exit_code=0
    "$HOOK_SCRIPT" || exit_code=$?
    
    unset CLAUDE_CODE_TOOL_INPUT
    cd "$TEST_DIR"
    
    # Should allow (exit code 0) because no session-log.xml exists
    [[ $exit_code -eq 0 ]]
}

test_event_parsing_validation() {
    # Test that events are properly parsed from session log
    local test_dir="$TEST_DIR/test7"
    
    # Create session log with malformed XML
    mkdir -p "$test_dir/.context"
    cat > "$test_dir/.context/session-log.xml" <<EOF
<?xml version='1.0' encoding='UTF-8'?>
<session>
  <tasks>
    <task>COMPACT_COMPLETE: Malformed but contains event</task>
  </tasks>
</session>
EOF
    
    # Should allow because COMPACT_COMPLETE text is found
    test_hook_with_command "$test_dir" "gh pr merge --squash" 0
}

test_end_to_end_pipeline_flow() {
    # Test complete pipeline flow simulation
    local test_dir="$TEST_DIR/test8"
    create_mock_worktree "$test_dir" ""
    
    cd "$test_dir"
    
    # Step 1: Try to merge without compaction (should fail)
    export CLAUDE_CODE_TOOL_INPUT="{\"command\": \"gh pr merge --squash\"}"
    local exit_code=0
    "$HOOK_SCRIPT" || exit_code=$?
    if [[ $exit_code -ne 1 ]]; then
        cd "$TEST_DIR"
        return 1
    fi
    
    # Step 2: Add COMPACT_COMPLETE event
    sed -i 's|</tasks>|    <task id="T001" status="completed"><complete ts="2025-09-29T21:30:00Z">COMPACT_COMPLETE: Pipeline test</complete></task>\n  </tasks>|' .context/session-log.xml
    
    # Step 3: Try to merge again (should succeed)
    exit_code=0
    "$HOOK_SCRIPT" || exit_code=$?
    if [[ $exit_code -ne 0 ]]; then
        cd "$TEST_DIR"
        return 1
    fi
    
    # Step 4: Try to remove worktree without merge complete (should fail)
    export CLAUDE_CODE_TOOL_INPUT="{\"command\": \"git worktree remove /path/to/worktree\"}"
    exit_code=0
    "$HOOK_SCRIPT" || exit_code=$?
    if [[ $exit_code -ne 1 ]]; then
        cd "$TEST_DIR"
        return 1
    fi
    
    # Step 5: Add MERGE_COMPLETE event
    sed -i 's|</tasks>|    <task id="T002" status="completed"><complete ts="2025-09-29T22:00:00Z">MERGE_COMPLETE: Pipeline test</complete></task>\n  </tasks>|' .context/session-log.xml
    
    # Step 6: Try to remove worktree again (should succeed)
    exit_code=0
    "$HOOK_SCRIPT" || exit_code=$?
    if [[ $exit_code -ne 0 ]]; then
        cd "$TEST_DIR"
        return 1
    fi
    
    unset CLAUDE_CODE_TOOL_INPUT
    cd "$TEST_DIR"
    return 0
}

# Test result reporting
generate_test_report() {
    echo
    log "==============================================="
    log "           TEST SUITE RESULTS"
    log "==============================================="
    echo
    
    echo -e "${BLUE}Total Tests:${NC} $TEST_COUNT"
    echo -e "${GREEN}Passed:${NC} $PASS_COUNT"
    echo -e "${RED}Failed:${NC} $FAIL_COUNT"
    echo
    
    if [[ $FAIL_COUNT -eq 0 ]]; then
        echo -e "${GREEN}🎉 ALL TESTS PASSED!${NC}"
    else
        echo -e "${RED}❌ SOME TESTS FAILED${NC}"
        echo
        echo "Failed tests:"
        for result in "${TEST_RESULTS[@]}"; do
            if [[ $result == FAIL:* ]]; then
                echo -e "  ${RED}• ${result#FAIL: }${NC}"
            fi
        done
    fi
    
    echo
    log "Detailed Results:"
    for result in "${TEST_RESULTS[@]}"; do
        if [[ $result == PASS:* ]]; then
            echo -e "  ${GREEN}✓ ${result#PASS: }${NC}"
        else
            echo -e "  ${RED}✗ ${result#FAIL: }${NC}"
        fi
    done
    
    echo
    log "Test artifacts can be found at: $TEST_DIR"
}

# Cleanup function
cleanup_test_artifacts() {
    if [[ -n "${KEEP_TEST_ARTIFACTS:-}" ]]; then
        warn "Keeping test artifacts at $TEST_DIR (KEEP_TEST_ARTIFACTS is set)"
    else
        log "Cleaning up test artifacts..."
        rm -rf "$TEST_DIR"
    fi
}

# Main test execution
main() {
    echo -e "${BLUE}🧪 Claude Code Enforcement Pipeline Test Suite${NC}"
    echo
    
    # Setup
    setup_test_env
    
    # Run all tests
    run_test "Block gh pr merge without compaction" test_block_gh_pr_merge_without_compaction
    run_test "Allow gh pr merge with compaction" test_allow_gh_pr_merge_with_compaction
    run_test "Block git worktree remove without merge" test_block_git_worktree_remove_without_merge
    run_test "Allow git worktree remove with merge" test_allow_git_worktree_remove_with_merge
    run_test "Block direct gh issue close" test_block_direct_gh_issue_close
    run_test "No enforcement outside worktree" test_no_enforcement_outside_worktree
    run_test "Event parsing validation" test_event_parsing_validation
    run_test "End-to-end pipeline flow" test_end_to_end_pipeline_flow
    
    # Generate report
    generate_test_report
    
    # Cleanup
    cleanup_test_artifacts
    
    # Exit with appropriate code
    exit $FAIL_COUNT
}

# Handle script arguments
if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
    echo "Usage: $0 [options]"
    echo
    echo "Options:"
    echo "  --help, -h                    Show this help message"
    echo "  --keep-artifacts             Keep test artifacts after completion"
    echo "  --test-dir DIR               Use custom test directory (default: /tmp/claude-enforcement-tests)"
    echo
    echo "Environment variables:"
    echo "  KEEP_TEST_ARTIFACTS=1        Keep test artifacts after completion"
    echo
    exit 0
fi

if [[ "${1:-}" == "--keep-artifacts" ]]; then
    export KEEP_TEST_ARTIFACTS=1
    shift
fi

if [[ "${1:-}" == "--test-dir" ]]; then
    TEST_DIR="$2"
    shift 2
fi

# Run main function
main "$@"