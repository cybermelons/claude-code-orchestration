# Implementation Specification: Strategic Roadmap Management Layer

**Issue**: #47
**Created**: 2025-10-02
**Status**: Ready for Review
**Last Sync**: 2025-10-02T22:51:39Z

## Overview

Implement a strategic management layer above issue orchestration to maintain project roadmap, keep documentation synchronized, and extract cross-issue patterns.

## Problem

Issue orchestration operates tactically (per-issue execution) without strategic oversight. No system exists to:
- Maintain project roadmap aligned with active/completed issues
- Keep documentation (README, CHANGELOG) synchronized with completions
- Extract cross-issue patterns from organizational learning
- Provide strategic guidance for issue prioritization

This creates:
- **Roadmap drift**: Active issues not documented in strategic plan
- **Documentation lag**: README/CHANGELOG out of sync with features
- **Pattern blindness**: Repeated errors across issues not captured
- **Priority confusion**: No clear strategic direction for next work

## Solution

Create `project-orchestrator` agent with `/roadmap` command and post-compaction integration.

### Components

1. **project-orchestrator Agent** (`agents/project-orchestrator.md`)
   - Manages `.orchestration/roadmap.md`
   - Updates README/CHANGELOG after completions
   - Extracts patterns from archived sessions
   - Provides strategic guidance

2. **/roadmap Command** (`commands/roadmap.{md,sh}`)
   - `view` - Display roadmap with reality check
   - `update` - Interactive editing
   - `sync` - Auto-reconcile with active/completed issues

3. **post-compaction Hook** (`hooks/post-compaction.sh`)
   - Triggers after issue completion
   - Updates roadmap
   - Checks doc drift
   - Recommends next issue

4. **Architecture Documentation** (`docs/architecture/project-management-layer.md`)
   - Complete integration guide
   - Data flow diagrams
   - Success metrics

## Acceptance Criteria

### AC1: project-orchestrator Agent
- [ ] Agent markdown file with proper frontmatter
- [ ] Core Identity & Behavioral Anchors section
- [ ] Three-Layer Memory System defined
- [ ] Conversation State Machine (5 states)
- [ ] Tool Orchestration Patterns
- [ ] Success Metrics and Anti-Patterns

**Verification**: Can spawn via `Task(subagent_type="project-orchestrator", ...)`

### AC2: /roadmap Command
- [ ] `roadmap.md` - Command documentation
- [ ] `roadmap.sh` - Executable script with 3 modes:
  - `view` - Display with reality check
  - `update` - Interactive editing
  - `sync` - Auto-reconcile
- [ ] Validates run from project root (not worktree)
- [ ] Auto-creates `.orchestration/roadmap.md` if missing

**Verification**: `chmod +x commands/roadmap.sh && ./commands/roadmap.sh view`

### AC3: post-compaction Hook
- [ ] `hooks/post-compaction.sh` executable
- [ ] Extracts issue number from worktree path
- [ ] Checks for project-orchestrator agent
- [ ] Signals strategic review tasks:
  1. Update roadmap with completion
  2. Check documentation drift
  3. Extract cross-issue patterns
  4. Recommend next action
- [ ] Integrated into `compact-issue.sh` (line 447-450)

**Verification**: Hook runs after `/compact-issue` completion

### AC4: Roadmap Template
- [ ] Auto-creates `.orchestration/roadmap.md` on first `/roadmap` invocation
- [ ] Template structure:
  - Current Focus (Phase, Milestone, Target Date)
  - Active Work
  - Queued (Priority Order)
  - Completed This Quarter
  - Strategic Objectives
- [ ] Git-committed as documentation

**Verification**: `/roadmap view` creates template if missing

### AC5: Architecture Documentation
- [ ] `docs/architecture/project-management-layer.md` exists
- [ ] Documents:
  - Overview with layer diagram
  - Component descriptions
  - Data flow (organizational learning)
  - Integration points
  - Success metrics
  - Implementation status table

**Verification**: Documentation describes actual implementation

## Implementation Scope

### In Scope
- ✅ Roadmap management only (no health/metrics complexity)
- ✅ Documentation stewardship (README, CHANGELOG)
- ✅ Pattern extraction from organizational learning
- ✅ Strategic guidance integration points
- ✅ Post-compaction automation via hooks

### Out of Scope
- ❌ Portfolio health metrics/dashboards (too complex)
- ❌ Velocity/cycle time calculations
- ❌ Automated issue creation
- ❌ Pre-issue strategic hooks (future enhancement)
- ❌ Weekly automated reviews (future enhancement)

## Technical Architecture

### Data Flow

```
Issue Completion
    ↓
compact-issue.sh
    ↓ (line 447-450)
post-compaction.sh Hook
    ↓
project-orchestrator Spawned
    ↓
1. Update .orchestration/roadmap.md
2. Check README/CHANGELOG drift
3. Extract patterns from archived-sessions/
4. Recommend next issue
```

### File Structure

```
.orchestration/
├── roadmap.md                    # Strategic plan (NEW)
├── compaction-history.xml        # Issue timeline (existing)
├── error-patterns.xml            # Pattern library (existing)
└── archived-sessions/            # Post-mortems (existing)

agents/
└── project-orchestrator.md       # Strategic agent (NEW)

commands/
├── roadmap.md                    # Command docs (NEW)
└── roadmap.sh                    # Command script (NEW)

hooks/
└── post-compaction.sh            # Strategic review hook (NEW)

docs/architecture/
└── project-management-layer.md   # Architecture docs (NEW)
```

### Integration Points

**Consumes**:
- `.orchestration/compaction-history.xml` - Completions
- `.orchestration/error-patterns.xml` - Patterns
- `.orchestration/archived-sessions/` - Details
- `worktrees/issue-*/` - Active status

**Produces**:
- `.orchestration/roadmap.md` - Strategic plan
- Updated README.md, CHANGELOG.md

**Triggers**:
- Manual: `/roadmap` command
- Automated: post-compaction.sh hook

## Dependencies

### Internal Dependencies
- [x] `.orchestration/` directory structure (existing)
- [x] `compaction-history.xml` format (existing)
- [x] `compact-issue.sh` script (existing)
- [x] `error-patterns.xml` format (existing)

### External Dependencies
None - pure bash/Python/markdown implementation

## Testing Strategy

### Manual Testing
1. `/roadmap view` - Verify displays current state
2. `/roadmap sync` - Verify reconciles active/completed issues
3. `/roadmap update` - Verify interactive editing works
4. Complete an issue - Verify post-compaction hook triggers
5. Check `.orchestration/roadmap.md` - Verify updated correctly

### Integration Testing
1. Create test issue worktree
2. Complete full workflow (spec → implement → compact)
3. Verify post-compaction hook runs
4. Verify roadmap updated with completion
5. Verify no errors in hook execution

### Validation Criteria
- [ ] `/roadmap view` runs without errors
- [ ] Roadmap reflects active worktrees
- [ ] Roadmap shows recent completions
- [ ] post-compaction hook executable and integrated
- [ ] project-orchestrator agent spawnable

## Security Considerations

- Commands validate run from project root (prevent worktree corruption)
- Scripts check file existence before modification
- Git commits require valid user config
- No external API calls or network access

## Performance Considerations

- Roadmap sync: O(n) where n = active worktrees (<10 typically)
- Pattern extraction: O(m) where m = errors in session (<50 typically)
- Hook execution: <2 seconds typical case
- No performance impact on issue orchestration

## Rollback Plan

If implementation causes issues:
1. Remove `/roadmap` from available commands
2. Comment out post-compaction hook call in compact-issue.sh
3. project-orchestrator agent remains dormant (no harm)
4. `.orchestration/roadmap.md` can be manually maintained or deleted

## Success Metrics

After deployment:
- ✅ Roadmap reflects reality within 2 days of changes
- ✅ Documentation drift < 1 week
- ✅ Post-compaction hook runs successfully 100% of time
- ✅ `/roadmap` command used at least weekly
- ✅ Strategic guidance improves issue prioritization

## Related Documentation

- [Issue Orchestration Architecture](../architecture/issue-orchestration.md)
- [Compaction System](../orchestration/compaction-system.md)
- [12-Factor Agents](../twelve-factor-agents/README.md)

## Implementation Notes

**Simplified from original plan**:
- Removed `/health` command (too complex)
- Removed metrics calculation (not needed)
- Removed portfolio analytics (future enhancement)
- Focus: Roadmap management only

**Design Decisions**:
- XML for roadmap? No - Markdown more human-friendly
- Automated weekly reviews? No - Manual `/roadmap` on-demand
- Pre-issue hooks? No - Post-compaction only for now

**Trade-offs Accepted**:
- Manual roadmap review vs automated - chose manual for simplicity
- Rich metrics vs simple roadmap - chose simple for maintainability
- Complex workflows vs single command - chose simple for adoption
