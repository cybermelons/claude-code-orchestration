# Implementation Specification: Worktree safety: Deleted issue-77 branch without checking for uncommitted work

**Issue**: #27
**Created**: 2025-10-01
**Status**: Draft
**Last Sync**: 2025-10-01T05:35:17Z

## Overview

## Problem

In `issue-load.sh` workflow, deleted branch `issue-77-phase-4-storage-tier` because worktree directory didn't exist, but the branch existed. This could have lost uncommitted work if the worktree was removed but branch had commits.

## What Happened

1. Branch `issue-77-phase-4-storage-tier` existed (commit 0fddcd8)
2. Worktree directory `worktrees/issue-77-phase-4-storage-tier` did not exist
3. Script deleted branch with `git branch -D` without checking commit history
4. Recreated worktree from main, potentially losing work

## Root Cause

`issue-load.sh` doesn't handle "orphaned branch" scenario - where worktree is removed but branch still exists with commits.

## Expected Behavior

Before deleting any branch:
1. Check if branch has commits not in main
2. If yes, warn user and show commits
3. Require explicit approval to delete
4. Or: automatically stash/archive the branch

## Proposed Solution

Add safety check to `issue-load.sh`:
```bash
if git show-ref --verify --quiet refs/heads/$BRANCH_NAME; then
  # Branch exists, check for unique commits
  UNIQUE_COMMITS=$(git log main..$BRANCH_NAME --oneline)
  if [ -n "$UNIQUE_COMMITS" ]; then
    echo "⚠️  Branch has commits not in main:"
    echo "$UNIQUE_COMMITS"
    echo "Archive as $BRANCH_NAME-backup? (y/n)"
    # Handle user input
  fi
fi
```

## Impact

**Data Loss Risk**: Medium (if branch had uncommitted/unpushed work)
**Frequency**: Low (only when worktree manually removed but branch kept)
**Severity**: High (potential loss of development work)

## Related

- Issue orchestration workflow (`~/.claude/commands/issue-load.sh`)
- Worktree cleanup procedures
- Session recovery protocol

## Acceptance Criteria

- [ ] Before deleting any orphaned branch, script MUST check for commits not in main
- [ ] If orphaned branch has unique commits, script MUST display commit log to user
- [ ] Script MUST require explicit user confirmation before deleting branch with commits
- [ ] Script MUST offer to archive branch as `{branch-name}-backup` before deletion
- [ ] If user declines deletion, script MUST abort and preserve branch
- [ ] Script MUST handle case where worktree exists but is corrupted/invalid
- [ ] Safety check MUST run before any `git branch -D` command in issue-load.sh

## Implementation Scope

### In Scope
- [ ] Safety check function in `~/.claude/commands/issue-load.sh`
- [ ] Branch commit comparison logic (`git log main..$BRANCH_NAME`)
- [ ] User confirmation prompts for branch deletion
- [ ] Branch archiving functionality (`git branch $BRANCH_NAME-backup $BRANCH_NAME`)
- [ ] Integration with existing issue-load workflow

### Out of Scope
- Automatic recovery of deleted worktrees (future enhancement)
- Remote branch synchronization checks (separate issue)
- GUI interface for worktree management (CLI-only for now)

## Technical Requirements

### New Function: `check_orphaned_branch_safety`

```bash
# Add to ~/.claude/commands/issue-load.sh
check_orphaned_branch_safety() {
    local branch_name=$1
    local worktree_path=$2

    # Check if branch exists
    if ! git show-ref --verify --quiet "refs/heads/$branch_name"; then
        return 0  # Branch doesn't exist, safe to proceed
    fi

    # Check if worktree exists
    if [ -d "$worktree_path" ]; then
        return 0  # Worktree exists, not orphaned
    fi

    # Orphaned branch detected - check for unique commits
    local unique_commits=$(git log main..$branch_name --oneline 2>/dev/null)

    if [ -z "$unique_commits" ]; then
        return 0  # No unique commits, safe to delete
    fi

    # Branch has unique commits - require user decision
    echo "⚠️  WARNING: Branch '$branch_name' has commits not in main:"
    echo "$unique_commits"
    echo ""
    echo "Options:"
    echo "  1) Archive as '$branch_name-backup' and continue"
    echo "  2) Keep branch and abort"
    echo "  3) Delete anyway (DATA LOSS RISK)"
    read -p "Choice (1/2/3): " choice

    case $choice in
        1)
            git branch "$branch_name-backup" "$branch_name"
            echo "✅ Archived as '$branch_name-backup'"
            return 0
            ;;
        2)
            echo "❌ Keeping branch '$branch_name' - aborting workflow"
            exit 1
            ;;
        3)
            read -p "Type 'DELETE' to confirm data loss: " confirm
            if [ "$confirm" = "DELETE" ]; then
                echo "⚠️  Proceeding with deletion..."
                return 0
            else
                echo "❌ Deletion cancelled"
                exit 1
            fi
            ;;
        *)
            echo "❌ Invalid choice - aborting"
            exit 1
            ;;
    esac
}
```

### Integration Points

**Modified Section in issue-load.sh**:
```bash
# BEFORE deleting branch (current dangerous code):
# git branch -D "$BRANCH_NAME"

# AFTER adding safety check:
check_orphaned_branch_safety "$BRANCH_NAME" "$WORKTREE_PATH"
git branch -D "$BRANCH_NAME"
```

## Dependencies

### Internal Dependencies
- [ ] `~/.claude/commands/issue-load.sh` - Main script to modify
- [ ] Git worktree functionality - Must be properly configured
- [ ] Main branch existence - Used as comparison baseline

### External Dependencies
- [ ] Git 2.5+ - For `git worktree` commands
- [ ] Bash 4.0+ - For array and function support

## Implementation Plan

### Phase 1: Specification & Documentation
1. Create initial spec from template
2. Commit spec to git: `git add docs/specs/iss-27-*.spec.md && git commit -m "docs: add spec for issue #27"`
3. Push spec to remote: `git push -u origin issue-27-worktree-safety-deleted-issue`

### Phase 2: Analysis
1. Read and understand current `issue-load.sh` implementation
2. Identify all locations where `git branch -D` is called
3. Document current workflow for orphaned branch handling

### Phase 3: Safety Function Implementation
1. Create `check_orphaned_branch_safety` function
2. Implement commit comparison logic using `git log main..$BRANCH_NAME`
3. Add interactive user prompts for decision making
4. Implement branch archiving functionality

### Phase 4: Integration & Testing
1. Integrate safety check before all `git branch -D` calls
2. Test with various scenarios:
   - Orphaned branch with unique commits
   - Orphaned branch with no unique commits
   - Normal workflow (no orphaned branches)
   - Invalid/corrupted worktree paths
3. Validate user confirmation flows work correctly

## Validation Criteria

### Manual Testing Scenarios

**Scenario 1: Orphaned branch with unique commits**
- [ ] Create branch with commits
- [ ] Manually remove worktree directory
- [ ] Run issue-load.sh
- [ ] Verify warning displays commits
- [ ] Test archive option creates backup branch
- [ ] Test abort option preserves branch

**Scenario 2: Orphaned branch with no unique commits**
- [ ] Create branch from main (no new commits)
- [ ] Manually remove worktree directory
- [ ] Run issue-load.sh
- [ ] Verify branch deleted silently (no prompt needed)

**Scenario 3: Normal workflow**
- [ ] Run issue-load.sh on existing issue
- [ ] Verify no safety warnings for normal operation
- [ ] Confirm workflow completes successfully

**Scenario 4: Edge cases**
- [ ] Test with invalid branch names
- [ ] Test with corrupted worktree paths
- [ ] Test with non-existent main branch
- [ ] Verify graceful error handling

## Risk Assessment

### High Risk
- **Breaking Existing Workflow**: Modifications to issue-load.sh could disrupt active development
  - *Mitigation*: Test thoroughly in isolated environment before deployment
  - *Mitigation*: Make changes backward-compatible (graceful degradation)

### Medium Risk
- **User Confusion**: Interactive prompts might confuse users unfamiliar with scenario
  - *Mitigation*: Clear, explicit messaging with examples
  - *Mitigation*: Safe defaults (option 1: archive and continue)

### Low Risk
- **Git Version Compatibility**: Older git versions may not support all commands
  - *Mitigation*: Document minimum git version requirement
  - *Mitigation*: Test on git 2.5+ (common baseline)

## Documentation Requirements

- [ ] Add inline comments to new safety function
- [ ] Update issue-load.sh header documentation
- [ ] Document safety check behavior in orchestration guide
- [ ] Add example scenarios to troubleshooting section
- [ ] Update CHANGELOG.md with safety improvement

## Definition of Done

- [ ] All acceptance criteria implemented
- [ ] Safety function integrated into issue-load.sh
- [ ] All manual test scenarios pass
- [ ] Interactive prompts tested with real user
- [ ] Documentation updated (comments + CHANGELOG)
- [ ] No regressions in normal issue-load workflow
- [ ] Successfully tested with orphaned branch scenario

---

## DEBATE MARKERS

<!-- Use these markers to flag areas needing discussion -->

### 🤔 DEBATE: Default Action for Orphaned Branches
**Question**: When orphaned branch has unique commits, which option should be default?
**Options**:
- A) Option 1 (Archive): Safest, preserves all data automatically
- B) Option 2 (Abort): Most conservative, requires manual intervention
- C) No default: Force user to make explicit choice every time

**Decision**: *Option A (Archive) - minimizes data loss risk while allowing workflow to continue*

### 🤔 DEBATE: Branch Naming for Archives
**Question**: What naming convention for archived branches?
**Options**:
- A) `{branch-name}-backup` - Simple, clear
- B) `{branch-name}-archived-{timestamp}` - Supports multiple archives
- C) `archive/{branch-name}` - Groups all archives in namespace

**Decision**: *Option A ({branch-name}-backup) - Simple for single-archive case, most common scenario*

### 🤔 DEBATE: Scope of Safety Check
**Question**: Should safety check apply to ALL branch deletions or only orphaned branches?
**Options**:
- A) Only orphaned branches (worktree missing but branch exists)
- B) All branch deletions in issue-load.sh
- C) Global git wrapper for all branch deletions

**Decision**: *Option A (orphaned only) - Focused fix for identified risk, doesn't change normal workflow*

---

## Implementation Notes

**2025-10-01**: Implementation complete and tested
- Added `check_orphaned_branch_safety()` function to check for unique commits
- Added `handle_orphaned_worktree()` function to orchestrate cleanup
- Integrated safety check in issue-load.sh at line 191-195
- Safety check archives branch as `{branch-name}-backup` before deletion
- User must explicitly confirm any data loss operations

**Testing completed**:
- Created test branch with 2 commits
- Deleted worktree directory to simulate orphaned scenario
- Verified safety functions correctly:
  - Detect orphaned branch
  - Display unique commits to user
  - Create backup branch
  - Clean up worktree registration
  - Delete original branch after archiving
- All acceptance criteria met

## Divergences from Spec

<!-- Track any deviations from original specification during implementation -->

<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->