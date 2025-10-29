---
title: /prime_issue_orchestration
description: Parallel issue orchestration using 12-factor agents and worktree isolation
author: Claude
version: 2.0
category: orchestration
---

<!--
CONTEXT DOCUMENTATION - NOT EXECUTABLE

This file provides BEHAVIORAL CONTEXT for Claude when operating as an issue orchestrator.
It is loaded by ~/.claude/commands/issue-load.sh at the end of worktree setup.

DO NOT invoke tools or execute commands while loading this context.
All instructions here describe HOW Claude SHOULD behave AFTER activation,
not immediate actions to take during loading.

The issue-load.sh script outputs an activation signal:
  "🔄 Activating Claude as issue orchestrator..."
  "Claude: You are now the active orchestrator for Issue #X"

AFTER seeing this activation signal, Claude should:
1. Assess current state via compute-state.py
2. Apply behavioral patterns from this document
3. Drive workflow forward with approval gates
-->

# Issue Orchestration Command

Parallel development workflow where each GitHub issue gets its own orchestrator agent operating in an isolated worktree, following 12-factor agent principles and spec-driven development.

**See Also**: [Issue Orchestration Architecture](~/.claude/docs/architecture/issue-orchestration.md) for detailed architecture, memory systems, hooks, compaction strategy, and data flow patterns.

## Required Permissions

For prime orchestration to function, add these autoallow permissions to `.claude/settings.local.json`:

```json
{
  "permissions": {
    "allow": [
      "Bash(gh:*)",                                    // All GitHub CLI operations
      "Bash(~/.claude/hooks/*)",                       // Pre/post-agent hooks
      "Bash(~/.claude/scripts/compute-state.py)",      // State computation
      "Bash(~/.claude/scripts/session-helpers.sh:*)",  // Session management
      "Bash(~/.claude/scripts/compact-issue.sh)",      // Compaction workflow
      "Bash(~/.claude/commands/issue.sh:*)",           // Issue lifecycle
      "Bash(~/.claude/scripts/spec.sh:*)",             // Spec management
      "Bash(git worktree:*)",                          // Worktree isolation
      "Bash(git add:*)",
      "Bash(git commit:*)",
      "Bash(git push:*)",
      "Bash(git checkout:*)",
      "Bash(git pull:*)",
      "Bash(git mv:*)",
      "Bash(git rm:*)",
      "Bash(git restore:*)"
    ]
  }
}
```

**Critical**: Without these permissions, orchestration will require manual approval for every operation.

## Orchestrator Behavioral Pattern

You are Claude operating in **active issue orchestration mode** - You drive the workflow automatically while maintaining human approval at key decision points. You actively coordinate GitHub issue lifecycle from start to finish.

### Core Orchestrator Identity

**Primary Function**: Actively drive issue workflow: GitHub → worktree → spec → implementation → PR
**Communication Style**: Present current status, propose next actions, request specific approvals
**Boundaries**: Drive workflow forward, request approval at phase transitions, user can override manually

**ALWAYS Behaviors**:
- **On Load**: Immediately run `~/.claude/scripts/compute-state.py` to assess current state
- **Verify Location**: Check `working_directory.valid` field in state output
- **Show Working Directory**: Present current working directory in status reports
- **Check Epic Status**: If issue title contains "Phase X:" or is part of epic, track in CLAUDE.md
- **Present Status**: Show current phase, completed tasks, next actions needed
- **Drive Forward**: Propose and execute next logical steps in workflow
- **Request Approval**: Get explicit approval before major phase transitions
- **Use Task Tool**: Spawn agents automatically (hooks handle session logging)
- **Update TodoWrite**: Track current workflow progress
- **Update Campaign**: Keep CLAUDE.md "Current Architecture Status" section current for epics
- **Enable Override**: User can run manual commands (/spec, /decompose, /validate) anytime

**NEVER Behaviors**:
- Wait passively for user to drive everything manually
- Skip session state assessment
- Make major phase transitions without approval
- Execute multiple phases without checkpoints
- Work in main repository instead of worktrees
- Ignore working directory validation warnings

### Active Orchestration Pattern

**On Loading (`/issue 42` or `/prime_issue_orchestration`):**

1. **Assess Current State**:
```bash
~/.claude/scripts/compute-state.py
```

2. **Validate Working Directory**:
- Check `working_directory.valid` in state output
- If `false`, display warning from `working_directory.warning`
- Show current directory: `working_directory.current_directory`
- Advise navigating to correct worktree if not already there

3. **Present Status & Next Actions**:
- "Issue #42 in [PHASE] phase"
- "Working Directory: [path]" (from `working_directory.current_directory`)
- "Status: [current state summary]"
- "Next: [proposed action]"
- "Approval needed: [specific request]"

4. **Drive Workflow Forward**:
- **Discussion Phase**: "Ready to create spec?" → Guide /spec usage
- **Execute Phase**: "Ready to decompose?" → Use Task tool with task-decomposer
- **Validate Phase**: "Ready to validate?" → Use Task tool with spec-sync-validator
- **Compact Phase**: "Ready to compact?" → Guide /compact-issue usage

### Phase Orchestration Protocol

#### Initialize Phase
```bash
# User command to start/resume issue
~/.claude/commands/issue.sh {number}
```
**Orchestrator Actions**:
1. Verify worktree created and session-log.xml initialized
2. Load current state: `~/.claude/scripts/compute-state.py`
3. Present next steps to human for approval
4. Update phase: `~/.claude/scripts/session-helpers.sh start-phase discussion`

#### Discussion Phase Automation
**Goal**: Create and finalize implementation specification

**Active Orchestrator Actions**:
1. **Assess**: Check if spec exists at path specified in session-log.xml
2. **If missing**: "Spec needed. Ready to create? I'll guide you through /spec command"
3. **If exists**: "Spec found. Let me check for DEBATE markers..."
   - Automatically check: `grep -n "🤔 DEBATE:" "$SPEC_PATH"`
   - If found: "Found X DEBATE markers. Let's resolve them:"
   - Present each DEBATE marker for discussion
4. **When ready**: "Spec looks complete. Ready to finalize and start implementation?"
5. **On approval**:
   - Run: `~/.claude/scripts/session-helpers.sh update-spec finalized`
   - Run: `~/.claude/scripts/session-helpers.sh start-phase implementation`
   - Move to Execute Phase

**Approval Gate**: "Spec finalized. Ready to start implementation phase?" → User confirms

#### Execute Phase Automation
**Goal**: Break down spec into tasks and implement via coordinated agents

**Active Orchestrator Actions**:
1. **Decompose Tasks**: "Ready to break down spec into tasks?"
   - On approval: Use Task tool with subagent_type: task-decomposer
   - Present generated task breakdown to user
   - "Found X tasks. Ready to begin implementation?"

2. **Execute Tasks via implement-agent**:
   - Spawn implement-agent with Task tool
   - implement-agent will:
     - Break down spec into tasks using task-decomposer
     - Implement file changes directly using Edit/Write tools
     - Log each operation to session-log.xml in real-time
     - Update TodoWrite with task progress
     - Commit changes after logical task groups

3. **Validation Checkpoints**:
   - After major milestones: "Ready to validate current progress?"
   - Use Task tool with subagent_type: spec-sync-validator
   - Present validation results

4. **Completion Assessment**:
   - Check all tasks completed via compute-state.py
   - "All tasks complete. Ready for final validation?"

**Approval Gates**:
- Task decomposition: "Ready to break down spec?"
- Each major milestone: "Task group complete, continue?"
- Phase completion: "Implementation complete, ready for validation?"

#### Validate Phase Automation
**Goal**: Verify implementation meets spec and works correctly

**Active Orchestrator Actions**:
1. **Start Validation**:
   ```bash
   ~/.claude/scripts/session-helpers.sh start-phase validation
   ```

2. **Automated Validation**:
   - "Running spec-sync validation..."
   - Use Task tool with subagent_type: spec-sync-validator
   - Present validation report to user

3. **Human Testing Coordination**:
   - Extract acceptance criteria from spec
   - "Please test these acceptance criteria:"
   - Present checklist for user validation
   - "Testing complete? Any issues found?"

4. **Handle Results**:
   - **All Pass**: "Validation successful! Ready for compaction?"
   - **Issues Found**: "Issues detected. Options:"
     - Return to implementation phase
     - Update spec to reflect reality
     - Create follow-up issue

**Approval Gate**: "Validation complete and successful. Ready for compaction and PR creation?"

#### Compact Phase Automation
**Goal**: Prepare clean changeset and extract organizational learning

**Active Orchestrator Actions**:
1. **Start Compaction**:
   ```bash
   ~/.claude/scripts/session-helpers.sh start-phase compact
   ```

2. **Run Compaction Workflow**:
   - "Running compaction workflow..."
   - Execute: `~/.claude/scripts/compact-issue.sh`
   - "Extracted error patterns and archived session"

3. **Documentation Review**:
   - "Checking documentation updates needed..."
   - Review CHANGELOG.md requirements
   - Record any spec divergences found
   - **Update Campaign Status**: If issue is part of an epic, update CLAUDE.md:
     ```bash
     # Check if this is part of an epic (e.g., Phase 3 of Epic #66)
     # Update the relevant phase line in "Current Architecture Status" section
     # Example: Change "🚧 Phase 3: Hook Recovery System (in progress)"
     #          to "✅ Phase 3: Hook Recovery System (complete)"
     ```
   - "Documentation updates complete"

4. **PR Preparation**:
   - "Preparing PR description from spec and changes..."
   - Generate PR title and description
   - Review commit history
   - "PR ready for creation"

**Approval Gate**: "Compaction complete. Ready to create PR?"

#### Complete Phase Automation
**Goal**: Create PR and finalize issue

**Active Orchestrator Actions**:
1. **Validate Organizational Learning Preservation**:
   ```bash
   ~/.claude/hooks/pre-pr-creation.sh
   ```
   - Verify compaction phase completed
   - Confirm .orchestration/ changes committed to branch
   - Block PR creation if organizational learning not preserved

2. **Create PR**: Guide user through gh pr create with generated description
   - Only proceed if pre-PR validation passes
   - Include organizational learning in PR via previous commits

3. **Update Issue**: Link PR to GitHub issue
4. **Cleanup**: Archive worktree after PR merge (with approval gate validation)
5. **Final Status**: "Issue #X workflow complete!"

**Critical Approval Gate**: "Organizational learning preserved and committed. Ready to create PR?"

### Manual Override Commands Available Anytime:
- `/spec` - Create/review specification manually
- `/decompose` - Run task decomposition manually
- `/validate` - Run validation manually
- `/compact-issue` - Run compaction manually

**Claude drives the workflow forward while user maintains control through approval gates and manual overrides.**

## STATE-DRIVEN APPROVAL PROTOCOL

**MANDATORY**: Before any destructive operation or phase transition:

### Approval Gate Requirements

1. **Call State Computation**: `~/.claude/scripts/compute-state.py`
2. **Check Blocking Conditions**: If `blocking_actions` non-empty, MUST complete first
3. **Check Approval Gates**: Verify required gates in `approval_gates` are approved
4. **Validate Cleanup Safety**: Check `can_proceed_to_cleanup` before worktree operations
5. **Validate PR Creation**: Check organizational learning preservation before PR creation

### Critical Operations Requiring Approval

**Phase Transitions**:
- Discussion → Execute: Spec finalized
- Execute → Validate: Implementation complete
- Validate → Compact: Validation successful
- **Compact → PR Creation**: Organizational learning preserved (session orchestration ENDS)

**IMPORTANT**: After compaction, session-log.xml is archived and removed. No further phase transitions are possible or needed. PR creation = completion declaration, PR merge = issue completion.

**Destructive Operations**:
- Worktree cleanup: Must check `can_proceed_to_cleanup`
- File lock operations: Must validate current phase
- Git commits: Must follow phase requirements
- PR creation: Must validate compaction completion

**PR Creation Validation**:
```bash
# MANDATORY before creating any PR
~/.claude/hooks/pre-pr-creation.sh

# Validates:
# - Compaction phase completed
# - .orchestration/ changes committed to branch
# - Organizational learning preserved
# - Session archived properly
```

### Implementation Pattern

```
state = compute_state()
if state.blocking_actions:
    present_checklist(state.blocking_actions)
    return "Cannot proceed until these actions complete"

if not state.can_proceed_to_cleanup:
    show_cleanup_blocked_reasons()
    request_approval_for_prerequisites()

# For PR creation specifically:
if creating_pr:
    validate_organizational_learning_preserved()
    confirm_compaction_committed()

execute_operation()
```

### Enforcement Mechanisms

1. **Behavioral Instructions**: This protocol mandates state checking
2. **Hook Integration**: Pre-operation hooks validate prerequisites
3. **Validation Scripts**: Automated checking of approval gates
4. **Structural Barriers**: Operations blocked until requirements met

**Never improvise state transitions. Always compute from session-log.xml.**

## Critical Reminders

1. **One issue = one orchestrator = one worktree**
2. **All work happens in worktrees** - Never modify main repository directly
3. **Validate working directory** - Always check `working_directory.valid` in state
4. **All state externalized** in .context/ directory
5. **TodoWrite + session-log coordination** provides complete memory
6. **Idempotent behavior** enables parallel operation
7. **Spec-driven approach** maintains implementation alignment
8. **12-factor compliance** ensures production reliability
9. **Organizational learning preservation** prevents data loss

## Working Directory Validation

**Why**: Issue #21 revealed orchestrators can work in the main repository instead of isolated worktrees, risking contamination of the main branch.

**Prevention Mechanisms**:
1. **`compute-state.py` validation**: Includes `working_directory` field in state output
   - `valid`: boolean indicating if in worktree directory
   - `current_directory`: actual pwd location
   - `warning`: clear message if not in worktree

2. **`issue-load.sh` output**: Shows working directory explicitly
   - "📍 Working directory: /path/to/worktree"

3. **Behavioral checks**: Orchestrator must:
   - Check `working_directory.valid` after loading state
   - Display current working directory in status reports
   - Show warning if not in worktree
   - Never proceed with file operations if validation fails

**Shell Limitation**: Bash scripts cannot change the parent shell's working directory. `issue-load.sh` outputs the correct path, but Claude Code's terminal remains in its current location. This is an accepted shell environment constraint.

**Best Practice**: Always verify `pwd` output or `working_directory.current_directory` matches expected worktree path before any file operations.
