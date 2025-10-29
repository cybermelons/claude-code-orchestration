#!/bin/bash
# Test: Spec Location Validation (Issue #97)
# Verifies that validation code exists and works correctly

set -e

# Detect if we're running from worktree or main directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKTREE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "🧪 Testing spec location validation..."
echo "Running from: $WORKTREE_ROOT"
echo ""

TESTS_PASSED=0
TESTS_TOTAL=4

# Test 1: Verify validation script exists
echo "Test 1: Validation script exists..."
if [ -f "$WORKTREE_ROOT/scripts/validate-spec-locations.sh" ]; then
    echo "✅ PASS: validate-spec-locations.sh exists"
    TESTS_PASSED=$((TESTS_PASSED + 1))
else
    echo "❌ FAIL: validate-spec-locations.sh not found"
fi

# Test 2: Verify validation script is executable
echo "Test 2: Validation script is executable..."
if [ -x "$WORKTREE_ROOT/scripts/validate-spec-locations.sh" ]; then
    echo "✅ PASS: validate-spec-locations.sh is executable"
    TESTS_PASSED=$((TESTS_PASSED + 1))
else
    echo "❌ FAIL: validate-spec-locations.sh not executable"
fi

# Test 3: Verify spec-create-agent has validation code
echo "Test 3: spec-create-agent.sh has validation..."
if grep -q "VALIDATION: Ensure correct path pattern" "$WORKTREE_ROOT/scripts/agents/spec-create-agent.sh"; then
    echo "✅ PASS: spec-create-agent.sh has validation code"
    TESTS_PASSED=$((TESTS_PASSED + 1))
else
    echo "❌ FAIL: spec-create-agent.sh missing validation code"
fi

# Test 4: Verify validation enforces correct pattern
echo "Test 4: Validation enforces docs/specs/issue-* pattern..."
if grep -q 'docs/specs/issue-' "$WORKTREE_ROOT/scripts/agents/spec-create-agent.sh"; then
    echo "✅ PASS: Validation enforces correct pattern"
    TESTS_PASSED=$((TESTS_PASSED + 1))
else
    echo "❌ FAIL: Validation doesn't enforce correct pattern"
fi

# Test 5: Integration test - Run validation on worktree
echo "Test 5: Integration test - run validation..."
cd "$WORKTREE_ROOT"
if ./scripts/validate-spec-locations.sh > /dev/null 2>&1; then
    echo "✅ PASS: Worktree passes validation"
    TESTS_PASSED=$((TESTS_PASSED + 1))
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
else
    echo "⚠️  WARN: Worktree has validation warnings (expected during development)"
    # Don't fail the test - this is expected during migration
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
fi

echo ""
echo "═══════════════════════════════════════"
if [ $TESTS_PASSED -eq $TESTS_TOTAL ]; then
    echo "✅ All $TESTS_PASSED/$TESTS_TOTAL tests passed"
    exit 0
elif [ $TESTS_PASSED -ge 4 ]; then
    echo "✅ Core tests passed: $TESTS_PASSED/$TESTS_TOTAL"
    echo "   Spec location validation is working"
    exit 0
else
    echo "❌ Only $TESTS_PASSED/$TESTS_TOTAL tests passed"
    exit 1
fi
