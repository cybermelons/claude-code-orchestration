# Issue #128: Enforce Session Logging with Pre/Post-Edit Hooks

**Status**: Draft
**Priority**: High
**Created**: 2025-10-23
**Category**: Orchestration Infrastructure
**Scope**: Minimal - Two hooks only

---

## Problem Statement

Session logging to session-log.xml is currently **instruction-based only** with NO enforcement. Agents are told via ALWAYS behaviors to log progress, but there's no validation that they actually write to session-log.xml.

### Current Trust Boundary

- ✅ **Agent spawning** IS enforced via `phase-agents.json` whitelist
- ❌ **Session logging** is NOT enforced (agents can skip it)
- ❌ **Task status updates** are NOT validated
- ❌ **Error pattern logging** is optional

### Risk

If an agent misbehaves or is poorly prompted:
- Commits can be made without corresponding task completions in XML
- Errors can be encountered without being logged
- Audit trail breaks → organizational learning extraction fails
- Compaction phase has incomplete data

### Example Failure Scenario

```
implement-agent:
  1. Load session-log.xml ✅
  2. Decompose tasks ✅
  3. Start implementing...
     - Edit file 1 (forgot to mark in_progress) ❌
     - Edit file 2 (forgot to log error pattern) ❌
     - Edit file 3
     - Commit
  4. Move to next phase (forgot to mark completed) ❌

Result:
- session-log.xml: "0 tasks in_progress, 0 completed"
- git log: "3 files changed, 150 insertions"
- Audit trail: BROKEN ❌
```

---

## Solution Overview

Implement enforcement hooks at critical boundaries to move from **trust-based** to **mechanism-enforced** logging.

### Architecture

```
┌─────────────────────────────────────────────────────────┐
│           Session Logging Enforcement System            │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  Enforcement Hooks:                                      │
│  ├─ pre-edit.sh (blocks edits without active task)     │
│  ├─ post-commit.sh (prompts for logging)               │
│  └─ phase-transition gate (validates completeness)     │
│                                                          │
│  Validation Tools:                                       │
│  ├─ validate-session-log.sh (audit checker)            │
│  ├─ repair-session-log.sh (recovery tool)              │
│  └─ compliance metrics (dashboard integration)         │
│                                                          │
│  State:                                                  │
│  └─ session-log.xml (enforced single source of truth)  │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

---

## Enforcement Mechanisms

### 1. Pre-Edit Hook (REQUIRED - Hard Block)

**Purpose**: Ensure all file edits happen within logged tasks

**Implementation**: `hooks/pre-edit.sh`

```bash
#!/bin/bash
# Pre-edit enforcement hook
# Blocks edits without active task in session-log.xml

# Check if in issue worktree
if [[ ! "$PWD" =~ worktrees/issue-[0-9]+ ]]; then
  exit 0  # Not in worktree, allow
fi

# Check session-log.xml exists
if [ ! -f .context/session-log.xml ]; then
  echo "❌ ERROR: No session-log.xml found"
  echo "Cannot edit files without active orchestration session"
  exit 1
fi

# Check for active task
IN_PROGRESS=$(python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
root = tree.getroot()
tasks = root.find('tasks')
in_progress = tasks.findall('task[@status=\"in_progress\"]') if tasks else []
print(len(in_progress))
")

if [ "$IN_PROGRESS" -eq 0 ]; then
  echo "❌ ERROR: No task marked 'in_progress' in session-log.xml"
  echo ""
  echo "Before editing files, mark a task as in_progress:"
  echo "  python3 -c \""
  echo "  import xml.etree.ElementTree as ET"
  echo "  tree = ET.parse('.context/session-log.xml')"
  echo "  root = tree.getroot()"
  echo "  tasks = root.find('tasks')"
  echo "  task = tasks.find('task[@id=\"T1\"]')"
  echo "  task.set('status', 'in_progress')"
  echo "  tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')"
  echo "  \""
  exit 1
fi

echo "✅ Active task found (count: $IN_PROGRESS), edit allowed"
exit 0
```

**Trigger**: Before any Edit/Write/MultiEdit tool usage in worktrees/issue-*

**Effect**: BLOCKS edit if no active task

### 2. Post-Commit Hook (ADVISORY - Soft Warning)

**Purpose**: Remind agents to log work after commits

**Implementation**: `hooks/post-commit.sh`

```bash
#!/bin/bash
# Post-commit reminder hook
# Prompts agent to log work to session-log.xml

if [[ ! "$PWD" =~ worktrees/issue-[0-9]+ ]]; then
  exit 0  # Not in worktree, skip
fi

echo ""
echo "⚠️  Commit created in issue worktree"
echo ""
echo "Did you log this work to session-log.xml? Options:"
echo "  1. Log error pattern: session-helpers.sh log-error-pattern ..."
echo "  2. Mark task complete: (update task status in XML)"
echo "  3. Already logged: (continue)"
echo ""
echo "Press Enter to continue..."
read -r

exit 0  # Non-blocking
```

**Trigger**: After any git commit in worktrees/issue-*

**Effect**: Prompts but allows continuation

### 3. Phase Transition Gate (REQUIRED - Validation)

**Purpose**: Validate session completeness before phase transitions

**Implementation**: Update `scripts/session-helpers.sh start-phase`

```bash
# In session-helpers.sh start-phase function, ADD:

# Validate session completeness before transition
COMMITS_COUNT=$(git log --oneline "$(git describe --tags --abbrev=0 2>/dev/null || echo 'HEAD~10')..HEAD" | wc -l)

COMPLETED_TASKS=$(python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
root = tree.getroot()
tasks = root.find('tasks')
completed = tasks.findall('task[@status=\"completed\"]') if tasks else []
print(len(completed))
")

TASKS_RATIO=$(awk "BEGIN {if ($COMPLETED_TASKS > 0) print ($COMMITS_COUNT / $COMPLETED_TASKS); else print 999}")

# Warn if mismatch (allow 0.8-1.5x ratio as normal)
if (( $(echo "$TASKS_RATIO < 0.8 || $TASKS_RATIO > 1.5" | bc -l) )); then
  echo "⚠️  WARNING: Session completeness mismatch"
  echo "  - Commits: $COMMITS_COUNT"
  echo "  - Completed tasks: $COMPLETED_TASKS"
  echo "  - Ratio: $TASKS_RATIO (expected 0.8-1.5)"
  echo ""
  echo "Some work may not be logged in session-log.xml"
  echo "Continue to $PHASE_NAME anyway? (y/n): "
  read -r response

  if [[ "$response" != "y" ]]; then
    echo "❌ Phase transition cancelled"
    exit 1
  fi
fi
```

**Trigger**: Before `session-helpers.sh start-phase <phase>`

**Effect**: Warns and requires confirmation if mismatch

### 4. Audit Validator Tool (Standalone)

**Purpose**: Validate session-log.xml integrity

**Implementation**: `scripts/validate-session-log.sh`

```bash
#!/bin/bash
# Validate session-log.xml integrity

SESSION_LOG="${1:-.context/session-log.xml}"

if [ ! -f "$SESSION_LOG" ]; then
  echo "❌ Session log not found: $SESSION_LOG"
  exit 1
fi

echo "🔍 Validating session log: $SESSION_LOG"
echo ""

# Check 1: XML well-formed
if ! python3 -c "import xml.etree.ElementTree as ET; ET.parse('$SESSION_LOG')" 2>/dev/null; then
  echo "❌ FAIL: XML is not well-formed"
  exit 1
fi

# Check 2: Required sections exist
MISSING=$(python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('$SESSION_LOG')
root = tree.getroot()
required = ['phases', 'spec', 'tasks']
missing = [s for s in required if root.find(s) is None]
print(' '.join(missing))
")

if [ -n "$MISSING" ]; then
  echo "❌ FAIL: Missing required sections: $MISSING"
  exit 1
fi

# Check 3: No orphaned in_progress tasks
IN_PROGRESS=$(python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('$SESSION_LOG')
root = tree.getroot()
tasks = root.find('tasks')
in_progress = tasks.findall('task[@status=\"in_progress\"]') if tasks else []
print(len(in_progress))
")

if [ "$IN_PROGRESS" -gt 1 ]; then
  echo "⚠️  WARN: Multiple tasks in_progress ($IN_PROGRESS) - expected 0 or 1"
fi

# Check 4: Commits vs tasks ratio
# (Similar to phase transition gate logic)

echo "✅ Session log validation passed"
exit 0
```

**Usage**:
- `validate-session-log.sh` - Validate current worktree
- `validate-session-log.sh path/to/archived-session.xml` - Validate archived session

**Effect**: Reports validation errors/warnings

---

## Acceptance Criteria

### Phase 1: Core Enforcement (MVP)

- [ ] **Hook: pre-edit.sh**
  - Created at `hooks/pre-edit.sh`
  - Blocks Edit/Write in worktrees without active task
  - Test: Attempt edit without task → blocked with helpful error
  - Configured in settings.json (if Claude Code supports hooks)

- [ ] **Hook: post-commit.sh**
  - Created at `hooks/post-commit.sh`
  - Prompts for logging after commits in worktrees
  - Test: Commit → prompted to log → can continue
  - Non-blocking behavior confirmed

- [ ] **Gate: Phase Transition Validation**
  - Updated `session-helpers.sh start-phase` function
  - Validates commits vs completed tasks ratio
  - Test: Transition with mismatch → warned → can override
  - Bypass flag `--bypass-checkpoint` still works

- [ ] **Documentation**
  - Updated `docs/orchestration-enforcement-guide.md`
  - Added "Session Logging Enforcement" section
  - Documented hook behavior and bypass mechanisms
  - Added troubleshooting for common validation failures

### Phase 2: Validation Tools

- [ ] **Tool: validate-session-log.sh**
  - Created at `scripts/validate-session-log.sh`
  - Checks: XML well-formed, required sections, orphaned tasks, commit ratio
  - Returns exit code 0 (pass) or 1 (fail)
  - Test on 5+ historical archived sessions

- [ ] **Dashboard Integration**
  - Add validation status to `/issue` dashboard
  - Show: "Session Compliance: ✅ 95%" metric
  - Link to validation report if failures exist

- [ ] **Tool: repair-session-log.sh**
  - Created at `scripts/repair-session-log.sh`
  - Fixes common issues: missing sections, orphaned tasks, duplicate IDs
  - Test on intentionally broken session logs

- [ ] **Helper: session-helpers.sh validate**
  - Add `session-helpers.sh validate` command
  - Wrapper around validate-session-log.sh
  - Outputs human-readable validation report

### Phase 3: Enhanced Enforcement

- [ ] **Commit Message Parser**
  - Parse commit messages for task IDs (e.g., "[T1]")
  - Auto-infer task completion from commit presence
  - Reduce manual XML updates

- [ ] **Schema Validator**
  - Create `session-log.xsd` XML schema
  - Validate session-log.xml against schema
  - Catch structural issues early

- [ ] **Automatic Task Inference**
  - Analyze commits → suggest task status updates
  - "Found commit for T1, mark as completed? (y/n)"

- [ ] **Pre-Compact Gate**
  - Add validation requirement before compaction
  - `compact-agent` must run validation first
  - Blocks compaction if validation fails

- [ ] **Per-Agent Metrics**
  - Track logging compliance % per agent
  - Report: "implement-agent: 98%, spec-agent: 100%"
  - Identify which agents need improvement

---

## Design Decisions

### DEBATE 1: Hook Enforcement Level

**Question**: Should hooks hard-block or soft-warn?

**Options**:
- A) **Hard Block**: Pre-edit hook blocks ALL edits without active task
- B) **Soft Warning**: Pre-edit hook warns but allows continuation
- C) **Agent-Specific**: Different rules for implement-agent vs others

**Decision**: **A (Hard Block)** for implement-agent in execute phase, **B (Soft Warning)** for other agents

**Rationale**:
- implement-agent is THE agent that must log (whole point of retiring terminal-worker)
- Hard block ensures audit trail completeness during execution
- Other agents (spec-agent, compact-agent) have different logging patterns
- Can add agent detection: `if agent == "implement-agent" then block else warn`

### DEBATE 2: Checkpoint Strictness

**Question**: Can phase transition checkpoints be bypassed?

**Options**:
- A) **Mandatory**: Cannot skip, must confirm validation results
- B) **Advisory**: Can skip with `--bypass-checkpoint` flag
- C) **Progressive**: Start advisory, make mandatory after stabilization

**Decision**: **B (Advisory with flag)**

**Rationale**:
- Existing checkpoints are already interactive (session-helpers.sh:36-148)
- Mandatory checkpoints could block legitimate urgent transitions
- `--bypass-checkpoint` flag already exists, provides escape hatch
- Automated workflows (tests, CI) need bypass capability
- User can make informed decision with validation data

### DEBATE 3: Validation Granularity

**Question**: How strict should commit-to-task mapping be?

**Options**:
- A) **1:1 Mapping**: Every commit must have exactly one completed task
- B) **Heuristic**: commits_count ≈ completed_tasks (within tolerance)
- C) **Phase-Based**: Only validate at phase boundaries, not per-commit

**Decision**: **B (Heuristic) + C (Phase-Based)**

**Rationale**:
- 1:1 mapping too strict (typo commits, multi-task commits)
- Heuristic with tolerance (0.8-1.5x) catches major gaps without friction
- Phase boundary validation ensures overall completeness
- Per-commit validation would create excessive checkpoints
- Ratio allows flexibility while detecting audit trail breaks

---

## Implementation Plan

### Week 1: Core Enforcement

**Day 1-2**: Pre-Edit Hook
- Create `hooks/pre-edit.sh` script
- Test blocking behavior: edit without task → error
- Add to settings.json (or document manual setup)
- Update orchestration-enforcement-guide.md

**Day 3-4**: Post-Commit Hook
- Create `hooks/post-commit.sh` script
- Test prompting behavior: commit → reminded → continue
- Ensure non-blocking (exit 0)
- Document in guide

**Day 5**: Phase Transition Gate
- Update `session-helpers.sh start-phase` function
- Add commits vs tasks validation logic
- Test: transition with mismatch → warned → can override
- Ensure `--bypass-checkpoint` still works

### Week 2: Validation Tools

**Day 1-2**: Validate Script
- Create `scripts/validate-session-log.sh`
- Implement checks: XML, sections, tasks, ratio
- Test on 5+ archived sessions
- Add to `/issue` dashboard

**Day 3**: Repair Script
- Create `scripts/repair-session-log.sh`
- Implement fixes: missing sections, orphaned tasks
- Test on intentionally broken logs

**Day 4-5**: Dashboard Integration
- Add validation status to `/issue` command
- Show compliance percentage
- Link to validation report

### Week 3: Testing & Documentation

**Day 1-2**: Comprehensive Testing
- Test pre-edit hook with all edit scenarios
- Test post-commit hook with various commit patterns
- Test phase transitions with complete/incomplete sessions
- Test validation on historical data

**Day 3-4**: Documentation
- Update orchestration-enforcement-guide.md
- Add troubleshooting section
- Document hook bypass mechanisms
- Create examples of common validation failures

**Day 5**: Integration Testing
- Run full issue lifecycle with enforcement enabled
- Verify no false positives
- Verify catches intentional violations
- Performance impact assessment

---

## Files to Create/Update

### New Files

- `hooks/pre-edit.sh` - Pre-edit enforcement hook
- `hooks/post-commit.sh` - Post-commit reminder hook
- `scripts/validate-session-log.sh` - Audit validation tool
- `scripts/repair-session-log.sh` - Session repair tool
- `tests/test-session-log-enforcement.sh` - Test suite
- `session-log.xsd` - XML schema (Phase 3)

### Updated Files

- `scripts/session-helpers.sh` - Add validation to start-phase
- `settings.json` - Hook configuration (if supported)
- `docs/orchestration-enforcement-guide.md` - Document enforcement
- `commands/issue.sh` - Add compliance metrics to dashboard
- `agents/implement-agent.md` - Update to mention enforcement
- `agents/spec-agent.md` - Update to mention enforcement
- `agents/compact-agent.md` - Add pre-compact validation requirement

---

## Benefits

### Immediate

✅ **Guaranteed Audit Trail**: Cannot skip logging, enforced at tool boundaries
✅ **Early Error Detection**: Pre-edit hook catches missing tasks immediately
✅ **Recovery Guidance**: Validation tools show exactly what's broken

### Medium-Term

✅ **Complete Organizational Learning**: Compaction always has full data
✅ **Debugging Capability**: Validation reports help troubleshoot issues
✅ **Compliance Visibility**: Dashboard shows which agents log properly

### Long-Term

✅ **Trust → Verify**: Move from instruction-based to mechanism-enforced
✅ **Autonomous Correction**: Repair tools fix common issues automatically
✅ **Metrics-Driven Improvement**: Track compliance trends over time

---

## Testing Strategy

### Unit Tests

- Pre-edit hook: Edit without task → blocked
- Pre-edit hook: Edit with task → allowed
- Post-commit hook: Commit → prompted → continued
- Phase gate: Mismatch → warned → can override
- Validation: Well-formed XML → pass
- Validation: Malformed XML → fail

### Integration Tests

- Full issue lifecycle with enforcement enabled
- Intentional violation attempts → blocked/warned
- Bypass mechanisms → work correctly
- Historical sessions → validation results

### Performance Tests

- Hook overhead: < 100ms per tool call
- Validation overhead: < 1s per check
- No impact on non-worktree operations

---

## Risks & Mitigations

### Risk 1: Hook Performance

**Risk**: Hooks slow down every edit/commit
**Mitigation**:
- Optimize Python scripts (cache parsed XML)
- Only run in worktrees (fast path for non-worktree)
- Target: < 100ms overhead

### Risk 2: False Positives

**Risk**: Valid workflows blocked by overly strict rules
**Mitigation**:
- Heuristic validation (not 1:1 mapping)
- Bypass flags (`--bypass-checkpoint`)
- Advisory post-commit (not blocking)

### Risk 3: Hook Configuration Complexity

**Risk**: Users don't know how to set up hooks
**Mitigation**:
- Provide setup script: `scripts/setup-hooks.sh`
- Check if Claude Code supports hooks natively
- Document manual setup clearly

### Risk 4: Breaking Existing Workflows

**Risk**: Enforcement breaks current issue orchestration
**Mitigation**:
- Gradual rollout: test on new issues first
- Extensive testing on historical sessions
- Easy disable: remove hook files

---

## Success Metrics

### Phase 1 (Week 1)

- [ ] 0 false positives in test scenarios
- [ ] Pre-edit hook blocks 100% of invalid edits
- [ ] Post-commit hook runs without errors
- [ ] Phase gate validation warns correctly

### Phase 2 (Week 2)

- [ ] Validation tool passes on 100% of known-good sessions
- [ ] Validation tool fails on 100% of known-bad sessions
- [ ] Repair tool fixes 80%+ of common issues automatically

### Phase 3 (Ongoing)

- [ ] 95%+ compliance rate across all issues
- [ ] 0 compaction failures due to incomplete session logs
- [ ] < 100ms average hook overhead
- [ ] 0 user complaints about false positives

---

## References

- **Issue #126**: Retire terminal-worker-implementer (motivation for enforcement)
- **agents/implement-agent.md:18-24**: ALWAYS behaviors (currently not enforced)
- **scripts/session-helpers.sh**: Existing logging infrastructure
- **config/phase-agents.json**: Example of enforcement working (agent spawning)
- **docs/orchestration-enforcement-guide.md**: Enforcement architecture documentation
- **Issue #36**: Enforce strict phase-agent whitelists (established enforcement pattern)
- **Issue #87**: Add event logging for sync operations (related logging enhancement)

---

## Related Issues

- **#36**: Phase-agent whitelist enforcement (established pattern to follow)
- **#126**: Terminal-worker retirement (created the need for enforcement)
- **#87**: Event logging for sync operations (related logging infrastructure)

---

## Future Enhancements

- Automatic task ID inference from commit messages
- Machine learning model to predict missing logs
- Real-time compliance dashboard (live updates)
- Enforcement telemetry (aggregate metrics across all issues)
- Git hooks integration (standard git hooks, not Claude Code hooks)
