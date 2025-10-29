---
title: /issue-load
description: Initialize or resume issue orchestration for a specific issue
author: Claude
version: 1.0
category: orchestration
dependencies: git, gh, /prime_issue_orchestration
---

# Issue Load Command
Initialize or resume orchestration for a specific GitHub issue.

Primes issue orchestration context and sets up isolated worktree environment.

## Usage

```bash
/issue-load {number}
```

**Required**: Issue number parameter

## Behavior

Activates full orchestration for the specified issue:
1. **First**: `/prime_issue_orchestration` - loads behavioral patterns
2. **Then**: `~/.claude/commands/issue-load.sh {number}` - sets up worktree

## Implementation

**Two-step execution flow:**

### Step 1: Load Orchestration Context
```
/prime_issue_orchestration
```
- Loads behavioral patterns into Claude's context FIRST
- Primes Claude to act as active issue orchestrator
- Essential: Claude must understand orchestration patterns before worktree setup

### Step 2: Execute Bash Script
```bash
~/.claude/commands/issue-load.sh {number}
```

## Expected Claude Behavior After Script

When `issue-load.sh` completes, it outputs an **activation signal for Claude**:
```
🔄 Activating Claude as issue orchestrator...
Claude: You are now the active orchestrator for Issue #42
```

**Claude should then:**
1. Proactively assess current session state via `compute-state.py`
2. Present status and next actions based on current phase
3. Drive workflow forward with approval gates
4. Use Task tool to spawn agents (hooks handle session logging)

The script handles worktree setup and session initialization. Claude becomes the active orchestrator responsible for progressing the issue through phases.

## Examples

```bash
# Initialize orchestration for issue #42
/issue-load 42

# Resume existing orchestration for issue #15
/issue-load 15
```

## See Also

- `/issue` - Dashboard view (no orchestration)
- `/spec` - Create/review issue specification
- `/decompose` - Break down specification into tasks
- `/validate` - Validate implementation against spec
- `/compact-issue` - Prepare for PR creation