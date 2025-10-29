# Issue #129: Enforce cd out of worktree before cleanup to prevent bash errors

**Issue:** #129
**Type:** Bug Fix + Enhancement
**Priority:** High
**Status:** Discussion Phase
**Created:** 2025-10-23
**Phase:** Discussion

## Problem Statement

Cleanup operations can fail with bash errors when executed from within the worktree being removed. While Issue #91 added safety checks to the cleanup-agent, there are additional locations where `git worktree remove` might be called that lack comprehensive directory validation.

### Root Cause

When `git worktree remove` is executed while the current working directory is inside the worktree being removed, bash operations fail with:
- `fatal: Unable to read current working directory: No such file or directory`
- Shell session becomes unusable after the directory is deleted underneath it

### Current State

**Issue #91 (Closed)** already fixed cleanup-agent.md with:
- Robust MAIN_REPO detection using `git rev-parse --git-common-dir`
- Early navigation to main repo in State 2
- Verification that we're in main repo (checking for .git directory)

**However**, Issue #129 aims to:
1. Add similar protections to ANY other script/location that might call `git worktree remove`
2. Create reusable shell functions for directory safety
3. Add comprehensive testing to prevent regression
4. Document the pattern for future development

## Current State Analysis

### Files with `git worktree remove` mentions:

1. **agents/cleanup-agent.md** ✅ Already protected (Issue #91)
   - Lines 108-133: Robust MAIN_REPO detection and cd
   - Lines 199-206: Safety verification before removal
   - Lines 440-449: Anti-pattern documented

2. **hooks/enforce-pipeline.sh** ⚠️ Blocks worktree removal, but doesn't enforce directory
   - Line 44: Checks for MERGE_COMPLETE event
   - Does NOT verify current directory location

3. **hooks/bash-validator.sh** ⚠️ Similar to enforce-pipeline.sh
   - Line 39: Blocks worktree removal without cleanup event
   - Does NOT verify current directory location

4. **commands/cleanup.md** ✅ Documentation only, spawns agent

### Gap Analysis

**Protection Layer 1: Agent-level** ✅ Complete
- cleanup-agent has comprehensive safety checks

**Protection Layer 2: Hook-level** ⚠️ Incomplete
- Hooks check permissions but not directory location
- Should add directory validation before allowing worktree removal

**Protection Layer 3: Reusable Utilities** ❌ Missing
- No shared function for "ensure we're in main repo"
- Pattern is duplicated in cleanup-agent, should be extracted

**Protection Layer 4: Testing** ❌ Missing
- No automated test to verify safety checks work
- No regression test for directory validation

## Solution Design

### 1. Create Reusable Shell Library

**File:** `scripts/lib/worktree-safety.sh`

```bash
#!/bin/bash
# Worktree safety utilities
# Ensures git worktree operations are executed from safe locations

# Check if current directory is inside a worktree
is_inside_worktree() {
    # Worktrees have .git as a FILE, main repo has .git as a DIRECTORY
    if [ -f .git ]; then
        return 0  # True, we're in a worktree
    else
        return 1  # False, not in a worktree
    fi
}

# Get the main repository directory
get_main_repo() {
    local main_repo_git main_repo

    # Get git common directory (main .git location)
    main_repo_git=$(git rev-parse --git-common-dir)

    # Navigate to directory containing main .git
    main_repo=$(cd "$(dirname "$main_repo_git")" && pwd)

    echo "$main_repo"
}

# Ensure we're in main repository, cd if necessary
ensure_in_main_repo() {
    local main_repo

    # If already in main repo, nothing to do
    if [ -d .git ] && [ ! -f .git ]; then
        return 0
    fi

    # Get main repo path
    main_repo=$(get_main_repo)

    # Navigate to main repo
    cd "$main_repo" || {
        echo "❌ ERROR: Failed to navigate to main repo at $main_repo" >&2
        return 1
    }

    # Verify we're now in main repo
    if [ ! -d .git ]; then
        echo "❌ ERROR: Not in main repository after cd (no .git directory found)" >&2
        echo "Current location: $(pwd)" >&2
        return 1
    fi

    echo "✅ Navigated to main repository: $(pwd)" >&2
    return 0
}

# Block worktree removal if in unsafe location
block_unsafe_worktree_removal() {
    if is_inside_worktree; then
        cat >&2 <<EOF
❌ BLOCKED: Attempting to remove worktree from within a worktree

Current directory: $(pwd)
This would cause bash session failure and "No such file or directory" errors.

Solution: cd to main repository first, or use cleanup-agent which handles this automatically.

EOF
        return 1
    fi

    return 0
}
```

### 2. Enhance Hooks

**Update:** `hooks/enforce-pipeline.sh`

```bash
# Block 'git worktree remove' unless merge is complete
if [[ "$COMMAND" == *"git worktree remove"* ]]; then
    require_event "MERGE_COMPLETE" "Cannot remove worktree without merge"

    # NEW: Also block if in unsafe location
    if [ -f .git ]; then
        echo "❌ BLOCKED: Cannot remove worktree from within a worktree"
        echo "   Current directory: $(pwd)"
        echo "   Solution: cd to main repository first"
        exit 1
    fi
fi
```

**Update:** `hooks/bash-validator.sh`

```bash
# Block worktree removal without proper cleanup
if [[ "$cmd" == *"git worktree remove"* ]]; then
    if [[ -f "$EVENT_LOG" ]] && ! can_perform "cleanup"; then
      cat <<EOF
❌ BLOCKED: Worktree removal attempted

Required: Complete merge first
Use: /merge or proper cleanup flow

The functional pipeline requires:
  Merge → Cleanup

Current state missing: merge-complete event
EOF
      return 1
    fi

    # NEW: Also block if in unsafe location
    if [ -f .git ]; then
        cat <<EOF
❌ BLOCKED: Cannot remove worktree from within a worktree

Current directory: $(pwd)
This would cause bash session failure.

Solution: cd to main repository first, or use cleanup-agent.
EOF
        return 1
    fi
fi
```

### 3. Add Automated Test

**File:** `tests/test-worktree-safety.sh`

```bash
#!/bin/bash
# Test worktree safety checks

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../scripts/lib/worktree-safety.sh"

echo "Testing worktree safety utilities..."

# Test 1: is_inside_worktree detection
echo "Test 1: is_inside_worktree detection"
cd "$SCRIPT_DIR/.."
if is_inside_worktree; then
    echo "  ❌ FAIL: Main repo incorrectly detected as worktree"
    exit 1
else
    echo "  ✅ PASS: Main repo correctly detected"
fi

# Test 2: get_main_repo from main repo
echo "Test 2: get_main_repo from main repo"
cd "$SCRIPT_DIR/.."
MAIN_REPO=$(get_main_repo)
if [ "$MAIN_REPO" = "$PWD" ]; then
    echo "  ✅ PASS: get_main_repo returns correct path"
else
    echo "  ❌ FAIL: Expected $PWD, got $MAIN_REPO"
    exit 1
fi

# Test 3: ensure_in_main_repo when already in main
echo "Test 3: ensure_in_main_repo when already in main"
cd "$SCRIPT_DIR/.."
if ensure_in_main_repo; then
    echo "  ✅ PASS: ensure_in_main_repo succeeds from main repo"
else
    echo "  ❌ FAIL: ensure_in_main_repo failed from main repo"
    exit 1
fi

# Test 4: Find a worktree to test from (if exists)
echo "Test 4: Worktree detection from inside worktree"
WORKTREE=$(git worktree list | grep -v "$(git rev-parse --show-toplevel)" | head -1 | awk '{print $1}')
if [ -n "$WORKTREE" ] && [ -d "$WORKTREE" ]; then
    cd "$WORKTREE"
    if is_inside_worktree; then
        echo "  ✅ PASS: Worktree correctly detected"
    else
        echo "  ❌ FAIL: Worktree not detected"
        exit 1
    fi

    # Test 5: ensure_in_main_repo from worktree
    echo "Test 5: ensure_in_main_repo from worktree"
    if ensure_in_main_repo; then
        if [ ! -f .git ]; then
            echo "  ✅ PASS: Successfully navigated to main repo"
        else
            echo "  ❌ FAIL: Still in worktree after ensure_in_main_repo"
            exit 1
        fi
    else
        echo "  ❌ FAIL: ensure_in_main_repo failed"
        exit 1
    fi
else
    echo "  ⏭️  SKIP: No worktrees available for testing"
fi

echo ""
echo "✅ All worktree safety tests passed!"
```

### 4. Update cleanup-agent to use shared library

**Update:** `agents/cleanup-agent.md`

Instead of duplicating the safety logic, reference the shared library:

```bash
# State 2: VERIFY_COMPACTION
**Entry**: State loaded from session-log.xml
**Actions**:
1. Ensure we're in a safe location for worktree operations:
   ```bash
   # Source worktree safety utilities
   source "$(git rev-parse --show-toplevel)/scripts/lib/worktree-safety.sh"

   # Ensure we're in main repo (will cd if necessary)
   ensure_in_main_repo || exit 1
   ```
```

This reduces duplication and ensures consistent behavior.

## Implementation Plan

### Phase 1: Create Shared Library
1. Create `scripts/lib/worktree-safety.sh` with utility functions
2. Document usage in function comments
3. Make executable and test manually

### Phase 2: Enhance Hooks
1. Update `hooks/enforce-pipeline.sh` to check directory location
2. Update `hooks/bash-validator.sh` to check directory location
3. Test hooks with manual worktree removal attempts

### Phase 3: Add Automated Tests
1. Create `tests/test-worktree-safety.sh`
2. Add to CI/test suite if exists
3. Document expected behavior

### Phase 4: Update cleanup-agent
1. Update cleanup-agent.md to reference shared library
2. Simplify directory navigation code by using `ensure_in_main_repo`
3. Update anti-patterns section to reference Issue #129

### Phase 5: Documentation
1. Add entry to ARCHITECTURAL-CHANGELOG.md
2. Update error-patterns.xml if any new patterns discovered
3. Document in organizational learning

## Acceptance Criteria

### Functional Requirements

1. **Shared Library**
   - [ ] `scripts/lib/worktree-safety.sh` exists and is executable
   - [ ] `is_inside_worktree()` correctly detects worktree vs main repo
   - [ ] `get_main_repo()` returns correct path from any location
   - [ ] `ensure_in_main_repo()` successfully navigates to main repo
   - [ ] `block_unsafe_worktree_removal()` prevents unsafe operations

2. **Hook Protection**
   - [ ] `hooks/enforce-pipeline.sh` blocks worktree removal from within worktree
   - [ ] `hooks/bash-validator.sh` blocks worktree removal from within worktree
   - [ ] Clear error messages guide user to safe location

3. **Testing**
   - [ ] `tests/test-worktree-safety.sh` exists and passes
   - [ ] Tests cover main repo detection
   - [ ] Tests cover worktree detection
   - [ ] Tests cover navigation between locations

4. **Agent Integration**
   - [ ] cleanup-agent uses shared library (optional refactor)
   - [ ] No duplication of safety logic

### Testing Scenarios

**Scenario 1: Manual worktree removal from within worktree**
```bash
cd /Users/cybermelon/.claude/worktrees/issue-129
git worktree remove worktrees/issue-129  # Should be blocked by hooks
```

**Scenario 2: Manual worktree removal from main repo**
```bash
cd /Users/cybermelon/.claude
git worktree remove worktrees/issue-129  # Should succeed (if other checks pass)
```

**Scenario 3: cleanup-agent from within worktree**
```bash
cd /Users/cybermelon/.claude/worktrees/issue-129
# Spawn cleanup-agent
# Expected: Agent automatically navigates to main repo before removal
```

**Scenario 4: Automated tests**
```bash
bash tests/test-worktree-safety.sh
# Expected: All tests pass
```

### Documentation Requirements

1. **ARCHITECTURAL-CHANGELOG.md**
   - [ ] Add entry for Issue #129
   - [ ] Document worktree safety pattern
   - [ ] Reference shared library location

2. **error-patterns.xml**
   - [ ] Add pattern for unsafe worktree removal attempts
   - [ ] Document recovery steps

3. **cleanup-agent.md**
   - [ ] Reference Issue #129 in anti-patterns
   - [ ] Document shared library usage

## Non-Goals

- Changing how worktrees are structured or located
- Fixing other git operations (not related to worktree removal)
- Adding interactive prompts (maintain autonomous operation)
- Backporting fixes to closed issues

## Technical Constraints

- Must maintain backward compatibility with existing agents
- Hooks must remain fast (no expensive operations)
- Library must work on both macOS and Linux
- Must handle edge cases: symlinks, nested repos, etc.

## Success Metrics

- Zero "No such file or directory" errors during cleanup
- 100% test coverage for worktree safety functions
- All hooks block unsafe operations with clear messages
- Shared library reduces code duplication by 50%+

## Dependencies

- Issue #91 (completed) - provides foundation
- Git worktree functionality (built-in)
- Bash 4.0+ for array and safety features

## Open Questions

None - solution is well-defined based on Issue #91 foundation.

## Related Issues

- **Issue #91** (Closed): Cleanup agents must cd to main repo before removing worktrees
  - Provided the core safety pattern
  - Fixed cleanup-agent.md specifically
- **Issue #129** (This issue): Extends protection to all locations

## Appendix

### Why Multiple Layers of Protection?

**Defense in Depth Strategy:**

1. **Agent Layer** (cleanup-agent): Proactive safety - navigates before attempting
2. **Hook Layer** (enforce-pipeline, bash-validator): Reactive blocking - prevents unsafe commands
3. **Library Layer** (worktree-safety.sh): Reusable primitives - consistent behavior
4. **Test Layer** (test-worktree-safety.sh): Regression prevention - catches breaks

Each layer catches different failure modes:
- Agent layer: Normal autonomous flow
- Hook layer: Manual command attempts
- Library layer: Future code consistency
- Test layer: Development-time validation

### Git Worktree Directory Detection

**Main Repository:**
- `.git` is a **directory**
- Contains actual git objects, refs, config

**Worktree:**
- `.git` is a **file**
- Contains: `gitdir: /path/to/main/.git/worktrees/name`

This distinction is used by `is_inside_worktree()` function.

### Pattern for Future Development

When adding any new script that might remove worktrees:

```bash
#!/bin/bash
source "$(git rev-parse --show-toplevel)/scripts/lib/worktree-safety.sh"

# Ensure safe location before any worktree operations
ensure_in_main_repo || exit 1

# Now safe to proceed
git worktree remove "$WORKTREE_PATH"
```
