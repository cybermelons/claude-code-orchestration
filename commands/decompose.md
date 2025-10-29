---
title: /decompose
description: Break down specification into micro-tasks
author: Claude
version: 1.0
category: orchestration
dependencies: task-decomposer agent
context_required: worktree
---

# Decompose Command

Break down the current specification into atomic, dependency-ordered micro-tasks.

## Usage
```bash
/decompose
```

**Prerequisites**: Must be run within an issue worktree with finalized spec

## Implementation
Spawns the task-decomposer agent to analyze the current spec file and generate structured task breakdown.

**Agent spawning**: Use Task tool with subagent_type: task-decomposer

The agent will:
- Read spec path from session-log.xml (.context/session-log.xml → spec/@path attribute)
- Analyze the spec file at the resolved path for requirements
- Generate 3-10 step atomic tasks
- Output JSON with task dependencies
- Update session log via hooks automatically