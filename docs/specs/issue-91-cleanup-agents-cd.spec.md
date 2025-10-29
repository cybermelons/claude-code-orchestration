# Issue #91: Cleanup agents must cd to main repo before removing worktrees

**Issue:** #91
**Type:** Bug Fix
**Priority:** Medium
**Status:** In Progress
**Created:** 2025-10-20
**Phase:** Discussion

## Problem Statement

Cleanup operations fail when executed from within the worktree being removed. The bash session breaks with "No such file or directory" errors when the current working directory is deleted underneath the active shell session.

### Root Cause

Agents attempt to run `git worktree remove worktrees/issue-X` while still inside `/path/to/worktrees/issue-X`, causing the working directory to be removed underneath the active shell session.

### Example Failure

```bash
# From within /Users/cybermelon/Documents/GitHub/life-hud/worktrees/issue-239
$ git worktree remove worktrees/issue-239
fatal: Unable to read current working directory: No such file or directory

# All subsequent commands fail
$ pwd
Error: Error
```

## Current State Analysis

### Files Examined

1. **agents/cleanup-agent.md** (lines 166-172)
   - Already has instruction to navigate to main repo: `cd "$MAIN_REPO"`
   - However, the MAIN_REPO variable calculation may be incorrect
   - Line 102: `MAIN_REPO=$(git rev-parse --show-toplevel | sed 's|/worktrees/.*||')`
   - This sed pattern assumes worktrees are subdirectories, but may fail in some scenarios

2. **scripts/compact-issue.sh**
   - Does not manipulate worktrees directly
   - Only archives session data and commits to current worktree
   - No changes needed

3. **commands/cleanup.md**
   - Documentation file only, spawns cleanup-agent
   - No executable code, no changes needed

### Actual Problem

Looking at the cleanup-agent.md more carefully:

1. The agent DOES have instructions to cd to main repo (line 166)
2. BUT the MAIN_REPO calculation (line 102) uses a sed pattern that may not work correctly
3. The better approach is to use git's built-in worktree detection

## Solution Design

### Primary Fix: Improve MAIN_REPO Detection

Replace the fragile sed-based detection with robust git commands:

```bash
# Current (fragile):
MAIN_REPO=$(git rev-parse --show-toplevel | sed 's|/worktrees/.*||')

# Proposed (robust):
# Get the git common dir (points to main repo .git directory)
MAIN_REPO_GIT=$(git rev-parse --git-common-dir)
# Navigate to the directory containing .git
MAIN_REPO=$(dirname "$MAIN_REPO_GIT")
# For worktrees, --git-common-dir returns path to main .git
# For main repo, it returns .git, so dirname gives us current dir
```

### Secondary Fix: Add Explicit Safety Check

Before worktree removal, verify we're NOT inside a worktree:

```bash
# Verify we're in main repo, not a worktree
if git rev-parse --is-inside-work-tree 2>/dev/null; then
    # Check if we have a .git directory (main repo) or .git file (worktree)
    if [ -f .git ]; then
        echo "ERROR: Still inside a worktree! Cannot remove from here."
        exit 1
    fi
fi
```

### Tertiary Fix: Enforce cd at Beginning of State 3

The current agent has cd in State 3 (REMOVE_WORKTREE) at line 166, but we should:
1. Add it earlier in the workflow (State 2: VERIFY_COMPACTION)
2. Make it fail-fast if cd fails
3. Verify location after cd

## Implementation Plan

### Changes to agents/cleanup-agent.md

#### Change 1: Fix MAIN_REPO calculation (Line 100-103)

**Before:**
```bash
# Find main repository root:
   ```bash
   # Navigate to main repo (worktrees are relative)
   MAIN_REPO=$(git rev-parse --show-toplevel | sed 's|/worktrees/.*||')
```

**After:**
```bash
# Find main repository root:
   ```bash
   # Get git common directory (main .git location)
   MAIN_REPO_GIT=$(git rev-parse --git-common-dir)
   # Navigate to directory containing main .git
   MAIN_REPO=$(cd "$(dirname "$MAIN_REPO_GIT")" && pwd)
```

#### Change 2: Add early cd to main repo (After Line 103, in State 2)

**Insert after line 103:**
```bash
2. Navigate to main repository (must be done BEFORE any worktree operations):
   ```bash
   echo "📍 Navigating to main repository..."
   cd "$MAIN_REPO" || {
       echo "❌ ERROR: Failed to navigate to main repo at $MAIN_REPO"
       exit 1
   }
   echo "  Current directory: $(pwd)"
   ```
```

#### Change 3: Add safety verification (After new step 2)

**Insert after new step 2:**
```bash
3. Verify we're in main repo, not a worktree:
   ```bash
   # Worktrees have .git as a FILE, main repo has .git as a DIRECTORY
   if [ ! -d .git ]; then
       echo "❌ ERROR: Not in main repository (no .git directory found)"
       echo "Current location: $(pwd)"
       exit 1
   fi
   echo "  ✅ Verified: In main repository"
   ```
```

#### Change 4: Update step numbering

All subsequent steps in State 2 need to be renumbered:
- Old step 3 (compaction history check) becomes step 4
- Old step 4 (archived session check) becomes step 5
- Old step 5 (present verification) becomes step 6

#### Change 5: Remove redundant cd from State 3

State 3 (REMOVE_WORKTREE) currently has:
```bash
3. Navigate to main repo:
   ```bash
   cd "$MAIN_REPO"
   ```
```

This becomes redundant since we already cd'd in State 2. Replace with:
```bash
3. Verify still in main repo:
   ```bash
   if [ ! -d .git ]; then
       echo "❌ ERROR: Lost main repo location"
       exit 1
   fi
   ```
```

### Changes to Other Files

**scripts/compact-issue.sh**: No changes needed (doesn't manipulate worktrees)

**commands/cleanup.md**: No changes needed (documentation only)

## Acceptance Criteria

### Functional Requirements

1. **Main Repo Navigation**
   - [ ] cleanup-agent must cd to main repository BEFORE any worktree removal
   - [ ] cd operation must fail-fast if it cannot find main repo
   - [ ] Agent must verify it's in main repo after cd

2. **Safety Checks**
   - [ ] Agent must verify .git is a directory (not a file) before worktree removal
   - [ ] Agent must refuse to proceed if still inside a worktree
   - [ ] Clear error messages if safety checks fail

3. **Robustness**
   - [ ] MAIN_REPO detection must work for any worktree path structure
   - [ ] Must work when worktrees are nested subdirectories
   - [ ] Must work when worktrees are sibling directories
   - [ ] Must work when worktrees are in completely different paths

### Testing Requirements

1. **Test Scenario 1: Cleanup from inside worktree**
   ```bash
   cd /Users/cybermelon/.claude/worktrees/issue-91-cleanup-agents-cd
   # Spawn cleanup-agent
   # Expected: Agent navigates to /Users/cybermelon/.claude before removal
   # Expected: Worktree removed successfully
   # Expected: No "working directory" errors
   ```

2. **Test Scenario 2: Cleanup from main repo**
   ```bash
   cd /Users/cybermelon/.claude
   # Spawn cleanup-agent
   # Expected: Agent already in main repo, continues normally
   # Expected: Worktree removed successfully
   ```

3. **Test Scenario 3: Cleanup from random directory**
   ```bash
   cd /tmp
   # Spawn cleanup-agent
   # Expected: Agent navigates to main repo
   # Expected: Worktree removed successfully
   ```

### Documentation Requirements

1. **cleanup-agent.md**
   - [ ] Update State 2 to include early navigation
   - [ ] Add safety verification steps
   - [ ] Update MAIN_REPO calculation
   - [ ] Update step numbering

2. **Anti-Patterns Section**
   - [ ] Add warning: "❌ Removing worktree from within the worktree directory"
   - [ ] Explain why this causes bash session failures

## Non-Goals

- Fixing other worktree-related commands (merge, compact, etc.) - out of scope
- Changing directory structure of worktrees - architectural decision
- Adding interactive prompts - cleanup-agent is autonomous

## Technical Constraints

- Must maintain backward compatibility with existing .orchestration/ structure
- Must work on both macOS and Linux (git behavior may differ)
- Must handle edge cases: symlinks, relative paths, etc.

## Success Metrics

- Zero "No such file or directory" errors during cleanup
- 100% success rate for cleanup operations (when compaction verified)
- Clear error messages when safety checks fail

## Rollout Plan

1. **Development**: Implement changes in issue-91 worktree
2. **Testing**: Manually test all 3 scenarios listed above
3. **Validation**: Ensure no regressions in compaction workflow
4. **Deployment**: Merge to main branch
5. **Verification**: Monitor next few issue cleanups for errors

## Dependencies

- No external dependencies
- No breaking changes to other agents
- Compatible with existing orchestration workflow

## Open Questions

None - solution is straightforward.

## Appendix

### Git Worktree Internals

**Main Repository:**
- Has `.git` as a **directory**
- `git rev-parse --git-common-dir` returns `.git`
- `git rev-parse --show-toplevel` returns repo root

**Worktree:**
- Has `.git` as a **file** (contains path to main .git)
- `git rev-parse --git-common-dir` returns path to main repo's `.git`
- `git rev-parse --show-toplevel` returns worktree root

This difference allows us to detect whether we're in main repo or worktree.

### Alternative Solutions Considered

**Option 1: Always require cleanup from main repo**
- Rejected: Too restrictive, breaks autonomous workflow

**Option 2: Spawn cleanup in new shell with explicit cwd**
- Rejected: Overly complex, doesn't solve root cause

**Option 3: Use pushd/popd for directory navigation**
- Rejected: Unnecessary complexity, simple cd is sufficient

**Option 4 (Selected): Fix MAIN_REPO detection and cd early**
- Robust, simple, fixes root cause
- Minimal changes to existing workflow
