# /roadmap - Interactive Roadmap Management

Strategic project roadmap management via the project-orchestrator agent.

## Purpose

Maintain alignment between project strategy and active development work through interactive roadmap review and updates.

## Usage

```bash
/roadmap [view|update|sync]
```

**Modes**:
- `view` (default) - Display current roadmap with reality check
- `update` - Interactive roadmap editing session
- `sync` - Reconcile roadmap with current state

## What It Does

### View Mode
1. Load `.orchestration/roadmap.md`
2. Scan `worktrees/` for active issues
3. Check `.orchestration/compaction-history.xml` for recent completions
4. Display roadmap with status indicators
5. Highlight any drift from reality

### Update Mode
1. Show current roadmap
2. Interactive prompts:
   - Add/remove queued items
   - Reprioritize backlog
   - Update strategic objectives
   - Set milestone targets
3. Validate changes against active work
4. Commit updated roadmap

### Sync Mode
1. Auto-detect active issues from `worktrees/`
2. Auto-detect completions from compaction-history
3. Reconcile roadmap.md with reality
4. Commit corrections
5. Display what changed

## Implementation

**Backing Script**: `~/.claude/commands/roadmap.sh`

**Agent**: `project-orchestrator`

**Flow**:
```bash
#!/bin/bash
# ~/.claude/commands/roadmap.sh

MODE="${1:-view}"

case "$MODE" in
  view)
    echo "Loading roadmap and checking reality..."
    # Spawn project-orchestrator agent for roadmap view
    ;;
  update)
    echo "Starting interactive roadmap update..."
    # Spawn project-orchestrator agent for roadmap editing
    ;;
  sync)
    echo "Syncing roadmap with current project state..."
    # Spawn project-orchestrator agent for auto-reconciliation
    ;;
  *)
    echo "Usage: /roadmap [view|update|sync]"
    exit 1
    ;;
esac
```

## Prerequisites

- Must run from project root (not issue worktree)
- `.orchestration/` directory must exist
- Git repository must be initialized

## Output Format

### View Mode
```markdown
# Project Roadmap Status

## 🟢 Active Work (2 issues)
- Issue #42: Authentication system - Implementation phase
- Issue #45: Dashboard UI - Spec finalized

## 📋 Queued (3 items)
1. User preferences system (High value)
2. Search functionality (Medium value)
3. Performance optimization (Low urgency)

## ✅ Completed This Month (3 issues)
- Issue #41: Database schema - Oct 1
- Issue #40: API endpoints - Sep 28
- Issue #39: Initial setup - Sep 25

## 🎯 Strategic Objectives
**Q4 2025**: Core feature completeness
**2026**: Beta launch

## ⚠️  Drift Detected
- Issue #43 active but not on roadmap
- Issue #38 marked queued but completed Sep 20

**Recommendation**: Run `/roadmap sync` to reconcile
```

### Update Mode
Interactive prompts guide user through changes.

### Sync Mode
```markdown
# Roadmap Sync Complete

## Changes Made
- Moved issue #38 to completed (was queued)
- Added issue #43 to active work (was missing)
- Updated completion date for issue #41

## Current Status
✅ Roadmap aligned with reality
✅ 2 active issues
✅ 3 queued items
✅ 3 completions this month

Next action: Continue with current priorities
```

## Integration

**Called by**:
- User directly via `/roadmap` command
- Weekly review hook (auto-sync mode)
- Post-compaction hook (auto-update completions)

**Calls**:
- `project-orchestrator` agent (via Task tool)
- Git for committing roadmap changes
- Python for XML parsing

## Success Criteria

- ✅ Roadmap reflects active work within 2 days
- ✅ Completions auto-updated after compaction
- ✅ Strategic objectives visible and current
- ✅ Drift detected and correctable

## Error Handling

**Not in project root**:
```
Error: /roadmap must run from project root
Current: worktrees/issue-42/
Expected: /path/to/project/
```

**Roadmap missing**:
```
No roadmap found at .orchestration/roadmap.md
Creating initial roadmap from current state...
```

**Git conflicts**:
```
Error: Uncommitted changes in .orchestration/roadmap.md
Please commit or stash changes before syncing
```

## Examples

### Weekly Check
```bash
$ /roadmap view
# Quick visual check of roadmap vs reality
```

### Add New Priority
```bash
$ /roadmap update
> What would you like to do?
  1. Add queued item
  2. Reprioritize backlog
  3. Update objectives
> 1

> Enter issue title or epic name:
Mobile responsive design

> Priority level (high/medium/low):
high

> Business value:
Expands user base to mobile users, 60% of traffic

> Add another item? (y/n)
n

Roadmap updated. Committing changes...
```

### Auto-Reconcile
```bash
$ /roadmap sync
Scanning active issues... found 2
Checking compaction history... 1 new completion
Reconciling roadmap.md...

Changes:
- Added issue #43 to active work
- Moved issue #41 to completed

Roadmap synced successfully.
```

## Related Commands

- `/issue` - Create new issue (checks roadmap alignment)
- `/health` - Portfolio health dashboard (includes roadmap status)
- `/compact-issue` - Triggers roadmap update for completions

## Maintenance

**Roadmap structure** defined in `.orchestration/roadmap.md`

**Update frequency**:
- Active work: Real-time via hooks
- Queued items: On-demand via `/roadmap update`
- Strategic objectives: Quarterly reviews

**Archival**: Roadmap changes committed to git, full history preserved
