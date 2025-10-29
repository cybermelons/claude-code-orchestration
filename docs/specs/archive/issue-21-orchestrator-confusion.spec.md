# Implementation Specification: Orchestrator Confusion: Working in Main Instead of Worktree

**Issue**: #21
**Created**: 2025-10-01
**Status**: Ready for Implementation
**Last Sync**: 2025-10-01T03:35:00Z

## Overview

## Problem Description

During orchestration of Issue #76 in life-hud project, the orchestrator attempted to work in the main source tree instead of the isolated worktree environment.

## What Happened

1. Issue #76 was loaded using `/issue-load 76`
2. Worktree was properly created at `/home/cybermelon/repos/life-hud/worktrees/issue-76-feature-tags-system-for/`
3. However, orchestrator's working directory remained at `/home/cybermelon/repos/life-hud` (main repo)
4. Orchestrator attempted to copy files FROM worktree TO main source tree
5. This violates the fundamental principle: **All work happens in isolated worktrees**

## Why This Happened

### Root Cause Analysis

1. **PWD Not Changed**: After `issue-load.sh` script execution, the working directory wasn't changed to the worktree
   - Script output: "Switched to: /home/cybermelon/repos/life-hud/worktrees/issue-76-feature-tags-system-for"
   - But `pwd` still showed: `/home/cybermelon/repos/life-hud`

2. **Missing Context Cue**: The orchestrator didn't recognize being in the wrong directory despite clear signals:
   - TagManager existed in worktree: `./worktrees/issue-76-feature-tags-system-for/src/lib/services/tag-manager.ts`
   - TagManager missing in main: `./src/lib/services/` (no tag-manager.ts)

3. **Incorrect Mental Model**: Orchestrator thought:
   - "TagManager needs to be copied from worktree to main source tree"
   - Instead of: "I should BE in the worktree working on the implementation"

## Impact

- Risk of contaminating main branch with incomplete work
- Breaking the isolation principle of worktree-based development
- Could cause merge conflicts and integration issues
- Violates the 12-factor orchestration pattern

## Prevention Strategies

### 1. Explicit Directory Change in issue-load.sh
```bash
# After creating/switching to worktree
cd "$WORKTREE_PATH"
echo "📍 Working directory: $(pwd)"
```

### 2. Orchestrator Validation Check
Add to compute-state.py or as orchestrator behavior:
```python
def validate_working_directory():
    cwd = os.getcwd()
    if 'worktrees/issue-' not in cwd:
        return {
            'error': 'Not in worktree directory',
            'current': cwd,
            'expected_pattern': '*/worktrees/issue-*'
        }
```

### 3. Clear Visual Indicators
- Include PWD in orchestrator status reports
- Show warning if not in worktree directory
- Add validation before any file operations

### 4. Update Orchestration Behavioral Pattern
Add to orchestrator instructions:
- **ALWAYS verify**: `pwd` shows worktree path before any operations
- **NEVER work in main**: All changes happen in worktrees
- **CHECK location**: If path doesn't contain 'worktrees/issue-', stop and correct

## Proposed Fix

1. Update issue-load.sh to explicitly change directory
2. Add working directory validation to compute-state.py
3. Update orchestrator behavioral patterns with explicit PWD checks
4. Add pre-operation hooks that verify worktree context

## Severity
High - This could lead to direct modification of main branch

## Labels
orchestration-bug, worktree-confusion, context-management

## Acceptance Criteria

- [ ] `issue-load.sh` explicitly changes working directory to worktree after creation/switch
- [ ] `compute-state.py` includes working directory validation in output
- [ ] `compute-state.py` emits warning when not in worktree directory
- [ ] Claude Code UI displays current working directory in status reports
- [ ] Pre-operation hooks verify worktree context before file operations
- [ ] Test scenario: Loading issue and checking pwd shows correct worktree path
- [ ] Test scenario: Running compute-state.py outside worktree shows clear warning

## Implementation Scope

### In Scope
- [ ] Modify `issue-load.sh` to change directory after worktree operations
- [ ] Add working directory validation to `compute-state.py`
- [ ] Add warning output when not in worktree
- [ ] Update orchestration behavioral patterns documentation
- [ ] Create test scenarios to validate fixes

### Out of Scope
- Retroactive fixes to existing worktrees (manual cleanup acceptable)
- Automatic directory switching in Claude Code terminal (shell limitation)
- UI modifications beyond textual warnings

## Technical Requirements

### Script Changes: `issue-load.sh`

**Location**: `~/.claude/commands/issue-load.sh`

**Required Changes**:
```bash
# After worktree creation/switching, add explicit cd command
cd "$WORKTREE_PATH" || {
    echo "❌ Failed to change to worktree directory"
    exit 1
}
echo "📍 Working directory: $(pwd)"
```

**Output Format**:
```
Switched to: /path/to/worktree
📍 Working directory: /path/to/worktree
```

### Script Changes: `compute-state.py`

**Location**: `~/.claude/scripts/compute-state.py`

**Add Working Directory Validation**:
```python
def validate_working_directory():
    """Validate that we're in a worktree directory."""
    cwd = os.getcwd()
    if 'worktrees/issue-' not in cwd:
        return {
            'valid': False,
            'current_directory': cwd,
            'expected_pattern': '*/worktrees/issue-*',
            'warning': '⚠️  Not in worktree directory! All orchestration work must happen in worktrees.'
        }
    return {
        'valid': True,
        'current_directory': cwd,
        'worktree_path': extract_worktree_path(cwd)
    }
```

**Add to State Output**:
```json
{
  "issue_number": 21,
  "working_directory": {
    "valid": true,
    "current_directory": "/home/user/.claude/worktrees/issue-21-...",
    "worktree_path": "worktrees/issue-21-..."
  },
  "current_phase": "discussion",
  ...
}
```

**When Invalid**:
```json
{
  "error": "Invalid working directory",
  "working_directory": {
    "valid": false,
    "current_directory": "/home/user/.claude",
    "expected_pattern": "*/worktrees/issue-*",
    "warning": "⚠️  Not in worktree directory! All orchestration work must happen in worktrees."
  }
}
```

## Dependencies

### Internal Dependencies
- `~/.claude/commands/issue-load.sh` - Script that sets up worktrees
- `~/.claude/scripts/compute-state.py` - State computation script
- `~/.claude/scripts/session-helpers.sh` - Session management utilities
- `.context/session-log.xml` - Session state log

### External Dependencies
- Git worktree functionality
- Bash shell environment
- Python 3.x for compute-state.py

## Implementation Plan

### Phase 1: Script Modifications
1. Update `issue-load.sh` to add explicit `cd` command after worktree operations
2. Add working directory output to show current location
3. Test that script correctly changes directory

### Phase 2: State Validation
1. Add `validate_working_directory()` function to `compute-state.py`
2. Include working directory validation in state output
3. Add warning when not in worktree directory
4. Test validation with both valid and invalid directories

### Phase 3: Documentation & Testing
1. Update orchestration behavioral patterns documentation
2. Create test scenarios to validate all fixes
3. Document expected behavior for future reference

## Validation Criteria

### Script Testing
- [ ] `issue-load.sh` changes directory to worktree after execution
- [ ] Working directory output matches actual pwd
- [ ] Script fails gracefully if cd fails

### State Validation Testing
- [ ] `compute-state.py` detects valid worktree directory
- [ ] `compute-state.py` detects invalid (non-worktree) directory
- [ ] Warning message displayed when not in worktree
- [ ] JSON output includes working_directory field

### Integration Testing
- [ ] Load issue with `/issue-load {N}` and verify pwd is correct
- [ ] Run `compute-state.py` from worktree shows valid status
- [ ] Run `compute-state.py` from main repo shows warning
- [ ] Orchestrator presents clear working directory information

## Risk Assessment

### High Risk
- **Shell Environment Limitations**: Bash scripts cannot change the parent shell's working directory
  - *Impact*: `issue-load.sh` can output the path, but Claude Code's terminal won't automatically cd
  - *Mitigation*: Clear messaging that shows the correct path; orchestrator must validate location
  - *Acceptance*: This is a shell limitation; scripts can only change their own process directory

### Medium Risk
- **Backward Compatibility**: Existing worktrees may have incorrect working directory context
  - *Mitigation*: Validation warnings will catch this; manual cd required for existing sessions

### Low Risk
- **Python Script Changes**: Adding validation is low-risk addition to existing functionality
  - *Mitigation*: Preserve existing behavior; validation is additive only

## Documentation Requirements

- [ ] Update `~/.claude/README.md` with worktree working directory expectations
- [ ] Add troubleshooting section for "Not in worktree" errors
- [ ] Document shell limitation (scripts can't change parent shell directory)
- [ ] Update orchestration behavioral patterns with validation checks

## Definition of Done

- [ ] All acceptance criteria implemented
- [ ] `issue-load.sh` outputs working directory after operations
- [ ] `compute-state.py` includes working directory validation
- [ ] Test scenarios validate both valid and invalid directory detection
- [ ] Documentation updated with troubleshooting guidance
- [ ] No regressions in existing orchestration functionality

---

## DEBATE MARKERS

<!-- Use these markers to flag areas needing discussion -->

### 🤔 DEBATE: Shell Directory Change Limitation
**Question**: How should we handle the shell limitation where scripts cannot change parent shell's directory?
**Options**:
- A) Accept limitation, provide clear output showing correct path, rely on validation warnings
- B) Create wrapper function that sources the script instead of executing it
- C) Require manual `cd` after script execution

**Decision**: **Option A** - Accept limitation as a shell environment constraint. Scripts will output the target path clearly, and `compute-state.py` will validate and warn if not in correct directory. This is the most robust approach that works across all environments.

**Rationale**:
- Sourcing scripts (Option B) is fragile and non-standard
- Manual cd (Option C) is error-prone without validation
- Clear output + validation (Option A) provides safety net

### 🤔 DEBATE: Validation Strictness
**Question**: Should `compute-state.py` fail hard or warn when not in worktree?
**Options**:
- A) Fail with error exit code (prevents orchestration outside worktree)
- B) Warn but continue (allows inspection of state from any location)

**Decision**: **Option B** - Warn but continue. The validation should inform the orchestrator of the issue, but not prevent state inspection from other locations. This allows debugging and troubleshooting.

**Rationale**:
- Hard failure prevents useful diagnostic operations
- Warning provides clear signal without blocking all functionality
- Orchestrator can decide whether to proceed based on warning

---

## Implementation Notes

<!-- Notes and decisions made during implementation -->

## Divergences from Spec

<!-- Track any deviations from original specification during implementation -->

<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->