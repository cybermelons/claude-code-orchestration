---
title: /validate
description: Validate implementation against specification
author: Claude
version: 1.0
category: orchestration
dependencies: spec-sync-validator agent
context_required: worktree
---

# Validate Command

Validate current implementation against the specification to detect discrepancies.

## Usage
```bash
/validate
```

**Prerequisites**: Must be run within an issue worktree with implementation changes

## Implementation
Spawns the spec-sync-validator agent to compare the current spec against actual code changes.

**Agent spawning**: Use Task tool with subagent_type: spec-sync-validator

The agent will:
- Read spec path from session-log.xml (.context/session-log.xml → spec/@path attribute)
- Compare spec requirements at resolved path vs actual implementation
- Generate validation report
- Identify discrepancies and missing features
- Update session log via hooks automatically