# Archived Issue Specifications

This directory contains specifications for **closed issues**. These specs are preserved for historical reference and organizational learning but are no longer actively maintained.

## Quick Index

| Issue # | Title | Lines | Closed Date |
|---------|-------|-------|-------------|
| #3 | Implement enforcement mechanisms to prevent organizational learning loss | 78 | 2025-09-29 |
| #3 | Implement enforcement mechanisms to prevent organizational learning loss | 78 | 2025-09-29 |
| #3 | Implement enforcement mechanisms to prevent organizational learning loss | 164 | 2025-09-29 |
| #4 | Implement Functional Pipeline Architecture for Issue Orchestration | 133 | 2025-09-29 |
| #6 | Issue Orchestration Path Inconsistencies and Session Log Cleanup | 232 | 2025-09-30 |
| #9 | Remove ambiguity from /issue command: no args = no priming | 71 | 2025-09-30 |
| #12 | fix: implement issue state-aware loading for /issue-load command | 238 | 2025-09-30 |
| #14 | fix: capture manual error patterns and spec divergences in organizational learning | 314 | 2025-10-01 |
| #15 | enhance: migrate orchestration to Claude Agent SDK for deterministic behavior | 613 | 2025-10-01 |
| #21 | Orchestrator Confusion: Working in Main Instead of Worktree | 315 | 2025-10-01 |
| #27 | Worktree safety: Deleted issue-77 branch without checking for uncommitted work | 326 | 2025-10-01 |
| #28 | Enhancement: issue-load should explicitly guide manual cd to worktree | 260 | 2025-10-01 |
| #29 | Investigate: Naming discrepancy between worktrees (issue-XX) and specs (iss-XX) | 319 | 2025-10-01 |
| #35 | Audit command documentation for tutorial-style narration patterns | 692 | 2025-10-01 |
| #36 | Enforce strict phase agent control and add orchestrator action visibility | 490 | 2025-10-02 |
| #39 | Issue dashboard not displaying issue numbers for active sessions | 203 | 2025-10-02 |
| #42 | /compact command collision with system default - rename to /compact-issue | 169 | 2025-10-02 |
| #46 | Implement phase orchestration agents via Task tool and agent markdown patterns | 554 | 2025-10-03 |
| #47 | Implement strategic roadmap management layer (project-orchestrator) | 275 | 2025-10-03 |
| #48 | Remove all references to session-log.md | 179 | 2025-10-03 |
| #49 | Deprecate or merge ace_* commands into main workflow | 236 | 2025-10-03 |
| #51 | Issue orchestration: .context directory not cleaned from git before PR merge | 234 | 2025-10-03 |
| #57 | Add task decomposition file output to /decompose command | 301 | 2025-10-03 |
| #58 | /issue-load fails when invoked via SlashCommand - prime_issue_orchestration.md confusion | 220 | 2025-10-03 |
| #61 | Harden project-orchestrator for 12-factor compliance (Phase 2) | 334 | 2025-10-10 |
| #66 | Implement hierarchical orchestration: project-orchestrator spawns issue-orchestrators | 353 | 2025-10-14 |
| #67 | Rewrite /spec command for Claude Code compatibility | 203 | 2025-10-10 |
| #70 | Reduce token usage in /spec command by 60% | 544 | 2025-10-10 |
| #71 | Decompose spec.sh into micro-agents (12-Factor Factor 10) | 463 | 2025-10-14 |
| #72 | Add lazy section loading and structured context for spec command | 414 | 2025-10-18 |
| #76 | Issue orchestrator merge conflicts cause silent PR reversions | 345 | 2025-10-18 |
| #87 | Priority 1: Add event deduplication to prevent session-log bloat | 508 | 2025-10-18 |
| #88 | Priority 2: Strip ANSI codes from hook output in agent mode | 194 | 2025-10-20 |
| #94 | Create ARCHITECTURAL-CHANGELOG.md for agent knowledge transfer | 219 | 2025-10-20 |
| #97 | Fix spec location inconsistency: restore docs/specs/ pattern | 337 | 2025-10-20 |

**Total Archived Specs:** 35
**Total Lines:** 10,518 lines

## Accessing Archived Specs

Use `scripts/spec.sh` to search across both active and archived specs. The script will automatically check the archive if a spec is not found in the active directory.

When reviewing an archived spec, you'll see an `[ARCHIVE]` prefix to indicate the spec is for a closed issue.

Example:
```bash
cd /path/to/worktree
./scripts/spec.sh
```

If the issue is closed, you'll see:
```
[ARCHIVE] This spec is archived (issue is closed)
```

## Archiving Guidelines

Specs should be archived when:
- Issue is closed and merged
- No active references in codebase
- Moved to archive via issue orchestration workflow

Do NOT archive:
- Specs for open issues
- Reference/template documents
- Specs marked as "living documents"

## Manual Archive Access

To directly access an archived spec:
```bash
cat docs/specs/archive/issue-{number}-{slug}.spec.md
```

Or use grep to search across all archived specs:
```bash
grep -r "pattern" docs/specs/archive/
```

## Token Savings

Moving these 35 specs to the archive reduces the token overhead for active spec loading by approximately:
- **Lines reduced:** 10,518 lines (~60% of total spec content)
- **Estimated token savings:** ~9,600 tokens
- **Active specs remaining:** 2 specs (issues #85, #104)

This significantly improves context loading performance and reduces cognitive overhead for agents.
