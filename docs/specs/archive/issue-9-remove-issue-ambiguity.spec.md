# Issue #9: Remove ambiguity from /issue command: no args = no priming

## Problem Statement

The `/issue` command has ambiguous behavior that causes confusion:
- `/issue` (no args) loads orchestration context but should only show dashboard
- `/issue {number}` loads orchestration context appropriately
- Claude gets confused about when to act as orchestrator vs when to show dashboard

## Root Cause

Claude Code always loads the full command documentation when executing `/issue`, regardless of arguments. The documentation contains orchestration instructions that Claude interprets even in dashboard mode.

## Solution: Split into Two Commands

Create two distinct, single-purpose commands:

### `/issue` - Dashboard Only
- **Purpose**: Show active sessions and open GitHub issues
- **Behavior**: No priming, no orchestration context
- **Implementation**: Just runs `~/.claude/commands/issue.sh` (dashboard logic only)

### `/issue-load {number}` - Full Orchestration
- **Purpose**: Initialize or resume issue orchestration
- **Behavior**: Primes orchestration context, then initializes worktree
- **Implementation**:
  1. `/prime_issue_orchestration`
  2. `~/.claude/commands/issue-load.sh {number}`

## Implementation Plan

### 1. Create /issue-load Command
- Copy current orchestration behavior from `/issue`
- Always requires issue number parameter
- Always primes orchestration context first

### 2. Simplify /issue Command
- Remove orchestration logic
- Keep only dashboard functionality
- No priming, no activation messages

### 3. Update Scripts
- `commands/issue.sh` - simplified for dashboard only
- `commands/issue-load.sh` - new script for orchestration
- Update permissions in settings.local.json

### 4. Update Documentation
- `commands/issue.md` - simplified for dashboard
- `commands/issue-load.md` - new file for orchestration
- Update CLAUDE.md command references

## Acceptance Criteria

- [ ] `/issue` shows only dashboard, no orchestration behavior
- [ ] `/issue-load {number}` properly initializes orchestration
- [ ] No ambiguity about when Claude should act as orchestrator
- [ ] All existing orchestration functionality preserved in `/issue-load`
- [ ] Documentation clearly separates the two commands
- [ ] Migration path documented for existing users

## Migration Path

Existing usage patterns:
- `/issue` → no change (dashboard only)
- `/issue 42` → change to `/issue-load 42`

## Benefits

1. **Clear separation of concerns**: Dashboard vs orchestration
2. **No ambiguity**: Commands have single, obvious purposes
3. **Backward compatibility**: `/issue` still works for dashboard
4. **Predictable behavior**: Claude knows exactly what to do based on command