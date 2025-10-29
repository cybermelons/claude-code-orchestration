---
title: /finish
description: Complete issue end-to-end autonomously
author: Claude
version: 1.0
category: orchestration
dependencies: issue-orchestrator agent, git, gh
context_required: none
---

# /finish - Complete Issue End-to-End

Spawn the issue-orchestrator agent to autonomously work an issue from specification through PR merge and cleanup.

## Usage

```bash
/finish [issue-number]
```

**Examples**:
```bash
# Explicit issue number
/finish 92

# Auto-detect from context (when in worktree or on issue branch)
cd worktrees/issue-92-some-feature
/finish
```

### Auto-Detection

When called without an issue number, `/finish` automatically detects the current issue from:

1. **Directory path**: `worktrees/issue-XXX/...` pattern
2. **Git branch name**: `issue-XXX-*` pattern
3. **Session log**: `.orchestration/session-log.xml` file

**Priority**: Explicit parameter > Directory path > Branch name > Session log

If auto-detection fails, a helpful error message shows the detection context and suggests using an explicit issue number.

## What This Does

The `/finish` command provides a single-command interface to complete an entire issue lifecycle:

1. **Spawns** the issue-orchestrator agent via Task tool
2. **Initializes** worktree and session context (if needed)
3. **Orchestrates** all phases autonomously:
   - **Discussion**: Create/finalize implementation specification
   - **Execute**: Decompose and implement changes
   - **Validate**: Verify implementation against spec
   - **Compact**: Extract organizational learning
   - **Complete**: Create and merge PR
   - **Cleanup**: Remove worktree after completion
4. **Requests approval** only at critical decision points:
   - Before creating PR (review changes)
   - Before merging PR (final verification)
5. **Reports** progress, blockers, and completion status

## Execution Mode

**Fast Mode (Default)**: Autonomous execution through all phases with minimal intervention
- **Auto-transitions**: Discussion → Execute → Validate → Compact → Complete → Cleanup
- **Approval gates**: Only before PR creation and PR merge
- **Use case**: Trusted issues, straightforward implementations
- **Invocation**: `/finish <issue-number>` (default behavior)

## Agent Invocation

When you invoke `/finish [issue-number]`, first detect the issue number:

```bash
# Auto-detect issue number if not provided
if [[ -z "$ISSUE_NUMBER" ]]; then
  ISSUE_NUMBER=$(bash ~/.claude/scripts/detect-current-issue.sh 2>&1)
  if [[ $? -ne 0 ]]; then
    # Detection failed, show error and exit
    echo "$ISSUE_NUMBER"
    exit 1
  fi
  echo "Auto-detected issue #$ISSUE_NUMBER"
fi
```

Then use the Task tool to spawn the orchestrator:

```python
Task(
    subagent_type="issue-orchestrator",
    description="Complete issue #<NUMBER> end-to-end",
    prompt="""You are the issue-orchestrator agent for issue #<NUMBER>.

Your mission: Complete this issue autonomously from specification to merged PR.

Context:
- Issue: #<NUMBER>
- Repository: <REPO_FROM_GH>
- Working directory: /Users/cybermelon/.claude

CRITICAL WORKTREE CREATION RULES:
- ALWAYS use 'git worktree add -b ...' to create issue branches
- NEVER use 'git checkout -b' in the main repository
- Main repository must ALWAYS stay on 'main' branch
- Before creating worktree, verify main repo is on 'main' branch
- If main repo is not on 'main', abort and report error

Workflow:
1. Discussion Phase: Create/finalize specification
   - **FIRST STEP: Verify main repo is on 'main' branch:**
     ```bash
     git -C /Users/cybermelon/.claude branch --show-current
     ```
     Expected output: "main"
     If not "main": ERROR and abort. Instruct user to run: `git checkout main`

   - Check if worktree exists at /Users/cybermelon/.claude/worktrees/issue-<NUMBER>-*
   - If missing: You MUST use git worktree, NOT git checkout. Run this exact command from repo root:
     ```bash
     cd /Users/cybermelon/.claude
     git worktree add -b issue-<NUMBER>-<slug> worktrees/issue-<NUMBER>-<slug> main
     ```
     NEVER use 'git checkout -b' in the main repository. The main repository must ALWAYS stay on the 'main' branch.

   - Initialize session-log.xml at worktrees/issue-<NUMBER>-<slug>/.context/session-log.xml
   - Generate spec from issue details if missing
   - Resolve any DEBATE markers
   - Mark discussion phase complete
   - **Proceed automatically to Execute phase**

2. Execute Phase: Implement changes
   - Work in worktree: /Users/cybermelon/.claude/worktrees/issue-<NUMBER>-<slug>
   - Decompose spec into implementable tasks
   - Create implementation files
   - Track progress via TodoWrite
   - Validate incrementally
   - **Proceed automatically to Validate phase**

3. Validate Phase: Verify correctness
   - Test that implementation meets acceptance criteria
   - Verify all files in correct locations
   - Check that command structure follows established patterns
   - Coordinate fixes if needed
   - **Proceed automatically to Compact phase**

4. Compact Phase: Prepare for PR
   - Extract organizational learning patterns
   - Archive session logs
   - Generate PR description from spec
   - Verify all validation passing
   - **Proceed automatically to Complete phase**

5. Complete Phase: Create and merge PR
   - Commit changes with structured message
   - Push branch to remote
   - **REQUEST APPROVAL**: Present PR description for review
   - Create PR with generated description
   - Link PR to issue
   - **REQUEST APPROVAL**: Confirm before merge
   - Merge PR with --merge --delete-branch
   - **Proceed automatically to Cleanup phase**

6. Cleanup Phase: Finalize
   - Remove worktree via git worktree remove
   - Close issue on GitHub
   - Report completion summary

Guidelines:
- Always use ABSOLUTE paths: /Users/cybermelon/.claude/worktrees/issue-<NUMBER>-<slug>
- Execute autonomously with approval only at critical gates (PR creation, PR merge)
- Stop and report if blocked or errors occur
- Update session-log.xml after each action
- Use TodoWrite to track phase progress
- Handle errors gracefully with recovery suggestions

Success Criteria:
- PR merged successfully
- All validation passing
- Organizational learning preserved
- Worktree cleaned up
- Issue closed

Error Handling:
- If worktree exists: Report path and ask user intent
- If issue not found: Verify issue number with 'gh issue view <NUMBER>'
- If blocked: Report phase, reason, and suggested next steps
"""
)
```

## Prerequisites

**Required**:
- Git repository with worktree support
- GitHub CLI (`gh`) authenticated
- Valid issue number from current repository

**Not Required**:
- Existing worktree (orchestrator creates if needed)
- Prior context initialization (orchestrator handles)
- Manual spec creation (orchestrator generates)

## Success Criteria

The `/finish` command is successful when:
- Issue progresses through all phases autonomously
- User approvals requested at phase transitions
- PR created and merged successfully
- Organizational learning extracted and preserved
- Worktree cleaned up after completion
- Issue closed on GitHub

## Error Scenarios

### Issue Not Found
```
Error: Issue #<NUMBER> not found in repository <REPO>
Verify the issue exists: gh issue view <NUMBER>
```

**Recovery**: Check issue number, verify repository context

### Worktree Already Exists
```
Worktree for issue #<NUMBER> already exists at /Users/cybermelon/.claude/worktrees/issue-<NUMBER>
Current state: <PHASE>

Options:
1. Continue work: cd worktrees/issue-<NUMBER>
2. Remove and restart: /cleanup <NUMBER> && /finish <NUMBER>
```

**Recovery**: User chooses to resume or restart

### Agent Blocked
```
Issue orchestration blocked: <REASON>
Current phase: <PHASE>
Next steps: <SUGGESTIONS>
```

**Recovery**: Follow suggested steps, manual intervention if needed

## Comparison to Other Commands

| Command | Scope | Use Case |
|---------|-------|----------|
| `/finish` | Full lifecycle | "Complete this issue autonomously" |
| `/issue-load` | Context init | "Set up worktree so I can work manually" |
| `/spec` | Discussion phase only | "Just create/review the specification" |
| `/decompose` | Execute phase only | "Break down spec into tasks" |
| `/compact-issue` | Compact phase only | "Prepare PR and extract learning" |

**When to use `/finish`**:
- You have an issue number and want it completed
- You trust autonomous orchestration
- You want to minimize manual intervention

**When NOT to use `/finish`**:
- You want to implement manually with orchestration support (use `/issue-load`)
- You only need a specific phase (use phase-specific commands)
- The issue requires significant human decision-making throughout

## Implementation Notes

### Agent Type
Uses `subagent_type="issue-orchestrator"` which maps to the orchestrator agent definition with full lifecycle capabilities.

### Phase Enforcement
The issue-orchestrator respects phase-agent whitelists:
- Can spawn spec-agent, task-decomposer, implementer, validator, etc.
- Blocked from spawning agents outside approved whitelist
- All spawns logged to `.orchestration/orchestrator-actions.xml`

### Approval Gates

**Fast Mode (Default)**: Minimal interruption for autonomous execution
- Before PR creation (review changes and PR description)
- Before PR merge (final verification before merging)

**Error Handling**: Automatic pause on errors or blocking issues
- If validation fails
- If critical errors occur
- If user intervention required

Users can approve, reject, or provide guidance at each critical gate.

### State Management
Session state tracked in:
- `.orchestration/session-log.xml` - Source of truth
- TodoWrite - UI representation
- `.orchestration/orchestrator-actions.xml` - Action audit log

## Examples

### Basic Usage
```bash
# Explicit issue number
/finish 92

# Auto-detect from worktree directory
cd worktrees/issue-92-some-feature
/finish
# Auto-detected issue #92

# Auto-detect from issue branch
git checkout issue-92-some-feature
/finish
# Auto-detected issue #92
```

### Auto-Detection Failure
```bash
# From main repository root with no context
cd /Users/cybermelon/.claude
/finish
# Output:
# Could not auto-detect issue number from:
#  - Path: /Users/cybermelon/.claude
#  - Branch: main
#  - Session: not found
# Usage: /finish <issue-number>
```

### Explicit Parameter Override
```bash
# Override auto-detection with explicit parameter
cd worktrees/issue-92-some-feature
/finish 93
# Uses #93, not auto-detected #92
```

### Handling Conflicts
```bash
# If worktree exists, decide whether to resume or restart
/finish 92
# Output: Worktree exists at /Users/cybermelon/.claude/worktrees/issue-92
# Option 1: cd worktrees/issue-92  (resume)
# Option 2: /cleanup 92 && /finish 92  (restart)
```

### Monitoring Progress
After invoking `/finish`, the orchestrator will:
1. Report phase transitions as they happen autonomously
2. Update TodoWrite with current phase
3. Request approvals only at critical gates (PR creation, PR merge)
4. Provide status summaries and progress updates

You can monitor via:
- TodoWrite UI (shows current phase)
- Session log: `cat worktrees/issue-92/.orchestration/session-log.xml`
- Dashboard: `/issue` (shows all active sessions)

## See Also

- `/issue` - View issue orchestration dashboard
- `/issue-load {number}` - Initialize worktree for manual work
- `/spec` - Create/review specification only
- `/decompose` - Break down spec into tasks only
- `/compact-issue` - Prepare PR and extract learning only
- `/merge` - Merge PR with pre-merge checks
- `/cleanup` - Remove worktree and close issue

## Future Enhancements

Potential flags for advanced usage:
- `--manual` - Enable approval gates at every phase transition (step-by-step mode)
- `--from-phase=<phase>` - Resume from specific phase
- `--dry-run` - Preview what would happen without execution
- `--parallel` - Work multiple issues concurrently

---

**Version**: 1.2
**Last Updated**: 2025-10-20
**Status**: Ready for use
**Changelog**:
- v1.2 (2025-10-20): Added auto-detection for issue number (Issue #107)
- v1.1 (2025-10-20): Changed to autonomous execution by default (Issue #109)
- v1.0 (2025-10-18): Initial implementation
