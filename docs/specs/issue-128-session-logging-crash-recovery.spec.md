# Issue #128: Add Pre-Edit Logging for Crash Recovery

**Status**: Draft
**Priority**: High
**Created**: 2025-10-23
**Category**: Orchestration Infrastructure
**Scope**: Single pre-edit hook for crash recovery

---

## Problem Statement

When an agent crashes during implementation, there's **no record** of:
- Which file it was editing when it crashed
- What task it was working on
- How far through the spec implementation it got

**Result**: Cannot resume from where it left off - must restart from beginning or guess.

### Example Failure Scenario

```
implement-agent working on Issue #126:
  1. Task T1: Archive terminal-worker-implementer.md ✅ (completed)
  2. Task T2: Update implement-agent.md
     - Start editing agents/implement-agent.md
     - Remove line 162 (terminal-worker spawn)
     - Remove line 174 (session-log update after worker)
     - [CRASH - out of context, rate limit, etc.]

  3. On resume:
     - session-log.xml shows: T1 completed, T2 status unknown
     - No record of which file was being edited
     - No record of what changes were made
     - Must re-read spec, figure out T2, start over
```

**What we need**: A log showing "was editing agents/implement-agent.md for task T2" so we can resume.

---

## Solution: Pre-Edit Logging Hook

Add a **pre-edit hook** that logs:
1. Which file is about to be edited
2. What task (if any) is currently active
3. Timestamp

**Purpose**: Create breadcrumbs for crash recovery, not enforcement.

### Architecture

```
Agent calls Edit/Write/MultiEdit
         ↓
   pre-edit hook runs
         ↓
   Append to .context/edit-log.xml:
     <edit ts="..." file="..." task="..." />
         ↓
   Allow edit to proceed
```

**Non-blocking**: Always succeeds, never blocks edits.

---

## Implementation

### Hook: pre-edit.sh

**Location**: `hooks/pre-edit.sh` (or configured in settings.json)

```bash
#!/bin/bash
# Pre-edit logging hook for crash recovery
# Logs which file is being edited and current task context

# Only run in issue worktrees
if [[ ! "$PWD" =~ worktrees/issue-[0-9]+ ]]; then
  exit 0
fi

# Get file being edited from environment/args
FILE_PATH="${EDIT_FILE_PATH:-unknown}"

# Extract current task from session-log.xml
CURRENT_TASK="none"
if [ -f .context/session-log.xml ]; then
  CURRENT_TASK=$(python3 -c "
import xml.etree.ElementTree as ET
try:
    tree = ET.parse('.context/session-log.xml')
    root = tree.getroot()
    tasks = root.find('tasks')
    if tasks:
        for task in tasks.findall('task[@status=\"in_progress\"]'):
            task_id = task.get('id', 'unknown')
            assign = task.find('assign')
            desc = assign.text if assign is not None else 'unknown'
            print(f'{task_id}: {desc}')
            break
except:
    print('error')
" 2>/dev/null)
fi

# Create edit-log.xml if doesn't exist
if [ ! -f .context/edit-log.xml ]; then
  cat > .context/edit-log.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<edit-log>
  <!-- Crash recovery breadcrumbs: which files being edited for which tasks -->
</edit-log>
EOF
fi

# Append edit entry
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/edit-log.xml')
root = tree.getroot()

edit = ET.SubElement(root, 'edit')
edit.set('ts', '$TIMESTAMP')
edit.set('file', '$FILE_PATH')
edit.set('task', '$CURRENT_TASK')

tree.write('.context/edit-log.xml', xml_declaration=True, encoding='UTF-8')
" 2>/dev/null

# Always succeed, never block
exit 0
```

### Output: edit-log.xml

**Location**: `.context/edit-log.xml`

**Format**:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<edit-log>
  <edit ts="2025-10-23T10:15:00Z" file="agents/terminal-worker-implementer.md" task="T1: Archive terminal-worker-implementer.md"/>
  <edit ts="2025-10-23T10:17:00Z" file="archived-agents/terminal-worker-implementer.md" task="T1: Archive terminal-worker-implementer.md"/>
  <edit ts="2025-10-23T10:20:00Z" file="agents/implement-agent.md" task="T2: Update implement-agent.md"/>
  <edit ts="2025-10-23T10:22:00Z" file="agents/implement-agent.md" task="T2: Update implement-agent.md"/>
  <!-- CRASH HERE -->
</edit-log>
```

**On crash recovery**:
```bash
# Check last edit
tail -2 .context/edit-log.xml

# Output:
# <edit ts="2025-10-23T10:22:00Z" file="agents/implement-agent.md" task="T2: Update implement-agent.md"/>
# </edit-log>

# Resume: "I was editing agents/implement-agent.md for task T2"
```

---

## Acceptance Criteria

### Core Functionality

- [ ] **Hook created**: `hooks/pre-edit.sh` exists
- [ ] **Logging works**: Edit file → entry added to edit-log.xml
- [ ] **Non-blocking**: Hook never blocks edits (always exit 0)
- [ ] **Task detection**: Reads current `in_progress` task from session-log.xml
- [ ] **Fallback**: If no session-log.xml, logs `task="none"`
- [ ] **Creates log**: If edit-log.xml missing, creates it automatically

### Resume Capability

- [ ] **Last edit visible**: Can read last edit from edit-log.xml
- [ ] **File path captured**: Full path to edited file
- [ ] **Task context captured**: Task ID + description
- [ ] **Timestamp captured**: When edit happened

### Testing

- [ ] **Test: Normal edit**: Edit file in worktree → logged
- [ ] **Test: No session-log**: Edit without session-log.xml → logs task="none"
- [ ] **Test: Multiple tasks**: Edit with task T1, then T2 → correct task logged
- [ ] **Test: Non-worktree**: Edit in main repo → hook skips (no log)
- [ ] **Test: Crash recovery**: Simulate crash, check last edit, verify can resume

### Documentation

- [ ] **Document hook**: Add to orchestration-enforcement-guide.md
- [ ] **Document edit-log.xml**: Format and purpose
- [ ] **Document resume workflow**: How to check last edit on crash
- [ ] **Add to /issue dashboard**: Show last edit timestamp/file

---

## Benefits

✅ **Crash Recovery**: Know exactly where agent left off
✅ **Resume Context**: See which file + task was active
✅ **Progress Tracking**: Timeline of edits during implementation
✅ **Debugging**: Understand edit sequence when issues occur
✅ **Non-Intrusive**: Never blocks, always succeeds

---

## Implementation Plan

### Week 1: Core Hook

**Day 1-2**: Create hook
- Write `hooks/pre-edit.sh` script
- Test logging to edit-log.xml
- Test task detection from session-log.xml
- Ensure non-blocking behavior

**Day 3**: Configuration
- Add hook to settings.json (if Claude Code supports)
- Document manual setup if needed
- Test hook triggers on Edit/Write/MultiEdit

**Day 4-5**: Testing
- Test in worktree vs non-worktree
- Test with/without session-log.xml
- Test crash recovery scenario
- Verify edit-log.xml format

### Week 2: Integration & Documentation

**Day 1-2**: Dashboard Integration
- Add to `/issue` command: show last edit
- Format: "Last edit: agents/implement-agent.md (T2, 5 mins ago)"
- Link to edit-log.xml for full history

**Day 3-4**: Documentation
- Update orchestration-enforcement-guide.md
- Add crash recovery workflow guide
- Document edit-log.xml format
- Add examples of resume process

**Day 5**: Final Testing
- Full issue lifecycle with hook enabled
- Simulate crashes at various points
- Verify resume capability works
- Performance check (hook overhead)

---

## Resume Workflow

### On Crash

```bash
# 1. Check last edit
tail -5 .context/edit-log.xml

# Output:
# <edit ts="2025-10-23T10:22:00Z" file="agents/implement-agent.md" task="T2: Update implement-agent.md"/>

# 2. Check task status in session-log.xml
grep 'task id="T2"' .context/session-log.xml

# Output:
# <task id="T2" status="in_progress" agent="implement-agent">

# 3. Resume
# - Know: Was editing agents/implement-agent.md
# - Know: For task T2 (Update implement-agent.md)
# - Know: Task still in_progress (not completed before crash)
# - Action: Open agents/implement-agent.md, continue task T2
```

### Dashboard View

```bash
/issue

# Output includes:
📊 Issue #126 Status:
  Phase: execute
  Last Edit: agents/implement-agent.md
  Task: T2 (Update implement-agent.md)
  Time: 5 minutes ago
  Status: in_progress
```

---

## Files to Create/Update

### New Files

- `hooks/pre-edit.sh` - Pre-edit logging hook
- `.context/edit-log.xml` - Edit breadcrumb log (auto-created per worktree)
- `tests/test-pre-edit-hook.sh` - Test suite

### Updated Files

- `settings.json` - Hook configuration (if needed)
- `docs/orchestration-enforcement-guide.md` - Document logging hook
- `commands/issue.sh` - Add last edit to dashboard
- `.gitignore` - Add `.context/edit-log.xml` (worktree-local)

---

## Non-Goals (Explicitly Out of Scope)

❌ **Enforcement**: Hook does NOT block edits
❌ **Validation**: Hook does NOT validate task status
❌ **Post-edit**: No post-edit hook (only pre-edit)
❌ **Phase gates**: No phase transition validation
❌ **Audit tools**: No validation/repair scripts
❌ **Heuristics**: No commit-to-task ratio checking

**This is purely for crash recovery context, nothing more.**

---

## Testing Scenarios

### Scenario 1: Normal Operation

```bash
# implement-agent editing files
Edit agents/implement-agent.md → logged
Edit settings.json → logged
Edit commands/prime_issue_orchestration.md → logged

# check edit-log.xml
cat .context/edit-log.xml
# Shows: 3 edits, all with task T2
```

### Scenario 2: Crash During Edit

```bash
# implement-agent crashes mid-edit
Edit agents/implement-agent.md → logged (pre-edit)
[CRASH - context limit exceeded]

# On resume
tail .context/edit-log.xml
# Shows: Last edit was agents/implement-agent.md for T2
# Resume: Continue editing that file for T2
```

### Scenario 3: No Active Task

```bash
# Manual edit outside task context
cd worktrees/issue-126
Edit README.md → logged with task="none"

# check edit-log.xml
# Shows: edit file="README.md" task="none"
```

### Scenario 4: Multiple Tasks

```bash
# Switch between tasks
Mark T2 in_progress
Edit agents/implement-agent.md → logged (task=T2)

Mark T2 completed, T3 in_progress
Edit settings.json → logged (task=T3)

# check edit-log.xml
# Shows: First edit T2, second edit T3
```

---

## Success Metrics

- [ ] **Hook overhead**: < 50ms per edit
- [ ] **Crash recovery**: 100% can identify last file + task
- [ ] **Reliability**: Hook never fails or blocks edits
- [ ] **Coverage**: Logs 100% of Edit/Write/MultiEdit calls in worktrees

---

## Future Enhancements (Not in Scope)

- Log actual edit content (diff) for rollback capability
- Compress edit-log.xml if > 1000 entries
- Integrate with git commits (cross-reference)
- Machine learning: predict crash points from edit patterns
- Real-time edit streaming to external monitor

---

## References

- **Issue #126**: Retire terminal-worker-implementer (motivation: need better logging)
- **agents/implement-agent.md**: Agent that needs crash recovery
- **scripts/session-helpers.sh**: Existing session-log.xml infrastructure
- **.context/session-log.xml**: Task status source

---

## Summary

**What it does**: Logs "editing file X for task Y" before each edit

**Why**: On crash, know exactly where agent left off to resume

**How**: Pre-edit hook writes to `.context/edit-log.xml`

**Enforcement**: None - always succeeds, never blocks

**Scope**: Minimal - single hook, single log file, crash recovery only
