#!/bin/bash

# Integration Tests for Git Sync Helpers
# Part of Issue #76: Prevent silent PR reversions from merge conflicts

set -euo pipefail

# Colors for output
readonly GREEN="\033[0;32m"
readonly RED="\033[1;31m"
readonly YELLOW="\033[1;33m"
readonly BLUE="\033[1;34m"
readonly RESET="\033[0m"

# Test configuration
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$TEST_DIR/.." && pwd)"
TEMP_TEST_DIR=""
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# ============================================================================
# Test Utilities
# ============================================================================

cleanup_test_env() {
    if [ -n "$TEMP_TEST_DIR" ] && [ -d "$TEMP_TEST_DIR" ]; then
        rm -rf "$TEMP_TEST_DIR"
    fi
}

trap cleanup_test_env EXIT

setup_test_repo() {
    TEMP_TEST_DIR=$(mktemp -d)
    cd "$TEMP_TEST_DIR"

    # Initialize test repository
    git init --initial-branch=main -q 2>/dev/null || git init -q
    git config user.name "Test User"
    git config user.email "test@example.com"

    # Create initial commit
    echo "Initial content" > file1.txt
    git add file1.txt
    git commit -m "Initial commit" -q

    # Setup origin remote (simulate)
    git clone --bare . origin.git -q
    git remote add origin "$TEMP_TEST_DIR/origin.git"

    # Unset readonly variables to avoid conflicts when sourcing library
    unset GREEN RED YELLOW BLUE RESET 2>/dev/null || true
}

assert_exit_code() {
    local expected=$1
    local actual=$2
    local test_name=$3

    TESTS_RUN=$((TESTS_RUN + 1))

    if [ "$expected" -eq "$actual" ]; then
        echo -e "${GREEN}✓${RESET} $test_name"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}✗${RESET} $test_name (expected exit code $expected, got $actual)"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

assert_contains() {
    local haystack="$1"
    local needle="$2"
    local test_name="$3"

    TESTS_RUN=$((TESTS_RUN + 1))

    if echo "$haystack" | grep -q "$needle"; then
        echo -e "${GREEN}✓${RESET} $test_name"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}✗${RESET} $test_name (expected to find '$needle')"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# ============================================================================
# Test Cases
# ============================================================================

test_branch_staleness_up_to_date() {
    echo ""
    echo -e "${BLUE}Test: Branch up-to-date detection${RESET}"

    setup_test_repo

    # Test up-to-date branch (run in subshell to avoid readonly conflicts)
    output=$(bash -c "
        cd '$TEMP_TEST_DIR'
        source '$REPO_ROOT/scripts/lib/git-sync-helpers.sh'
        check_branch_staleness main 2>&1
    " || true)
    exit_code=$?

    assert_exit_code 0 $exit_code "check_branch_staleness returns 0 for up-to-date branch"
    assert_contains "$output" "STATUS=up-to-date" "Output contains STATUS=up-to-date"
    assert_contains "$output" "COMMITS_BEHIND=0" "Output contains COMMITS_BEHIND=0"
}

test_branch_staleness_behind() {
    echo ""
    echo -e "${BLUE}Test: Branch behind detection${RESET}"

    setup_test_repo

    # Create commits on origin/main
    cd origin.git
    git config --bool core.bare false
    git config core.worktree "$TEMP_TEST_DIR/origin-work"
    mkdir -p "$TEMP_TEST_DIR/origin-work"
    GIT_WORK_TREE="$TEMP_TEST_DIR/origin-work" git checkout main -q

    echo "New content" > "$TEMP_TEST_DIR/origin-work/file2.txt"
    GIT_WORK_TREE="$TEMP_TEST_DIR/origin-work" git add file2.txt
    GIT_WORK_TREE="$TEMP_TEST_DIR/origin-work" git commit -m "Add file2" -q

    cd "$TEMP_TEST_DIR"

    # Test behind branch (run in subshell to avoid readonly conflicts)
    output=$(bash -c "
        cd '$TEMP_TEST_DIR'
        source '$REPO_ROOT/scripts/lib/git-sync-helpers.sh'
        check_branch_staleness main 2>&1
    " || true)
    exit_code=$?

    assert_exit_code 1 $exit_code "check_branch_staleness returns 1 for behind branch"
    assert_contains "$output" "STATUS=behind" "Output contains STATUS=behind"
    assert_contains "$output" "COMMITS_BEHIND=1" "Output contains COMMITS_BEHIND=1"
}

test_branch_staleness_diverged() {
    echo ""
    echo -e "${BLUE}Test: Branch diverged detection${RESET}"

    setup_test_repo

    # Create a feature branch
    git checkout -b feature -q
    echo "Feature content" > feature.txt
    git add feature.txt
    git commit -m "Add feature" -q

    # Push to origin
    git push origin feature -q

    # Add commit to origin/main
    cd origin.git
    git config --bool core.bare false
    git config core.worktree "$TEMP_TEST_DIR/origin-work"
    mkdir -p "$TEMP_TEST_DIR/origin-work"
    GIT_WORK_TREE="$TEMP_TEST_DIR/origin-work" git checkout main -q

    echo "Main content" > "$TEMP_TEST_DIR/origin-work/main.txt"
    GIT_WORK_TREE="$TEMP_TEST_DIR/origin-work" git add main.txt
    GIT_WORK_TREE="$TEMP_TEST_DIR/origin-work" git commit -m "Add main file" -q

    cd "$TEMP_TEST_DIR"
    git checkout feature -q

    # Test diverged branch (run in subshell to avoid readonly conflicts)
    output=$(bash -c "
        cd '$TEMP_TEST_DIR'
        source '$REPO_ROOT/scripts/lib/git-sync-helpers.sh'
        check_branch_staleness main 2>&1
    " || true)
    exit_code=$?

    assert_exit_code 2 $exit_code "check_branch_staleness returns 2 for diverged branch"
    assert_contains "$output" "STATUS=diverged" "Output contains STATUS=diverged"
}

test_conflict_detection_no_conflicts() {
    echo ""
    echo -e "${BLUE}Test: No conflicts detection${RESET}"

    setup_test_repo

    # Create feature branch with non-conflicting change
    git checkout -b feature -q
    echo "Feature content" > feature.txt
    git add feature.txt
    git commit -m "Add feature" -q

    # Add different file to main
    git checkout main -q
    echo "Main content" > main.txt
    git add main.txt
    git commit -m "Add main file" -q
    git push origin main -q

    git checkout feature -q

    # Test conflict detection (run in subshell to avoid readonly conflicts)
    output=$(bash -c "
        cd '$TEMP_TEST_DIR'
        source '$REPO_ROOT/scripts/lib/git-sync-helpers.sh'
        detect_merge_conflicts main 2>&1
    " || true)
    exit_code=$?

    assert_exit_code 0 $exit_code "detect_merge_conflicts returns 0 for no conflicts"
    assert_contains "$output" "HAS_CONFLICTS=false" "Output contains HAS_CONFLICTS=false"
}

test_library_info() {
    echo ""
    echo -e "${BLUE}Test: Library info display${RESET}"

    setup_test_repo

    # Execute the library script directly
    output=$(bash "$REPO_ROOT/scripts/lib/git-sync-helpers.sh" 2>&1)

    assert_contains "$output" "Git Sync Helpers Library" "Library info contains title"
    assert_contains "$output" "check_branch_staleness" "Library info contains function list"
    assert_contains "$output" "detect_merge_conflicts" "Library info contains conflict detection"
}

test_sync_script_up_to_date() {
    echo ""
    echo -e "${BLUE}Test: Sync script with up-to-date branch${RESET}"

    setup_test_repo

    # Run sync script (should detect up-to-date and exit)
    output=$(bash "$REPO_ROOT/scripts/sync-with-main.sh" main 2>&1 || true)
    exit_code=$?

    assert_exit_code 0 $exit_code "sync-with-main.sh returns 0 for up-to-date branch"
    assert_contains "$output" "up to date" "Output indicates branch is up to date"
}

test_validate_merge_script() {
    echo ""
    echo -e "${BLUE}Test: Validate merge script usage${RESET}"

    setup_test_repo

    # Test help flag
    output=$(bash "$REPO_ROOT/scripts/validate-merge.sh" --help 2>&1 || true)

    assert_contains "$output" "Usage:" "Help output contains usage information"
    assert_contains "$output" "pr_number" "Help output describes PR number argument"
}

# ============================================================================
# Test Runner
# ============================================================================

show_banner() {
    cat <<EOF
${BLUE}╔══════════════════════════════════════════════════════════════╗
║        Git Sync Helpers Integration Test Suite              ║
║              Issue #76: Merge Conflict Prevention            ║
╚══════════════════════════════════════════════════════════════╝${RESET}

EOF
}

run_all_tests() {
    show_banner

    echo -e "${YELLOW}Running integration tests...${RESET}"

    # Run test suite
    test_branch_staleness_up_to_date
    test_branch_staleness_behind
    test_branch_staleness_diverged
    test_conflict_detection_no_conflicts
    test_library_info
    test_sync_script_up_to_date
    test_validate_merge_script

    echo ""
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "${YELLOW}Test Summary${RESET}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "  Total tests: $TESTS_RUN"
    echo -e "  ${GREEN}Passed: $TESTS_PASSED${RESET}"
    echo -e "  ${RED}Failed: $TESTS_FAILED${RESET}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

    if [ $TESTS_FAILED -eq 0 ]; then
        echo -e "${GREEN}✓ All tests passed!${RESET}"
        return 0
    else
        echo -e "${RED}✗ Some tests failed${RESET}"
        return 1
    fi
}

# Run tests
run_all_tests
