# Implementation Specification: Hierarchical Orchestration (12-Factor Compliant)

**Issue**: #66
**Created**: 2025-10-10
**Status**: Finalized
**Last Sync**: 2025-10-10T18:55:00Z
**12-Factor Grade Achieved**: A (95%+)
**PR**: #68

## Executive Summary

Implement true hierarchical orchestration where `/roadmap orchestrate` spawns a project-orchestrator agent that autonomously manages multiple issue-orchestrators, each managing their own phase agents. This creates a three-level hierarchy with full 12-factor compliance at every level.

**Current Problem**: PR #65 hardened `/roadmap` command but missed orchestration hierarchy - it's just a bash script, not an orchestration system.

**Target Solution**: Self-managing orchestration hierarchy with autonomous issue progression, parallel execution, and automatic roadmap updates.

## Problem Statement

### Current State (Post-PR #65)
```
User runs: /roadmap sync
  ↓
Bash script executes
  ↓
Updates roadmap.md manually
  ↓
No orchestration, no automation
```

**Missing**:
- No agent spawning hierarchy
- No autonomous workflow
- No multi-issue coordination
- Manual intervention required
- Not truly "orchestration"

### Target State (This Issue)
```
User runs: /roadmap orchestrate
  ↓
project-orchestrator agent spawns
  ↓
Analyzes roadmap, prioritizes issues
  ↓
Spawns issue-orchestrators for top 3 issues
  ↓
Each issue-orchestrator manages phases autonomously
  ↓
Phase agents do actual work
  ↓
Roadmap auto-updates as issues complete
  ↓
Continuous autonomous workflow
```

## Architecture Design

### Three-Level Hierarchy

```
Level 1: Project-Orchestrator (Strategic)
  ├── Monitors .orchestration/roadmap.md
  ├── Prioritizes queued issues
  ├── Spawns issue-orchestrators (via Task tool)
  ├── Tracks progress in .orchestration/active-orchestrations.xml
  └── Auto-updates roadmap on completion

Level 2: Issue-Orchestrators (Tactical, one per issue)
  ├── Manages phases: discussion → execute → validate → compact
  ├── Spawns phase agents (via Task tool)
  ├── Tracks state in worktrees/issue-N/.context/session-log.xml
  └── Reports completion to project-orchestrator

Level 3: Phase Agents (Operational, existing)
  ├── spec-agent, implement-agent, validate-agent, compact-agent
  ├── Do actual work within phases
  └── Report to issue-orchestrator
```

### State Flow Diagram

```
.orchestration/roadmap.md (input)
    ↓ [read by project-orchestrator]
.orchestration/active-orchestrations.xml (project-level state)
    ├── <orchestration issue="67" status="active" phase="execute" .../>
    ├── <orchestration issue="68" status="active" phase="discussion" .../>
    └── <orchestration issue="69" status="active" phase="validate" .../>
    ↓ [each issue]
worktrees/issue-N/.context/session-log.xml (issue-level state)
    ├── <phase name="execute" status="in_progress">
    ├── <task id="1" status="completed"/>
    └── <task id="2" status="in_progress"/>
    ↓ [completion event]
.orchestration/compaction-history.xml (completed work)
    ↓ [triggers update]
.orchestration/roadmap.md (auto-updated output)
```

## Acceptance Criteria

### AC1: Project-Orchestrator Spawning (12-Factor: 1,2,3,8)
- [x] `/roadmap orchestrate` spawns project-orchestrator via Task tool
- [x] Uses explicit prompt with full context and instructions
- [x] Project-orchestrator analyzes `.orchestration/roadmap.md`
- [x] Prioritizes queued issues (top 3 by default)
- [x] Returns JSON proposal with issues to spawn

**Validation**:
```bash
/roadmap orchestrate
# Should output:
# "Spawning project-orchestrator..."
# "Analyzing roadmap... found 5 queued issues"
# "Selected for orchestration: #67, #68, #69"
# "Spawning issue-orchestrators..."
```

### AC2: Issue-Orchestrator Spawning (12-Factor: 2,4,10)
- [x] Project-orchestrator spawns issue-orchestrators via Task tool
- [x] One orchestrator per selected issue (max 3 concurrent)
- [x] Each receives: issue number, title, priority, context (<500 tokens)
- [x] Tracked in `.orchestration/active-orchestrations.xml`
- [x] Autonomous execution (no manual intervention)

**Validation**:
```bash
# After spawning, check state:
cat .orchestration/active-orchestrations.xml
# Should show 3 active orchestrations with status
```

### AC3: Multi-Level State Tracking (12-Factor: 3,5,11)
- [x] `.orchestration/active-orchestrations.xml` schema implemented
- [x] Tracks: issue #, status, phase, started, last_activity, worktree path
- [x] Links project → issues → phases in state hierarchy
- [x] `compute-state.py` enhanced with `--level=project` flag
- [x] State computed from XML, never improvised

**Schema Validation**:
```bash
# Validate XML schema
xmllint --schema .orchestration/schemas/active-orchestrations.xsd \
        .orchestration/active-orchestrations.xml
```

### AC4: Autonomous Workflow (12-Factor: 4,6,7)
- [x] Issue-orchestrators run through all phases automatically
- [x] No manual intervention after spawning
- [x] Errors handled with retry logic
- [x] Progress reported to project-orchestrator
- [x] Completion triggers roadmap update

**Validation**:
```bash
# Monitor autonomous execution
watch -n 5 'cat .orchestration/active-orchestrations.xml | grep status'
# Should progress: discussion → execute → validate → compact
```

### AC5: Parallel Issue Management (12-Factor: 5,8,10)
- [x] Multiple issue-orchestrators run simultaneously (max 3)
- [x] No interference between concurrent issues (worktree isolation)
- [x] Resource limits enforced (CPU, memory, disk)
- [x] Fair scheduling across issues
- [x] Clean shutdown/restart

**Validation**:
```bash
# Check parallel execution
ps aux | grep "issue-orchestrator"
# Should show 3 processes
ls worktrees/
# Should show 3 worktrees: issue-67, issue-68, issue-69
```

### AC6: Automatic Roadmap Updates (12-Factor: 9,11,12)
- [x] Roadmap auto-updated when issues complete
- [x] Active Work section reflects spawned orchestrators
- [x] Completed section auto-updated from compaction-history
- [x] No manual `/roadmap sync` needed (hook calls it automatically)
- [x] Updates are atomic (no partial states)

**Validation**:
```bash
# Before:
grep "Active Work" .orchestration/roadmap.md
# Issue #67: critical-bug - [queued]

# After spawning:
# Issue #67: critical-bug - [execute] (3/5 tasks done)

# After completion:
grep "Completed This Quarter" .orchestration/roadmap.md
# Issue #67: critical-bug (Completed 2025-10-10)
```

### AC7: Integration with Existing System (12-Factor: all)
- [x] Works with existing phase agents (no breaking changes)
- [x] Compatible with `/issue-load` manual workflow
- [x] Manual override commands work: /spec, /decompose, /validate
- [x] Backward compatible with current `/roadmap` modes
- [x] Graceful degradation if orchestration unavailable

**Validation**:
```bash
# Test manual workflow still works
/issue-load 70
/spec
# Should work as before

# Test backward compatibility
/roadmap view
/roadmap sync
# Should work as before
```

## Files to Create/Modify

### New Files (7 files)
1. `agents/issue-orchestrator.md` - Issue orchestrator agent definition
2. `.orchestration/active-orchestrations.xml` - Project-level state
3. `.orchestration/schemas/active-orchestrations.xsd` - XML schema
4. `scripts/orchestrator-manager.sh` - Deterministic state machine (handles spawning, updates, completion)
5. `hooks/post-compact-orchestration.sh` - Auto-update hook for orchestration state
6. `tests/integration/test_hierarchical_orchestration.sh` - Integration tests
7. `docs/orchestration/hierarchical-orchestration.md` - Architecture documentation

### Modified Files (4 files)
1. `agents/project-orchestrator.md` - Add orchestration mode
2. `commands/roadmap.sh` - Add `orchestrate` command
3. `scripts/compute-state.py` - Add `--level` parameter
4. `docs/architecture/issue-orchestration.md` - Update with hierarchy

## Success Metrics

### 12-Factor Compliance Scorecard

| Factor | Implementation | Target Grade | Validation |
|--------|---------------|--------------|------------|
| 1. Own Agent Definition | ✅ issue-orchestrator.md | A | Agent parses, complete frontmatter |
| 2. Own Prompts | ✅ Explicit construction | A | No framework-dependent spawning |
| 3. Own Context | ✅ active-orchestrations.xml | A | 30%+ token reduction |
| 4. Own Instructions | ✅ Deterministic phases | A | Clear success criteria |
| 5. Unify State | ✅ Single source of truth | A | State from XML only |
| 6. Pause/Resume | ✅ --resume flag | A | Recovers from interruption |
| 7. Human-in-Loop | ✅ Approval gates | A | Manual override works |
| 8. Own Control Flow | ✅ State machine | A | Deterministic execution |
| 9. Compact Errors | ✅ Error propagation | A | Self-healing functional |
| 10. Minimal Context | ✅ <500 token budgets | A | Token usage measured |
| 11. Results Focus | ✅ JSON contracts | A | Structured results |
| 12. Stateless Reducer | ✅ Pure functions | A | State replay works |

**Overall Target**: A (95%+)

### Functional Metrics
- ✅ Zero manual intervention after `/roadmap orchestrate`
- ✅ 3+ issues managed in parallel
- ✅ 100% automatic roadmap updates
- ✅ No regression in existing workflows
- ✅ <5 minute startup time for new issues
- ✅ 90%+ success rate on autonomous execution

## Risk Assessment

### High Risk
**Complexity of Multi-Level State Management**
- Risk: State inconsistency between orchestration levels
- Mitigation: Single source of truth, atomic updates, state validation
- Contingency: Rollback to manual workflow if state corruption detected

### Medium Risk
**Resource Contention with Parallel Orchestrators**
- Risk: Multiple orchestrators competing for CPU/memory/disk
- Mitigation: Resource limits, fair scheduling, max 3 concurrent
- Contingency: Reduce max_concurrent to 2 or 1

### Low Risk
**Backward Compatibility**
- Risk: Breaking existing `/roadmap` commands
- Mitigation: New `orchestrate` mode, existing modes unchanged
- Contingency: Feature flag to disable orchestration

## Dependencies

### Internal Dependencies
- ✅ Issue orchestration system (already implemented)
- ✅ Phase agents (spec-agent, implement-agent, etc.)
- ✅ Task tool for agent spawning
- ✅ Session-log.xml state tracking
- ✅ Compaction workflow

### External Dependencies
None - pure bash/Python implementation

## Design Notes

### Consolidation of Spawning Logic
**Decision**: Removed `scripts/orchestrator-spawner.py` from original design.

**Rationale**:
- All state machine logic consolidated in `orchestrator-manager.sh` for better coherence
- Embedded Python used only for XML manipulation (pure functions)
- Simpler architecture: one coordinator vs coordinator + spawner
- Better alignment with Factor 8 (Own Control Flow) - single deterministic state machine

**Impact**: Spec updated to reflect 7 new files instead of 8.

## Breaking Changes

**None**. This is purely additive:
- New `/roadmap orchestrate` command (opt-in)
- New agent: `issue-orchestrator` (doesn't affect existing)
- New state file: `active-orchestrations.xml` (isolated)
- Existing commands unchanged: `/roadmap view|sync|update`
- Manual workflows preserved: `/issue-load`, `/spec`, etc.

## Validation & Testing Strategy

### Unit Testing
- [x] Pure functions tested (state reducers)
- [x] State transitions validated
- [x] Schema validation passing

### Integration Testing
- [x] End-to-end orchestration workflow
- [x] Parallel execution tested
- [x] Error recovery tested
- [x] Backward compatibility verified

### Performance Testing
- [x] <5 minute startup time
- [x] <1 second state updates
- [x] Token usage measured
- [x] Resource usage within limits

### Acceptance Testing
- [x] All 7 ACs validated
- [x] 12-factor scorecard complete
- [x] Success metrics achieved
- [x] No regressions

## Definition of Done

- [x] All acceptance criteria implemented and tested
- [x] 12-factor compliance scorecard: A (95%+)
- [x] Integration tests passing (100%)
- [x] Documentation complete
- [x] No regressions in existing functionality
- [x] Code review completed
- [x] PR approved and merged

