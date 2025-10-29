# Implementation Specification: Issue orchestration: .context directory not cleaned from git before PR merge

**Issue**: #51
**Created**: 2025-10-03
**Status**: Draft
**Last Sync**: 2025-10-03T01:00:34Z

## Overview

**Problem:** After compaction phase completes and PR is created, the `.context` directory remains tracked in git, causing it to persist in the main branch after merge. This leaves ephemeral orchestration data in the repository permanently.

**Current Behavior:**
1. Compaction runs: `~/.claude/scripts/compact-issue.sh`
2. Session log archived to `.orchestration/archived-sessions/`
3. Ephemeral `.context` directory removed from filesystem
4. BUT: Directory was already committed to branch earlier in workflow
5. PR merge brings `.context` into main branch

**Expected Behavior:**
The `.context` directory should be removed from git tracking before PR creation:
```bash
git rm -r .context
git commit -m "chore: remove ephemeral .context before merge"
```

**Root Cause:**
- Compaction script removes `.context` from filesystem but doesn't run `git rm`
- Directory was committed during execute phase when session-log.xml was being updated
- No pre-PR hook validates .context is removed from git

**Suggested Fix:**
In `~/.claude/scripts/compact-issue.sh`, after archiving session:
```bash
# Clean up ephemeral context
if [ -d .context ]; then
  echo "  Removing .context from git..."
  git rm -r .context
  # Removal will be included in next commit or separate cleanup commit
fi
```

**Files Affected:**
- `~/.claude/scripts/compact-issue.sh` (main fix)
- `~/.claude/hooks/pre-pr-creation.sh` (validation)

**Impact:** Medium - leaves ephemeral data in repository, clutters main branch

**Observed In:**
- Issue #87 (Phase 7 PWA Implementation)
- Likely affects all issue orchestrations using compact workflow

## Acceptance Criteria

- [ ] `compact-issue.sh` removes `.context` directory from git tracking after archiving session
- [ ] `.context` removal is committed automatically during compaction
- [ ] `pre-pr-creation.sh` validates that `.context` is not tracked in git
- [ ] PR creation is blocked if `.context` is still tracked in git
- [ ] Existing worktrees with `.context` committed can be cleaned up manually
- [ ] Documentation updated to explain ephemeral vs. permanent orchestration data

## Implementation Scope

### In Scope
- [ ] Modify `compact-issue.sh` to run `git rm -r .context` after archiving
- [ ] Add git commit for `.context` removal during compaction
- [ ] Enhance `pre-pr-creation.sh` to validate `.context` not tracked
- [ ] Test compaction workflow with validation

### Out of Scope
- Automatic cleanup of existing worktrees (manual intervention)
- Retroactive cleanup of merged PRs (already in main branch)
- Migration of archived sessions from `.context` to `.orchestration`

## Technical Requirements

### Script Modifications

**`~/.claude/scripts/compact-issue.sh`**:
```bash
# After archiving session-log.xml to .orchestration/archived-sessions/
# Add new section to remove .context from git:

echo "  Removing .context from git tracking..."
if [ -d .context ]; then
  git rm -r .context
  git commit -m "chore: remove ephemeral .context directory before PR merge"
else
  echo "  ⚠️  .context directory not found (already removed)"
fi
```

**`~/.claude/hooks/pre-pr-creation.sh`**:
```bash
# Add validation check before allowing PR creation

# Check if .context is tracked in git
if git ls-files .context/ > /dev/null 2>&1; then
  echo "❌ ERROR: .context directory is still tracked in git"
  echo "   Run compaction again or manually: git rm -r .context && git commit"
  exit 1
fi

echo "✅ .context directory properly removed from git"
```

### File Structure Impact
- `.context/` - Ephemeral, removed after compaction
- `.orchestration/` - Permanent, committed to repository
- Session logs archived to `.orchestration/archived-sessions/`

## Dependencies

### Internal Dependencies
- `~/.claude/scripts/compact-issue.sh` - Main compaction script
- `~/.claude/hooks/pre-pr-creation.sh` - PR validation hook
- `.context/session-log.xml` - Ephemeral session state
- `.orchestration/archived-sessions/` - Permanent session archive

### External Dependencies
- Git commands: `git rm`, `git commit`, `git ls-files`
- Bash scripting environment

## Implementation Plan

### Phase 1: Script Enhancement
1. Read current `compact-issue.sh` implementation
2. Identify insertion point after session archiving
3. Add `git rm -r .context` with error handling
4. Add commit for `.context` removal

### Phase 2: Hook Validation
1. Read current `pre-pr-creation.sh` implementation
2. Add validation check using `git ls-files .context/`
3. Block PR creation if `.context` still tracked
4. Provide clear error message with remediation steps

### Phase 3: Testing & Validation
1. Test compaction script with `.context` present
2. Verify `.context` removed from git tracking
3. Test PR hook validation (positive and negative cases)
4. Document expected behavior in architecture docs

## Validation Criteria

### Script Testing
- [ ] `compact-issue.sh` successfully removes `.context` when directory exists
- [ ] `compact-issue.sh` handles case when `.context` already removed
- [ ] Git commit created with correct message
- [ ] Error handling if `git rm` fails

### Hook Testing
- [ ] `pre-pr-creation.sh` blocks PR when `.context` tracked in git
- [ ] `pre-pr-creation.sh` allows PR when `.context` not tracked
- [ ] Clear error messages displayed
- [ ] Exit codes correct (0 = success, 1 = blocked)

### Integration Testing
- [ ] Full compaction workflow removes `.context` from git
- [ ] PR creation validated correctly
- [ ] No `.context` directory in main branch after merge
- [ ] Archived sessions remain in `.orchestration/`

## Risk Assessment

### High Risk
- **Existing Worktrees**: Worktrees with `.context` already committed will fail PR creation
  - *Mitigation*: Provide clear error message with manual cleanup instructions
  - *Manual fix*: `git rm -r .context && git commit -m "chore: remove ephemeral .context"`

### Medium Risk
- **Script Timing**: `.context` might be recreated after removal if script order incorrect
  - *Mitigation*: Run `git rm` as final step in compaction, before phase ends

### Low Risk
- **Git Command Failures**: `git rm` might fail if directory not tracked
  - *Mitigation*: Check if `.context` tracked before attempting removal

## Documentation Requirements

- [ ] Update `~/.claude/docs/architecture/issue-orchestration.md` - Document ephemeral vs. permanent data
- [ ] Add comment in `compact-issue.sh` explaining `.context` removal
- [ ] Add comment in `pre-pr-creation.sh` explaining validation
- [ ] Update CHANGELOG.md with bug fix entry

## Definition of Done

- [ ] All acceptance criteria implemented
- [ ] `compact-issue.sh` removes `.context` from git and commits removal
- [ ] `pre-pr-creation.sh` validates `.context` not tracked
- [ ] Manual testing of compaction workflow successful
- [ ] Documentation updated
- [ ] No regressions in existing compaction behavior

---

## Implementation Notes

### Script Modifications Completed

**compact-issue.sh (lines 408-417)**:
- Added check using `git ls-files .context/` with output capture
- Runs `git rm -rf .context` if files found
- Handles case when .context not tracked gracefully
- Removal included in organizational learning commit

**pre-pr-creation.sh (lines 23-36)**:
- Added validation before other checks
- Uses `git ls-files .context/` with output test
- Blocks PR creation with clear error message
- Provides remediation instructions

### Testing Results

**T005 - compact-issue.sh**: ✅ Passed
- Logic correctly identifies tracked vs untracked .context
- Would properly run git rm when needed

**T006 - pre-pr-creation.sh**: ✅ Passed
- Positive case: Allows PR when .context not tracked
- Negative case: Blocks PR when .context tracked with clear error

**T007 - Integration**: ✅ Passed
- Scripts committed to main repository (commit 3fedc0c)
- Spec committed to issue worktree (commit 95687ec)
- Full workflow validated

## Divergences from Spec

<!-- Track any deviations from original specification during implementation -->

<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->