# Project Management Layer Architecture

**Created**: 2025-10-02
**Status**: Implemented (Roadmap Management)
**Related Issue**: #46 (phase agent implementation)

## Overview

The **project management layer** provides strategic roadmap management for issue orchestration. It maintains the project roadmap, keeps documentation current, and extracts patterns from organizational learning.

```
┌─────────────────────────────────────────────────────────────┐
│                 PROJECT MANAGEMENT LAYER                     │
│                  (project-orchestrator)                      │
├─────────────────────────────────────────────────────────────┤
│      Roadmap Management  │  Documentation  │  Patterns      │
│                          │  Stewardship    │  Analysis      │
└──────────────────────┬──────────────────────────────────────┘
                       │ Provides strategic direction
                       ▼
┌─────────────────────────────────────────────────────────────┐
│              ISSUE ORCHESTRATION LAYER                       │
│              (per-issue phase agents)                        │
├─────────────────────────────────────────────────────────────┤
│  spec-agent │ implement-agent │ compact-agent │ merge-agent │
│  (Discussion)   (Execute)        (Compact)      (Complete)  │
└─────────────────────────────────────────────────────────────┘
                       │ Executes tactical work
                       ▼
┌─────────────────────────────────────────────────────────────┐
│                   WORKER LAYER                               │
│              (task execution agents)                         │
├─────────────────────────────────────────────────────────────┤
│  implement-agent             │ task-decomposer              │
│  spec-sync-validator         │ document-generator           │
└─────────────────────────────────────────────────────────────┘
```

## Core Principle

**Strategic vs Tactical Separation:**
- **Project-orchestrator**: "What should we build and why?"
- **Issue agents**: "How do we build this specific feature?"
- **Worker agents**: "Execute this specific 3-5 step task"

## Components

### 1. project-orchestrator Agent

**Location**: `~/.claude/agents/project-orchestrator.md`

**Primary Responsibilities:**
- Roadmap management and prioritization
- Documentation stewardship (README, CHANGELOG)
- Cross-issue pattern recognition
- Strategic guidance for new issues

**Key Behaviors:**
- **ALWAYS**: Keep roadmap synced with reality
- **ALWAYS**: Update docs after major changes
- **NEVER**: Implement code (delegates to issue agents)
- **NEVER**: Work within issue worktrees (operates at project root)

**Integration Points:**
- Consumes: `.orchestration/compaction-history.xml`, `error-patterns.xml`, `archived-sessions/`
- Produces: `.orchestration/roadmap.md`
- Updates: `README.md`, `CHANGELOG.md`, architecture docs

### 2. /roadmap Command

**Location**: `~/.claude/commands/roadmap.{md,sh}`

**Purpose**: Interactive roadmap management

**Modes:**
- `view` - Display roadmap with reality check
- `update` - Interactive editing session
- `sync` - Auto-reconcile with current state

**Workflow:**
```bash
$ /roadmap view
# Spawns project-orchestrator to:
# 1. Load roadmap.md
# 2. Scan worktrees/ for active issues
# 3. Check compaction-history for completions
# 4. Display status with drift detection
```

**Triggers:**
- User invocation (manual)
- Post-compaction (automated update via hook)

### 3. Post-Compaction Hook

**Location**: `~/.claude/hooks/post-compaction.sh`

**Purpose**: Strategic review after issue completion

**Triggered by**: `~/.claude/scripts/compact-issue.sh` (line 447-450)

**Actions:**
1. Update roadmap with completion
2. Check documentation drift
3. Extract cross-issue patterns from archived session
4. Recommend next high-priority issue

**Integration:**
```bash
# In compact-issue.sh after organizational learning commit:
if [ -x ~/.claude/hooks/post-compaction.sh ]; then
    echo "🔍 Triggering strategic review..."
    ~/.claude/hooks/post-compaction.sh
fi
```

## Data Flow

### Organizational Learning Flow

```
Issue Work → Compaction → Strategic Review → Project Knowledge
    ↓            ↓              ↓                  ↓
.context/    .orchestration/   Post-hook      Roadmap Update
session-log  error-patterns    Analysis       Health Metrics
             compaction-hist                  Doc Updates
             archived-sessions
```

### Strategic Guidance Flow

```
User: "I want to create issue for X"
    ↓
project-orchestrator:
    ↓
1. Check roadmap alignment
2. Search error-patterns.xml for related failures
3. Review archived-sessions for similar work
4. Provide strategic recommendations:
   - Priority assessment
   - Architecture guidance
   - Testing strategy
   - Success criteria suggestions
```

## Persistent Artifacts

### .orchestration/ Structure

```
.orchestration/
├── roadmap.md                 # Strategic project roadmap (NEW)
├── compaction-history.xml     # Issue completion timeline (existing)
├── error-patterns.xml         # Technical pattern library (existing)
└── archived-sessions/         # Post-mortem references (existing)
    ├── issue-42-session.xml
    └── issue-45-session.xml
```

### roadmap.md Format

```markdown
# Project Roadmap

## Current Focus
**Phase**: Development
**Milestone**: Beta release
**Target Date**: 2025-10-31

## Active Work
- Issue #42: Authentication system - Implementation phase
- Issue #45: Dashboard UI - Spec finalized

## Queued (Priority Order)
1. User preferences system (High value)
2. Search functionality (Medium value)

## Completed This Quarter
- ✅ Issue #41: Database schema - Oct 1
- ✅ Issue #40: API endpoints - Sep 28

## Strategic Objectives
**Q4 2025**: Core feature completeness
**2026**: Beta launch
```

## Integration with Issue Orchestration

### Issue Lifecycle Touchpoints

```
┌─────────────────────────────────────────────────────────────┐
│                    ISSUE LIFECYCLE                           │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  PRE-ISSUE                                                   │
│  └─> project-orchestrator provides strategic guidance       │
│      - Roadmap alignment check                               │
│      - Similar work reference                                │
│      - Pattern warnings                                      │
│                                                              │
│  DISCUSSION → EXECUTE → VALIDATE                             │
│  (issue agents operate autonomously)                         │
│                                                              │
│  POST-COMPACTION                                             │
│  └─> project-orchestrator extracts learning                 │
│      - Update roadmap (move to completed)                    │
│      - Check documentation drift                             │
│      - Extract patterns                                      │
│      - Recommend next issue                                  │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### Spawn Patterns

**From User:**
```bash
# Manual roadmap management
/roadmap view
/roadmap update
/roadmap sync

# Triggers Task tool spawn:
Task(
    subagent_type="project-orchestrator",
    description="Roadmap review and update",
    prompt="Load roadmap, check reality, update if needed..."
)
```

**From Hooks:**
```bash
# Automated post-compaction review
# hooks/post-compaction.sh signals spawn need
# Claude Code spawns project-orchestrator automatically
```

## Success Metrics

- ✅ Roadmap reflects reality within 2 days
- ✅ Documentation drift < 1 week
- ✅ Issues aligned with roadmap >80%
- ✅ Pattern library prevents errors
- ✅ Documentation current for new users
- ✅ Patterns extracted from every compaction
- ✅ Knowledge accessible to contributors

## Anti-Patterns

**Strategic Layer Violations:**
- ❌ project-orchestrator implementing code
- ❌ project-orchestrator working in issue worktrees
- ❌ Issue agents making strategic roadmap decisions
- ❌ Worker agents touching .orchestration artifacts

**Process Violations:**
- ❌ Roadmap disconnected from reality
- ❌ Documentation updated only when asked
- ❌ Patterns extracted but never applied

## Future Enhancements

**Planned Features:**
- Pre-issue creation hook for strategic alignment
- Automated documentation generation from roadmap
- Cross-project portfolio management (multi-repo)

**Integration Opportunities:**
- GitHub Projects API for roadmap sync
- Slack/Discord notifications for completions

## Related Documentation

- **Agent Spec**: `agents/project-orchestrator.md`
- **Command**: `commands/roadmap.md`
- **Hook**: `hooks/post-compaction.sh`
- **Issue Orchestration**: `docs/architecture/issue-orchestration.md`
- **Compaction System**: `docs/orchestration/compaction-system.md`
- **12-Factor Agents**: `docs/twelve-factor-agents/README.md`

## Implementation Status

| Component | Status | Location |
|-----------|--------|----------|
| project-orchestrator agent | ✅ Complete | `agents/project-orchestrator.md` |
| /roadmap command | ✅ Complete | `commands/roadmap.{md,sh}` |
| post-compaction hook | ✅ Complete | `hooks/post-compaction.sh` |
| roadmap.md template | ✅ Auto-created | `.orchestration/roadmap.md` |
| Integration with compact-issue.sh | ✅ Complete | Line 447-450 |
| Phase agents (spec, implement, etc) | ⏳ Pending | Issue #46 |

**Last Updated**: 2025-10-02
**Version**: 1.0
**Maintainer**: Claude Code Issue Orchestration System
