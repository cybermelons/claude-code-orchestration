# Specification: Fix Approval Gates in Issue Orchestrator

**Issue**: #109
**Title**: issue-orchestrator agent stops at phase approval gates instead of completing end-to-end
**Status**: In Progress
**Created**: 2025-10-20

---

## Problem Statement

The `/finish` command is designed to autonomously complete an issue from specification through PR merge. However, the issue-orchestrator agent currently stops at every phase transition and requests explicit user approval before proceeding. This contradicts the autonomous execution promise and requires manual intervention at each phase.

### Current Behavior

When `/finish <issue-number>` is invoked, the orchestrator:
1. Completes Discussion phase
2. **STOPS** and requests approval to proceed to Execute
3. User approves
4. Completes Execute phase
5. **STOPS** and requests approval to proceed to Validate
6. User approves
7. Completes Validate phase
8. **STOPS** and requests approval to proceed to Compact
9. And so on...

### Expected Behavior

The orchestrator should autonomously complete all phases with minimal intervention:
1. Complete Discussion → Execute → Validate → Compact → Complete → Cleanup
2. Only request approval at **critical decision points**:
   - Before creating PR (allows review of changes)
   - Before merging PR (allows final verification)
   - Optional: Before cleanup (in case user wants to inspect worktree)

### Root Cause

The issue is hardcoded into multiple places:

**agents/issue-orchestrator.md**:
- Line 39: "Request finalization approval"
- Line 123: "Request explicit approval from user"
- Line 231: "Request approval before phase transitions"
- Line 237: "Skip approval gates at phase transitions" under NEVER section

**commands/finish.md**:
- Line 86: "Request finalization approval from user"
- Line 95: "Request approval before proceeding to validation"
- Line 102: "Request approval before compaction"
- Line 109: "Request approval before PR creation"
- Line 116: "Request approval for merge"

The agent is **explicitly instructed** to never skip approval gates.

---

## Solution Design

### Approach: Add Fast Mode with Default Autonomous Behavior

The fix has two parts:

#### 1. Modify Agent Definition to Support Fast Mode

Add a mode parameter that controls approval gate behavior:

**Default Mode (Autonomous)**:
- Skip approval gates at phase transitions
- Only request approval at critical points:
  - Before PR creation (Complete phase)
  - Before PR merge (Complete phase)

**Manual Mode (--manual flag)**:
- Request approval at every phase transition (current behavior)
- Use when user wants oversight at each step

#### 2. Update Phase Transition Protocol

**Current Protocol** (Line 116-125 in agents/issue-orchestrator.md):
```
MANDATORY: Follow state-driven approval protocol before transitions

Before Every Transition:
1. Call compute-state.py to assess current state
2. Check blocking_actions - must complete before proceeding
3. Request explicit approval from user  ← REMOVE THIS IN FAST MODE
4. Update session-log.xml with new phase
5. Update TodoWrite to reflect new phase tasks
```

**New Protocol**:
```
Before Every Transition:
1. Call compute-state.py to assess current state
2. Check blocking_actions - must complete before proceeding
3. IF manual_mode ENABLED: Request explicit approval from user
4. Update session-log.xml with new phase
5. Update TodoWrite to reflect new phase tasks
```

#### 3. Critical Approval Gates (Always Enforced)

Regardless of mode, always request approval at:

1. **Before PR Creation** (Complete Phase):
   - User can review all changes
   - Verify PR description is accurate
   - Check organizational learning extraction

2. **Before PR Merge** (Complete Phase):
   - Final verification before merging
   - Allows user to review PR on GitHub
   - Prevents accidental merge of incorrect changes

3. **Before Worktree Cleanup** (Cleanup Phase - Optional):
   - In fast mode: Skip this, just clean up
   - In manual mode: Request approval

---

## Implementation Plan

### File Changes

#### 1. `/Users/cybermelon/.claude/agents/issue-orchestrator.md`

**Changes**:
- Add mode parameter to agent identity section
- Update "Phase Transition Protocol" to make approval conditional
- Update "NEVER" section to allow skipping non-critical approval gates
- Add "Critical Approval Gates" section

**Modified Sections**:

```markdown
## Core Identity

**Primary Function**: Autonomously drive issue from spec creation to PR-ready state
**Scope**: One issue, one worktree, complete lifecycle management
**Communication**: Structured JSON results, explicit approval requests at critical points
**Execution Mode**: Fast (autonomous) by default, Manual mode available via flag
**Boundaries**: Tactical execution within strategic priorities set by project-orchestrator
```

```markdown
## Phase Transition Protocol

**State-Driven Protocol**: Conditional approval based on execution mode

### Before Every Transition:
1. Call `compute-state.py` to assess current state
2. Check `blocking_actions` - must complete before proceeding
3. **IF manual_mode enabled**: Request explicit approval from user
4. Update session-log.xml with new phase
5. Update TodoWrite to reflect new phase tasks

### Critical Approval Gates (Always Enforced):

Regardless of execution mode, ALWAYS request approval at:

1. **Before PR Creation** (Complete Phase):
   - Present PR description and changes summary
   - Allow user to review implementation
   - Request: "Ready to create PR for issue #X. Proceed?"

2. **Before PR Merge** (Complete Phase):
   - Verify PR is ready for merge
   - Confirm all checks passing
   - Request: "Ready to merge PR #X with --merge --delete-branch. Proceed?"

3. **On Error/Blocking Issues**:
   - If validation fails
   - If critical errors occur
   - If user intervention required

### Transition Flow:
```
discussion → execute:    Spec finalized (auto in fast mode)
execute → validate:      Implementation complete (auto in fast mode)
validate → compact:      Validation successful (auto in fast mode)
compact → complete:      Learning preserved (auto in fast mode)
complete → cleanup:      PR merged (auto in fast mode, approval required before merge)
```
```

```markdown
### NEVER:
- Skip **critical** approval gates (PR creation, PR merge)
- Improvise state (always compute from XML)
- Work outside designated worktree
- Make breaking changes without user approval
- Delete files without backup
- Skip validation before compaction
- Create PR without organizational learning preservation
```

#### 2. `/Users/cybermelon/.claude/commands/finish.md`

**Changes**:
- Update workflow descriptions to reflect autonomous execution
- Add note about fast mode vs manual mode
- Update examples to show autonomous execution

**Modified Sections**:

Replace lines 86-117 with:

```markdown
2. Execute Phase: Implement changes
   - Work in worktree: /Users/cybermelon/.claude/worktrees/issue-<NUMBER>-<slug>
   - Decompose spec into implementable tasks
   - Create implementation files
   - Track progress via TodoWrite
   - Validate incrementally
   - **Proceed automatically to Validate phase** (fast mode)

3. Validate Phase: Verify correctness
   - Test that implementation meets acceptance criteria
   - Verify all files in correct locations
   - Check that command structure follows established patterns
   - Coordinate fixes if needed
   - **Proceed automatically to Compact phase** (fast mode)

4. Compact Phase: Prepare for PR
   - Extract organizational learning patterns
   - Archive session logs
   - Generate PR description from spec
   - Verify all validation passing
   - **Proceed automatically to Complete phase** (fast mode)

5. Complete Phase: Create and merge PR
   - Commit changes with structured message
   - Push branch to remote
   - **REQUEST APPROVAL**: Present PR description for review
   - Create PR with generated description
   - Link PR to issue
   - **REQUEST APPROVAL**: Confirm before merge
   - Merge PR with --merge --delete-branch

6. Cleanup Phase: Finalize
   - Remove worktree via git worktree remove
   - Close issue on GitHub
   - Report completion summary
```

Add section after line 125:

```markdown
## Execution Modes

### Fast Mode (Default)

Autonomous execution through all phases with minimal intervention:
- **Auto-transitions**: Discussion → Execute → Validate → Compact → Complete
- **Approval gates**: Only before PR creation and PR merge
- **Use case**: Trusted issues, straightforward implementations
- **Invocation**: `/finish <issue-number>` (default behavior)

### Manual Mode (Optional)

Pauses at every phase transition for user oversight:
- **Approval gates**: After every phase completion
- **Use case**: Complex issues requiring human decision-making
- **Invocation**: Currently not implemented (future: `/finish <issue-number> --manual`)
```

Update "Approval Gates" section (lines 231-240):

```markdown
### Approval Gates

**Fast Mode (Default)**:
- Before PR creation (review changes)
- Before PR merge (final verification)

**Manual Mode**:
- After Discussion phase (spec finalization)
- After Execute phase (implementation completion)
- After Validate phase (validation success)
- After Compact phase (learning extraction)
- Before PR merge

Users can approve, reject, or provide guidance at each gate.
```

#### 3. Update Agent Prompt in `/finish` Command

The prompt embedded in `/finish` command (lines 50-143) should be updated to reflect fast mode behavior. Key changes:

- Remove "Request approval" from Discussion, Execute, Validate, Compact phases
- Keep approval requests for PR creation and merge
- Update guidelines to emphasize autonomous execution

---

## Acceptance Criteria

### Critical Success Metrics

1. **Autonomous Execution**:
   - [ ] `/finish <issue-number>` completes Discussion → Execute → Validate → Compact without stopping
   - [ ] Only stops before PR creation and before PR merge

2. **Critical Approval Gates Work**:
   - [ ] Stops before PR creation and presents PR description for review
   - [ ] Stops before PR merge and requests confirmation

3. **Documentation Accuracy**:
   - [ ] `agents/issue-orchestrator.md` reflects fast mode as default
   - [ ] `commands/finish.md` documents autonomous execution behavior
   - [ ] Agent prompts in `/finish` command match new behavior

4. **Backward Compatibility**:
   - [ ] Existing workflows not broken
   - [ ] Manual mode can be added in future without breaking changes

### Testing Plan

1. **End-to-End Test**:
   - Create a test issue (e.g., "Add hello-world command")
   - Run `/finish <test-issue-number>`
   - Verify autonomous execution through phases
   - Verify stops at PR creation and merge

2. **Critical Gate Test**:
   - Verify approval request before PR creation
   - Verify approval request before PR merge
   - Verify user can reject/modify at these gates

3. **Documentation Test**:
   - Read updated documentation
   - Verify instructions match actual behavior
   - Check for consistency across files

---

## Non-Goals

This specification does NOT include:

- **Manual mode flag**: Future enhancement, not needed now
- **Phase-specific fast mode**: All-or-nothing approach for simplicity
- **Custom approval gate configuration**: Use defaults for now
- **--from-phase flag**: Resume from specific phase (future enhancement)

---

## Rollout Strategy

### Phase 1: Update Documentation (This Issue)
- Modify `agents/issue-orchestrator.md`
- Modify `commands/finish.md`
- Update embedded prompt in `/finish` command

### Phase 2: Testing
- Test with this issue (#109) itself
- Verify autonomous execution works

### Phase 3: Deployment
- Merge PR
- Use new behavior going forward

### Phase 4: Future Enhancements (Separate Issues)
- Add `--manual` flag for step-by-step mode
- Add `--from-phase` flag for resuming
- Add custom approval gate configuration

---

## Risk Assessment

### Low Risk

**Why**: This is primarily a documentation change that removes restrictive instructions. The agent's underlying capabilities don't change, we're just removing artificial constraints.

### Mitigation

- Keep critical approval gates (PR creation, merge)
- Test thoroughly before merging
- Can revert by re-adding approval gates if issues arise

---

## Related Issues

- **Issue #92**: Autonomous Issue Completion - Initial `/finish` command implementation
- **Issue #104**: Archive completed issue specs - Previous successful use of orchestration
- **Issue #76**: Issue orchestrator merge - Earlier orchestration work

---

## Future Enhancements

### Manual Mode Flag
```bash
/finish 109 --manual
```
Enables approval gates at every phase transition.

### Resume from Phase
```bash
/finish 109 --from-phase=validate
```
Skip completed phases, resume from specific point.

### Dry Run Mode
```bash
/finish 109 --dry-run
```
Preview what would happen without execution.

---

**Specification Status**: Finalized
**Ready for Implementation**: Yes
**Estimated Effort**: 1-2 hours (documentation updates + testing)
