# Issue #133: Remove terminal-worker-implementer from Documentation

## Problem Statement

Issue #126 successfully retired the terminal-worker-implementer agent by:
1. Moving the agent file to `archived-agents/terminal-worker-implementer.md`
2. Updating implement-agent to perform file operations directly
3. Removing the permission from `settings.json`
4. Removing from `phase-agents.json` (execute phase)

However, many documentation files still reference terminal-worker-implementer, creating confusion about the current architecture. These stale references need to be cleaned up.

## Scope

### Files That Need Updates (Active Documentation)

1. **Agent Definitions**:
   - `agents/project-orchestrator.md` - Remove from phase agent list

2. **Architecture Documentation**:
   - `docs/architecture/issue-orchestration.md` - Update to reflect implement-agent direct implementation
   - `docs/architecture/project-management-layer.md` - Remove from hierarchy diagram

3. **Orchestration Guides**:
   - `docs/orchestration-enforcement-guide.md` - Remove from all phase examples
   - `docs/orchestration/hierarchical-orchestration.md` - Remove from agent hierarchy
   - `docs/orchestration/roadmap-orchestrate-reference.md` - Update implementation coordination

4. **Reference Documentation**:
   - `docs/claude-code-reference/permissions-reference.md` - Remove permission examples
   - `docs/claude-agent-sdk/orchestration-analysis.md` - Update SDK examples

### Files That Should NOT Be Updated (Historical)

These files are historical artifacts or specs for closed issues and should remain unchanged:

1. **Issue Specs** (Documentation of Past Work):
   - `docs/specs/issue-126-retire-terminal-worker.spec.md` - The spec that retired it
   - `docs/specs/issue-128-session-logging-*.spec.md` - References it as motivation
   - `docs/specs/archive/issue-*.spec.md` - Archived historical specs

2. **Historical Artifacts**:
   - `archived-agents/terminal-worker-implementer.md` - The archived agent itself
   - `session-log.md` - Historical session logs
   - `.orchestration/roadmap.md` - Issue #133 is listed here as planned work
   - `issue-orchestration-audit-report.md` - Audit report that identified the issue
   - `templates/.orchestration/agent-metrics.json` - Template file

3. **Debug/Temporary Files**:
   - `debug/*.txt` - Debug logs
   - `.git/logs/*` - Git history

## Proposed Solution

Update each active documentation file to:
1. Remove terminal-worker-implementer from agent lists
2. Update descriptions to reflect implement-agent's direct implementation model
3. Remove permission examples referencing terminal-worker-implementer
4. Update architecture diagrams to show current state

## Acceptance Criteria

1. **Agent Definitions Updated**
   - `agents/project-orchestrator.md` lists only current phase agents

2. **Architecture Documentation Updated**
   - `docs/architecture/issue-orchestration.md` describes implement-agent direct implementation
   - `docs/architecture/project-management-layer.md` has correct agent hierarchy

3. **Orchestration Guides Updated**
   - `docs/orchestration-enforcement-guide.md` has no terminal-worker references in examples
   - `docs/orchestration/hierarchical-orchestration.md` shows current 3-tier (not 4-tier) hierarchy
   - `docs/orchestration/roadmap-orchestrate-reference.md` describes current coordination

4. **Reference Documentation Updated**
   - `docs/claude-code-reference/permissions-reference.md` has no terminal-worker permission examples
   - `docs/claude-agent-sdk/orchestration-analysis.md` uses current agent examples

5. **Historical Files Preserved**
   - All issue specs remain unchanged
   - Archived agent file remains in archived-agents/
   - Historical logs and audit reports unchanged

6. **Validation**
   - Search for "terminal-worker-implementer" returns only historical/archived files
   - No broken references in active documentation
   - Architecture diagrams match current implementation

## Implementation Plan

### Phase 1: Update Agent Definitions
1. Read `agents/project-orchestrator.md`
2. Remove terminal-worker-implementer from phase agent list
3. Commit: "docs: remove terminal-worker from project-orchestrator"

### Phase 2: Update Architecture Documentation
1. Update `docs/architecture/issue-orchestration.md`
   - Change terminal-worker references to implement-agent direct execution
2. Update `docs/architecture/project-management-layer.md`
   - Remove terminal-worker from hierarchy diagram
3. Commit: "docs: update architecture to reflect implement-agent changes"

### Phase 3: Update Orchestration Guides
1. Update `docs/orchestration-enforcement-guide.md`
   - Remove terminal-worker from execute phase examples
   - Update allowed agent lists
2. Update `docs/orchestration/hierarchical-orchestration.md`
   - Remove Level 3 terminal-worker references
   - Update to 3-tier hierarchy
3. Update `docs/orchestration/roadmap-orchestrate-reference.md`
   - Change coordination examples to direct implementation
4. Commit: "docs: update orchestration guides for current architecture"

### Phase 4: Update Reference Documentation
1. Update `docs/claude-code-reference/permissions-reference.md`
   - Remove Task(terminal-worker-implementer:*) examples
2. Update `docs/claude-agent-sdk/orchestration-analysis.md`
   - Update SDK examples to use current agents
3. Commit: "docs: update reference docs to remove terminal-worker examples"

### Phase 5: Validation
1. Search for "terminal-worker-implementer" across codebase
2. Verify all remaining references are in:
   - Issue specs (issue-126, issue-128, archived specs)
   - Archived agents directory
   - Historical logs (session-log.md, git logs)
   - Audit reports
   - Templates
3. Verify no broken documentation links
4. Document validation results

## Technical Considerations

### Replace With Current Pattern

When updating documentation, replace terminal-worker-implementer references with the current pattern:

**OLD (Deprecated)**:
```
implement-agent spawns terminal-worker-implementer to execute file changes
```

**NEW (Current)**:
```
implement-agent executes file changes directly using Read, Edit, Write tools
```

### Agent Hierarchy Update

**OLD (4-tier)**:
```
Level 0: project-orchestrator
Level 1: issue-orchestrator
Level 2: implement-agent
Level 3: terminal-worker-implementer
```

**NEW (3-tier)**:
```
Level 0: project-orchestrator
Level 1: issue-orchestrator
Level 2: implement-agent (direct execution)
```

## Non-Goals

- Do NOT update issue specs (they document historical decisions)
- Do NOT update archived agent files
- Do NOT update historical logs or audit reports
- Do NOT update template files (they're examples, not active config)
- Do NOT update debug files or git logs

## Risk Assessment

**Low Risk**: This is documentation cleanup only. No code changes, no behavior changes, just removing stale references to a retired agent.

**Impact**: Improved documentation accuracy, reduced confusion for new developers.

## Success Metrics

- Zero active documentation files reference terminal-worker-implementer
- All historical/archived references remain intact
- Documentation accurately reflects current architecture
- No broken links or references

---

**Specification Status**: Finalized
**Created**: 2025-10-23
**Issue**: #133
**Repository**: cybermelons/claude-code-repo
**Related**: Issue #126 (retired the agent), Issue #128 (motivated retirement)
