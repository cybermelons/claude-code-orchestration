---
title: /issue
description: Show issue orchestration dashboard
author: Claude
version: 2.0
category: dashboard
dependencies: git, gh
---

# Issue Command
Show active issue sessions and open GitHub issues.

Dashboard view only - no orchestration functionality.

## Usage

```bash
/issue
```

## Behavior

Shows dashboard with:
- Active worktree sessions
- Open GitHub issues
- Usage instructions

No priming, no orchestration context loaded.

## Implementation

Simply runs the dashboard script:
```bash
~/.claude/commands/issue.sh
```

## For Issue Orchestration

To initialize or resume issue orchestration, use:
```bash
/issue-load {number}
```

## Examples

```bash
# Show dashboard
/issue

# Initialize orchestration for issue #42
/issue-load 42
```

## See Also

- `/issue-load {number}` - Initialize issue orchestration
- `/spec` - Create/review issue specification
- `/decompose` - Break down specification into tasks
