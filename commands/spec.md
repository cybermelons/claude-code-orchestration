---
title: /spec
description: Create new or review existing implementation specification
author: Claude
version: 2.0
category: orchestration
dependencies: spec-agent
context_required: worktree
---

# Spec Command

Create or review implementation specification for current issue.

## Usage
```bash
/spec
```

## Prerequisites
Must be run within an issue worktree (initialized by `/issue-load {number}`)

## Implementation

Spawn spec-agent to handle spec operations. The agent executes existing deterministic bash scripts to maintain predictable behavior.

### Pre-validation
Check for worktree context before spawning agent:
- Verify `.context/session-log.xml` exists
- If missing: Error "Not in an issue worktree. Run /issue-load {number} first."

### Agent Execution
Spawn spec-agent via Task tool to execute scripts:

```
Task(
    subagent_type="spec-agent",
    description="Handle spec operations for current issue",
    prompt="You are the spec-agent operating in discussion phase.

Execute the spec workflow scripts:

1. Run: ~/.claude/scripts/spec.sh
   - This creates a new spec OR reviews an existing spec
   - Display all output to the user

2. If user requests finalization after reviewing:
   - Run: ~/.claude/scripts/finalize-spec.sh
   - Display confirmation to user

Use Bash tool to execute these scripts. Do not attempt to replicate
the script logic manually - just execute them and show the output.

The scripts handle all operations:
- Template fetching and substitution (deterministic)
- GitHub issue data integration
- Session-log.xml updates
- DEBATE marker checking
- Status reporting

Your role is confinement and phase enforcement, not reimplementation."
)
```

## Behavior

**If spec missing**: Script creates new spec from template
- Fetches GitHub issue data
- Populates template with issue information
- Extracts acceptance criteria
- Updates session-log.xml
- Sets discussion phase to in_progress

**If spec exists**: Script provides review interface
- Shows current spec content
- Reports spec status
- Counts unresolved DEBATE markers
- Displays available actions
- Guides next steps

**Finalization**: Script updates session state
- Marks spec as finalized
- Updates session-log.xml
- Confirms ready for implementation phase

## Architecture

**Agent wrapper provides**:
- Confinement: Operations restricted to spec-agent
- Phase enforcement: Respects discussion phase whitelist
- Claude Code compatibility: Works with Task tool

**Scripts provide**:
- Determinism: Predictable template substitution
- Reliability: Well-tested bash operations
- Consistency: Same behavior as before

## Files Created

- `docs/specs/issue-{number}-{slug}.spec.md` - Implementation specification (version controlled)

## Spec Location Enforcement

**CRITICAL**: Spec files are ONLY created via `spec.sh` script, never directly by agents.

### Why Script Delegation is Required

1. **Correct Path**: Script ensures spec created at `docs/specs/issue-{N}-{slug}.spec.md`
2. **Version Control**: Specs in `docs/specs/` are tracked and merged with PRs
3. **Validation**: Script runs location validation checks
4. **Session Sync**: Script updates session-log.xml atomically with correct path

### Correct vs Incorrect Patterns

**Correct - Script Delegation**:
```bash
# ✅ CORRECT - Delegate to script
~/.claude/scripts/spec.sh
# Result: Creates docs/specs/issue-{N}-{slug}.spec.md
#         Updates session-log.xml with correct path
#         Runs validation checks
```

**Incorrect - Direct File Creation**:
```python
# ❌ WRONG - Bypasses validation
Write(
    file_path="docs/specs/issue-123-example.spec.md",
    content="..."
)
```

### Validation Enforcement

The `spec.sh` script validates:
- Pre-creation: Checks for spec in wrong location (`.orchestration/`)
- Post-creation: Verifies spec created at expected path
- If violation found: Fails with clear error message

See Issue #111 for enforcement rationale.

## See Also

- `/decompose` - Break down finalized spec into tasks
- `/validate` - Validate implementation against spec
- `/issue` - View issue orchestration dashboard
