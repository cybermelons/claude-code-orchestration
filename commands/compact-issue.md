---
title: /compact-issue
description: Prepare changeset for PR and extract organizational learning
author: Claude
version: 1.0
category: orchestration
dependencies: compact-issue script
context_required: worktree
---

# Compact Issue Command

Prepare clean changeset for PR creation and extract organizational learning patterns.

## Usage
```bash
/compact-issue
```

**Prerequisites**: Must be run within an issue worktree after implementation completion

## Implementation
Runs the compaction workflow:
```bash
~/.claude/scripts/compact-issue.sh
```

This handles:
- Error pattern extraction to .orchestration/error-patterns.xml
- Session archival to .orchestration/archived-sessions/
- PR summary generation
- CHANGELOG.md update with issue details (auto-categorized by labels)
- Documentation updates
- Commit history preparation