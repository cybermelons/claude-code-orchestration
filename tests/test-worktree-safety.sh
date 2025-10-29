#!/bin/bash
# Test worktree safety checks

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Source the library
source "$ROOT_DIR/scripts/lib/worktree-safety.sh"

echo "Testing worktree safety utilities..."
echo ""

# Get the actual main repo path
MAIN_REPO_PATH=$(get_main_repo)
echo "Detected main repo: $MAIN_REPO_PATH"
echo "Current test location: $ROOT_DIR"
echo ""

# Test 1: is_inside_worktree detection from main repo
echo "Test 1: is_inside_worktree detection from main repo"
cd "$MAIN_REPO_PATH"
if is_inside_worktree; then
    echo "  ❌ FAIL: Main repo incorrectly detected as worktree"
    exit 1
else
    echo "  ✅ PASS: Main repo correctly detected"
fi

# Test 2: get_main_repo from worktree
echo "Test 2: get_main_repo from worktree"
cd "$ROOT_DIR"
MAIN_REPO=$(get_main_repo)
if [ "$MAIN_REPO" = "$MAIN_REPO_PATH" ]; then
    echo "  ✅ PASS: get_main_repo returns correct path ($MAIN_REPO)"
else
    echo "  ⚠️  WARNING: Expected $MAIN_REPO_PATH, got $MAIN_REPO"
    echo "  ❌ FAIL: get_main_repo returned wrong path"
    exit 1
fi

# Test 3: ensure_in_main_repo when already in main
echo "Test 3: ensure_in_main_repo when already in main"
cd "$MAIN_REPO_PATH"
if ensure_in_main_repo >/dev/null 2>&1; then
    echo "  ✅ PASS: ensure_in_main_repo succeeds from main repo"
else
    echo "  ❌ FAIL: ensure_in_main_repo failed from main repo"
    exit 1
fi

# Test 4: Find a worktree to test from (current worktree)
echo "Test 4: Worktree detection from inside worktree"
cd "$ROOT_DIR"
if is_inside_worktree; then
    echo "  ✅ PASS: Current location correctly detected as worktree"
else
    echo "  ⚠️  SKIP: Current location is not a worktree (running from main repo?)"
fi

# Test 5: ensure_in_main_repo from worktree
echo "Test 5: ensure_in_main_repo from worktree"
cd "$ROOT_DIR"
BEFORE_PWD="$PWD"
if ensure_in_main_repo >/dev/null 2>&1; then
    AFTER_PWD="$PWD"
    if [ ! -f .git ]; then
        echo "  ✅ PASS: Successfully navigated to main repo"
        echo "     Before: $BEFORE_PWD"
        echo "     After:  $AFTER_PWD"
    else
        echo "  ❌ FAIL: Still in worktree after ensure_in_main_repo"
        exit 1
    fi
else
    echo "  ❌ FAIL: ensure_in_main_repo failed"
    exit 1
fi

# Test 6: block_unsafe_worktree_removal from main repo
echo "Test 6: block_unsafe_worktree_removal from main repo"
cd "$MAIN_REPO_PATH"
if block_unsafe_worktree_removal 2>/dev/null; then
    echo "  ✅ PASS: Worktree removal allowed from main repo"
else
    echo "  ❌ FAIL: Worktree removal blocked from main repo"
    exit 1
fi

# Test 7: block_unsafe_worktree_removal from worktree
echo "Test 7: block_unsafe_worktree_removal from worktree"
cd "$ROOT_DIR"
if is_inside_worktree; then
    if block_unsafe_worktree_removal 2>/dev/null; then
        echo "  ❌ FAIL: Worktree removal allowed from inside worktree"
        exit 1
    else
        echo "  ✅ PASS: Worktree removal blocked from inside worktree"
    fi
else
    echo "  ⏭️  SKIP: Not in a worktree, cannot test blocking"
fi

echo ""
echo "✅ All worktree safety tests passed!"
