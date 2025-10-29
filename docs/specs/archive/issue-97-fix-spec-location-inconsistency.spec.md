# Specification: Add /finish Slash Command

**Issue**: #92
**Title**: Add /finish slash command to spawn issue-orchestrator for issue completion
**Repository**: cybermelons/claude-code-repo
**Status**: Draft

---

## Problem Statement

Users need a simple, intuitive way to invoke the issue-orchestrator agent to complete an issue end-to-end autonomously. Currently, the workflow requires:
- Manual agent invocation with complex prompts
- Understanding of the Task tool syntax
- Knowledge of phase transitions and orchestration mechanics

This creates friction for a common use case: "I have an issue number, please finish it."

## Proposed Solution

Create a `/finish` slash command that:
1. Accepts an issue number as parameter
2. Spawns the issue-orchestrator agent via Task tool
3. Passes appropriate context for autonomous completion
4. Returns control when issue completes or blocks

The command will follow the established pattern of other orchestration commands (`/spec`, `/decompose`, `/compact-issue`, etc.) but orchestrate the entire lifecycle rather than a single phase.

## Detailed Design

### Command File Structure

**Location**: `~/.claude/commands/finish.md`

**Format**: Markdown with YAML frontmatter (matching existing command pattern)

**Frontmatter**:
```yaml
---
title: /finish
description: Complete issue end-to-end autonomously
author: Claude
version: 1.0
category: orchestration
dependencies: issue-orchestrator agent, git, gh
context_required: none (command initializes context)
---
```

### Command Behavior

When user invokes `/finish <issue-number>`:

1. **Validation**:
   - Verify issue number provided
   - Check if issue exists on GitHub
   - Check if worktree already exists for this issue

2. **Agent Spawn**:
   - Use Task tool with `subagent_type="issue-orchestrator"`
   - Provide structured prompt for autonomous completion
   - Pass issue number as context

3. **Orchestrator Execution**:
   - Agent creates/loads worktree
   - Progresses through phases:
     - Discussion: Create/finalize spec
     - Execute: Implement changes
     - Validate: Verify against spec
     - Compact: Extract learning
     - Complete: Create/merge PR
     - Cleanup: Remove worktree
   - Respects approval gates
   - Reports blockers

4. **Completion**:
   - Returns control to user when done or blocked
   - Provides status summary
   - Suggests next actions if blocked

### Agent Invocation Pattern

```python
Task(
    subagent_type="issue-orchestrator",
    description="Complete issue #{number} end-to-end",
    prompt="""You are the issue-orchestrator agent for issue #{number}.

Your mission: Complete this issue autonomously from specification to merged PR.

Context:
- Issue: #{number}
- Repository: {repo}
- Current state: {state}

Work Flow:
1. Discussion Phase: Create/finalize specification
   - Load or create worktree
   - Generate spec from issue details
   - Resolve any DEBATE markers
   - Request finalization approval

2. Execute Phase: Implement changes
   - Decompose spec into tasks
   - Coordinate implementation
   - Track progress via TodoWrite
   - Validate incrementally

3. Validate Phase: Verify correctness
   - Run spec-sync validation
   - Test acceptance criteria
   - Coordinate fixes if needed

4. Compact Phase: Prepare for PR
   - Extract organizational learning
   - Archive session logs
   - Generate PR description

5. Complete Phase: Create and merge PR
   - Run pre-PR validation
   - Create PR with generated description
   - Link to issue

6. Cleanup Phase: Finalize
   - Remove worktree after merge
   - Close issue
   - Report completion

Guidelines:
- Request approval at phase transitions
- Stop and report if blocked
- Update session-log.xml continuously
- Use TodoWrite for progress tracking
- Handle errors gracefully

Success Criteria:
- PR merged successfully
- All validation passing
- Organizational learning preserved
- Worktree cleaned up
- Issue closed
"""
)
```

### Error Handling

**Issue not found**:
```
Error: Issue #{number} not found in repository {repo}
Verify the issue exists: gh issue view {number}
```

**Worktree conflict**:
```
Worktree for issue #{number} already exists at {path}
To continue work on this issue:
  cd {path}
To remove and restart:
  /cleanup {number}
  /finish {number}
```

**Agent failure**:
```
Issue orchestration blocked: {reason}
Current phase: {phase}
Next steps: {suggestions}
```

## Implementation Details

### File: ~/.claude/commands/finish.md

The command documentation will instruct Claude to:
1. Parse issue number from user input
2. Validate issue exists via `gh issue view {number}`
3. Check for existing worktree via filesystem
4. Spawn issue-orchestrator agent with structured prompt
5. Monitor agent execution
6. Report results

### Integration Points

**Existing Commands**:
- `/issue` - Status dashboard (no conflict)
- `/issue-load` - Manual worktree initialization (complementary)
- `/spec`, `/decompose`, `/validate`, `/compact-issue` - Phase-specific (orchestrated by /finish)
- `/merge`, `/cleanup` - Cleanup phase (orchestrated by /finish)

**Agent System**:
- Leverages existing issue-orchestrator agent
- Uses Task tool for spawning
- Respects phase-agent whitelists
- Logs to orchestrator-actions.xml

**Workflow Enforcement**:
- Pre-PR creation hooks
- Compaction verification
- Approval gate integration

## Acceptance Criteria

1. **Command Creation**:
   - [ ] File exists at `~/.claude/commands/finish.md`
   - [ ] Frontmatter matches established pattern
   - [ ] Documentation is clear and complete

2. **Functionality**:
   - [ ] Command accepts issue number as parameter
   - [ ] Spawns issue-orchestrator agent via Task tool
   - [ ] Agent receives structured prompt with all context
   - [ ] Agent can work issue to completion autonomously

3. **Error Handling**:
   - [ ] Validates issue exists before spawning
   - [ ] Detects worktree conflicts gracefully
   - [ ] Reports agent failures with context
   - [ ] Suggests recovery actions

4. **Integration**:
   - [ ] Works with existing orchestration infrastructure
   - [ ] Respects phase enforcement
   - [ ] Logs to orchestrator-actions.xml
   - [ ] Compatible with approval gates

5. **User Experience**:
   - [ ] Simple invocation: `/finish 123`
   - [ ] Clear progress reporting
   - [ ] Helpful error messages
   - [ ] Natural completion or blocking behavior

6. **Documentation**:
   - [ ] Command purpose clear
   - [ ] Usage examples provided
   - [ ] Relationship to other commands explained
   - [ ] Error scenarios documented

## Alternative Approaches Considered

**Alternative 1: Make /issue-load do everything**
- Rejected: /issue-load is for context initialization only
- Mixing concerns would violate single-responsibility

**Alternative 2: Name it /complete or /orchestrate**
- /complete: Could be confused with completion phase
- /orchestrate: Too verbose, less natural
- /finish: Clear intent, natural language, concise

**Alternative 3: Require worktree initialization first**
- Rejected: Adds unnecessary friction
- Orchestrator can initialize worktree as first step

## Dependencies

- Existing issue-orchestrator agent
- Task tool for agent spawning
- Git worktree support
- GitHub CLI (gh) for issue operations
- Phase enforcement system
- Approval gate infrastructure

## Risks & Mitigations

**Risk**: Agent gets stuck in infinite loop
**Mitigation**: Retry limits, timeout detection, manual override support

**Risk**: User interrupts mid-phase causing corruption
**Mitigation**: Session-log.xml tracks state, recovery mechanisms exist

**Risk**: Conflicts with manual workflow
**Mitigation**: Clear documentation, worktree conflict detection

## Testing Strategy

### Manual Testing

1. **Happy Path**:
   ```bash
   /finish 92
   # Verify: Spec created, implemented, PR merged, cleanup complete
   ```

2. **Error Cases**:
   ```bash
   /finish 999999  # Non-existent issue
   /finish 92      # Twice (worktree conflict)
   /finish abc     # Invalid parameter
   ```

3. **Approval Gates**:
   - Verify orchestrator pauses at phase transitions
   - Confirm user can approve or reject
   - Test manual overrides work

4. **Integration**:
   - Verify compaction runs before PR
   - Check organizational learning extracted
   - Confirm worktree cleanup after merge

### Validation Checklist

- [ ] Command invokable via `/finish {number}`
- [ ] Issue-orchestrator agent spawns correctly
- [ ] Agent progresses through all phases
- [ ] Session state tracked in session-log.xml
- [ ] Progress visible via TodoWrite
- [ ] Approval gates respected
- [ ] PR created with correct metadata
- [ ] Organizational learning preserved
- [ ] Worktree cleaned up after completion
- [ ] Error messages helpful and actionable

## Success Metrics

- **Adoption**: Users prefer /finish over manual orchestration
- **Completion Rate**: >90% of /finish invocations reach PR stage
- **Error Recovery**: <5% require manual intervention
- **Time Savings**: Average 30+ minutes saved vs manual workflow

## Related Issues

- Issue #36: Phase enforcement system (dependency)
- Issue orchestration infrastructure (prerequisite)
- Slash command system (foundation)

## Future Enhancements

- `/finish --fast` - Skip approval gates for trusted issues
- `/finish --from-phase=execute` - Resume from specific phase
- `/finish --dry-run` - Preview what would happen
- `/finish --parallel` - Work multiple issues concurrently

---

**Spec Status**: Ready for review
**Next Steps**: Review with user, finalize, proceed to implementation
