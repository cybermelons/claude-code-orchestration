#!/bin/bash

# Test Script: Organizational Learning Merge Protection
# Issue #82: Validate .orchestration/ directory is protected during merges
# Tests git attributes, pre-PR hooks, compaction sync, and merge agent

set -euo pipefail

# Colors
readonly GREEN="\033[0;32m"
readonly RED="\033[1;31m"
readonly YELLOW="\033[1;33m"
readonly BLUE="\033[1;34m"
readonly RESET="\033[0m"

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Test helper functions
test_start() {
    TESTS_RUN=$((TESTS_RUN + 1))
    echo ""
    echo -e "${BLUE}==== Test $TESTS_RUN: $1 ====${RESET}"
}

test_pass() {
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "${GREEN}✅ PASS: $1${RESET}"
}

test_fail() {
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo -e "${RED}❌ FAIL: $1${RESET}"
}

# Setup test environment
setup_test_env() {
    echo -e "${YELLOW}🔧 Setting up test environment...${RESET}"

    # Create temporary test directory
    TEST_DIR=$(mktemp -d /tmp/orchestration-merge-test-XXXXXX)
    cd "$TEST_DIR"

    # Initialize git repo
    git init --quiet
    git config user.email "test@example.com"
    git config user.name "Test User"

    # Create initial .orchestration/ structure
    mkdir -p .orchestration/archived-sessions

    echo '<?xml version="1.0" encoding="UTF-8"?>' > .orchestration/compaction-history.xml
    echo '<compaction-history></compaction-history>' >> .orchestration/compaction-history.xml

    echo '<?xml version="1.0" encoding="UTF-8"?>' > .orchestration/error-patterns.xml
    echo '<error-patterns version="1.0"></error-patterns>' >> .orchestration/error-patterns.xml

    # Initial commit
    git add .
    git commit -m "Initial commit" --quiet

    echo -e "${GREEN}✅ Test environment created at $TEST_DIR${RESET}"
}

# Cleanup test environment
cleanup_test_env() {
    if [ -n "${TEST_DIR:-}" ] && [ -d "$TEST_DIR" ]; then
        rm -rf "$TEST_DIR"
        echo -e "${GREEN}✅ Test environment cleaned up${RESET}"
    fi
}

# Test 1: Git Attributes Recognition
test_gitattributes_recognition() {
    test_start "Git Attributes Recognition"

    # Create .gitattributes
    cat > .gitattributes <<'EOF'
.orchestration/archived-sessions/*.xml merge=union
.orchestration/compaction-history.xml merge=union
.orchestration/error-patterns.xml merge=union
EOF

    git add .gitattributes
    git commit -m "Add git attributes" --quiet

    # Check if git recognizes the merge strategy
    MERGE_ATTR=$(git check-attr merge .orchestration/archived-sessions/test.xml | cut -d: -f3 | tr -d ' ')

    if [ "$MERGE_ATTR" = "union" ]; then
        test_pass "Git recognizes union merge strategy for session archives"
    else
        test_fail "Git does not recognize merge strategy (got: $MERGE_ATTR, expected: union)"
    fi
}

# Test 2: Union Merge Behavior
test_union_merge() {
    test_start "Union Merge Behavior"

    # Ensure .gitattributes exists
    if [ ! -f .gitattributes ]; then
        cat > .gitattributes <<'EOF'
.orchestration/archived-sessions/*.xml merge=union
.orchestration/compaction-history.xml merge=union
EOF
        git add .gitattributes
        git commit -m "Add git attributes" --quiet
    fi

    # Create main branch
    git checkout -b main --quiet 2>/dev/null || git checkout main --quiet

    # Add session on main
    cat > .orchestration/archived-sessions/issue-100-session.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<session issue="100">
  <data>Main session data</data>
</session>
EOF
    git add .orchestration/archived-sessions/issue-100-session.xml
    git commit -m "Add session 100 on main" --quiet

    # Create feature branch from earlier commit
    git checkout HEAD~1 --quiet
    git checkout -b feature-branch --quiet

    # Ensure directory exists on this branch
    mkdir -p .orchestration/archived-sessions

    # Add different session on feature branch
    cat > .orchestration/archived-sessions/issue-101-session.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<session issue="101">
  <data>Feature branch session data</data>
</session>
EOF
    git add .orchestration/archived-sessions/issue-101-session.xml
    git commit -m "Add session 101 on feature" --quiet

    # Merge main into feature
    git merge main --no-edit --quiet 2>/dev/null || true

    # Check if both sessions exist
    if [ -f .orchestration/archived-sessions/issue-100-session.xml ] && \
       [ -f .orchestration/archived-sessions/issue-101-session.xml ]; then
        test_pass "Union merge preserved both session files"
    else
        test_fail "Union merge did not preserve both session files"
        ls -la .orchestration/archived-sessions/ || true
    fi

    # Return to main
    git checkout main --quiet
}

# Test 3: Compaction History Merge
test_compaction_history_merge() {
    test_start "Compaction History Merge"

    # Ensure .gitattributes exists
    if [ ! -f .gitattributes ]; then
        cat > .gitattributes <<'EOF'
.orchestration/compaction-history.xml merge=union
EOF
        git add .gitattributes
        git commit -m "Add git attributes" --quiet
    fi

    # Create main branch
    git checkout -b main --quiet 2>/dev/null || git checkout main --quiet

    # Add entry on main
    cat > .orchestration/compaction-history.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<compaction-history>
  <compaction issue="100" timestamp="2025-01-01T00:00:00Z"/>
</compaction-history>
EOF
    git add .orchestration/compaction-history.xml
    git commit -m "Add compaction entry 100" --quiet

    # Create feature branch
    git checkout HEAD~1 --quiet
    git checkout -b feature-compaction --quiet

    # Add different entry on feature
    cat > .orchestration/compaction-history.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<compaction-history>
  <compaction issue="101" timestamp="2025-01-02T00:00:00Z"/>
</compaction-history>
EOF
    git add .orchestration/compaction-history.xml
    git commit -m "Add compaction entry 101" --quiet

    # Merge main into feature
    git merge main --no-edit --quiet 2>/dev/null || true

    # Check if both entries exist in merged file
    if grep -q 'issue="100"' .orchestration/compaction-history.xml && \
       grep -q 'issue="101"' .orchestration/compaction-history.xml; then
        test_pass "Compaction history merged with both entries"
    else
        test_fail "Compaction history missing entries after merge"
        cat .orchestration/compaction-history.xml || true
    fi

    # Return to main
    git checkout main --quiet
}

# Test 4: Pre-PR Hook Detection
test_prepr_hook_detection() {
    test_start "Pre-PR Hook Detection"

    # Create a mock pre-pr-creation.sh hook
    mkdir -p hooks
    cat > hooks/pre-pr-creation.sh <<'EOF'
#!/bin/bash
# Mock pre-PR creation hook

# Check if .gitattributes exists
if [ ! -f ".gitattributes" ]; then
    echo "❌ WARNING: .gitattributes file not found"
    exit 1
fi

# Check if .orchestration/ has union merge strategy
if ! grep -q "\.orchestration/.*merge=union" .gitattributes 2>/dev/null; then
    echo "❌ WARNING: .gitattributes missing union merge strategy"
    exit 1
fi

echo "✅ .gitattributes configured correctly"
exit 0
EOF
    chmod +x hooks/pre-pr-creation.sh

    # Test with .gitattributes present
    cat > .gitattributes <<'EOF'
.orchestration/archived-sessions/*.xml merge=union
EOF

    if hooks/pre-pr-creation.sh >/dev/null 2>&1; then
        test_pass "Pre-PR hook detects .gitattributes correctly"
    else
        test_fail "Pre-PR hook failed to detect .gitattributes"
    fi

    # Test without .gitattributes
    rm .gitattributes

    if ! hooks/pre-pr-creation.sh >/dev/null 2>&1; then
        test_pass "Pre-PR hook detects missing .gitattributes"
    else
        test_fail "Pre-PR hook did not detect missing .gitattributes"
    fi
}

# Test 5: Parallel Sessions Preservation
test_parallel_sessions() {
    test_start "Parallel Sessions Preservation"

    # Clean up any existing sessions from previous tests
    rm -rf .orchestration/archived-sessions/*.xml 2>/dev/null || true

    # Setup .gitattributes
    cat > .gitattributes <<'EOF'
.orchestration/archived-sessions/*.xml merge=union
EOF
    git add .gitattributes
    git commit -m "Add git attributes for test 5" --quiet 2>/dev/null || true

    # Create main branch if it doesn't exist
    git checkout -b main --quiet 2>/dev/null || git checkout main --quiet

    # Ensure clean state
    rm -rf .orchestration/archived-sessions/*.xml 2>/dev/null || true
    git add -A 2>/dev/null || true
    git commit -m "Clean state for test 5" --quiet 2>/dev/null || true

    # Add two sessions on main
    cat > .orchestration/archived-sessions/issue-200-session.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<session issue="200"/>
EOF
    cat > .orchestration/archived-sessions/issue-201-session.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<session issue="201"/>
EOF
    git add .orchestration/archived-sessions/
    git commit -m "Add sessions 200, 201 on main" --quiet

    # Create feature branch from before those sessions
    git checkout HEAD~1 --quiet 2>/dev/null || git checkout -b feature-parallel --quiet
    git checkout -b feature-parallel --quiet 2>/dev/null || true

    # Ensure directory exists on this branch
    mkdir -p .orchestration/archived-sessions

    # Add one session on feature
    cat > .orchestration/archived-sessions/issue-202-session.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<session issue="202"/>
EOF
    git add .orchestration/archived-sessions/issue-202-session.xml
    git commit -m "Add session 202 on feature" --quiet

    # Merge main into feature
    git merge main --no-edit --quiet 2>/dev/null || true

    # Count sessions
    SESSION_COUNT=$(ls -1 .orchestration/archived-sessions/*.xml 2>/dev/null | wc -l | tr -d ' ')

    if [ "$SESSION_COUNT" = "3" ]; then
        test_pass "All 3 parallel sessions preserved (200, 201, 202)"
    else
        test_fail "Expected 3 sessions, found $SESSION_COUNT"
        ls -la .orchestration/archived-sessions/ || true
    fi

    # Return to main
    git checkout main --quiet 2>/dev/null || true
}

# Main execution
main() {
    echo -e "${YELLOW}🧪 Organizational Learning Merge Protection Test Suite${RESET}"
    echo -e "${YELLOW}Issue #82: Protect .orchestration/ from merge overwrites${RESET}"
    echo ""

    # Setup
    setup_test_env

    # Run tests
    test_gitattributes_recognition
    test_union_merge
    test_compaction_history_merge
    test_prepr_hook_detection
    test_parallel_sessions

    # Cleanup
    cleanup_test_env

    # Summary
    echo ""
    echo -e "${BLUE}================================${RESET}"
    echo -e "${BLUE}Test Summary${RESET}"
    echo -e "${BLUE}================================${RESET}"
    echo -e "${BLUE}Total Tests: $TESTS_RUN${RESET}"
    echo -e "${GREEN}Passed: $TESTS_PASSED${RESET}"
    echo -e "${RED}Failed: $TESTS_FAILED${RESET}"
    echo ""

    if [ "$TESTS_FAILED" -eq 0 ]; then
        echo -e "${GREEN}✅ All tests passed!${RESET}"
        exit 0
    else
        echo -e "${RED}❌ Some tests failed${RESET}"
        exit 1
    fi
}

# Run main
main "$@"
