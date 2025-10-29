# Orchestration Enforcement System Guide

**Issue**: #36
**Created**: 2025-10-01
**Status**: Implemented

## Overview

The orchestration enforcement system ensures that orchestrators follow documented workflow patterns by:
1. **Enforcing phase-agent whitelists** - Only designated agents can run in each phase
2. **Logging orchestrator actions** - All direct tool usage is tracked for visibility
3. **Providing compliance metrics** - Dashboard shows enforcement status

This guide explains the architecture, design decisions, and troubleshooting steps for the enforcement system.

---

## Architecture Overview

### Components

```
┌─────────────────────────────────────────────────────────┐
│                  Enforcement System                      │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  Configuration:                                          │
│  └─ phase-agents.json (whitelist)                       │
│                                                          │
│  Hooks:                                                  │
│  ├─ pre-task-spawn.sh (validates agent spawns)          │
│  └─ log-orchestrator-action.sh (captures tool usage)    │
│                                                          │
│  State:                                                  │
│  ├─ orchestrator-actions.xml (action log)               │
│  └─ compute-state.py (metrics computation)              │
│                                                          │
│  Visibility:                                             │
│  └─ issue.sh dashboard (displays compliance)            │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

### Data Flow

```
Orchestrator Action → PreToolUse Hook → Validation/Logging → Action Log
                                  ↓
                          Block if Unauthorized
                                  ↓
                          Log to orchestrator-actions.xml
                                  ↓
                          Compute metrics (compute-state.py)
                                  ↓
                          Display in dashboard (issue.sh)
```

---

## Design Decisions

### DEBATE 1: Enforcement Mechanism

**Decision**: Block + Log

**Options Considered**:
- A) Block + Log: Prevent unauthorized agent spawns, log all orchestrator actions
- B) Log Only: Allow everything but create visibility through logging
- C) Progressive: Start with logging, add blocking in Phase 2

**Rationale**:
- Blocking unauthorized agent spawns prevents workflow violations immediately
- Logging orchestrator actions provides visibility without breaking current workflows
- Orchestrator can still use Read/Grep (observation tools) but Write/Edit should go through agents
- Clear enforcement boundary: agent spawning must follow rules, direct edits are visible

### DEBATE 2: Action Logging Scope

**Decision**: Strategic Logging (Task, Write/Edit, Bash)

**Options Considered**:
- A) All Tools: Read, Write, Edit, MultiEdit, Bash, Grep, Glob, Task
- B) Mutating Only: Write, Edit, MultiEdit, Bash (with side effects)
- C) Strategic: Task (agents), Write/Edit (direct changes), Bash (commands)

**Rationale**:
- Task tool = agent spawning decisions (enforcement point)
- Write/Edit/MultiEdit = direct orchestrator changes (visibility need)
- Bash = potential side effects (audit trail)
- Read/Grep/Glob = observation only, would create excessive noise
- Balances visibility with log bloat

### DEBATE 3: Configuration Location

**Decision**: Separate Config File (`~/.claude/config/phase-agents.json`)

**Options Considered**:
- A) settings.local.json: Alongside other hook configuration
- B) Separate config file: `~/.claude/config/phase-agents.json`
- C) Embedded in compute-state.py: Single source with state logic

**Rationale**:
- Clean separation of concerns
- Easy to update without touching hooks or state computation
- Can be version controlled separately
- Allows future expansion (agent capabilities, permissions, etc.)
- JSON format is easy to parse in both Python and Bash

---

## Phase-Agent Whitelist

### Configuration File

**Location**: `~/.claude/config/phase-agents.json`

**Structure**:
```json
{
  "phases": {
    "discussion": {
      "description": "Create and finalize implementation specification",
      "allowed_agents": ["spec-agent", "spec-sync-validator"]
    },
    "execute": {
      "description": "Break down spec into tasks and implement",
      "allowed_agents": [
        "implement-agent",
        "task-decomposer"
      ]
    },
    "validate": {
      "description": "Verify implementation meets spec",
      "allowed_agents": ["spec-sync-validator"]
    },
    "compact": {
      "description": "Extract learning, prepare PR",
      "allowed_agents": ["compact-agent"]
    },
    "complete": {
      "description": "Create PR and finalize issue",
      "allowed_agents": ["merge-agent"]
    },
    "cleanup": {
      "description": "Remove worktree after completion",
      "allowed_agents": ["cleanup-agent"]
    }
  },
  "validation": {
    "strict_mode": true,
    "block_unauthorized": true,
    "log_all_attempts": true
  }
}
```

### Rationale for Each Phase

**Discussion Phase**:
- `spec-agent`: Creates specifications
- `spec-sync-validator`: Validates spec against requirements
- *Why limited*: Specification work is distinct from implementation

**Execute Phase**:
- `implement-agent`: Direct file operations and code changes
- `task-decomposer`: Breaks specs into tasks
- *Why multiple*: Implementation requires both task planning and execution capabilities

**Validate Phase**:
- `spec-sync-validator`: Checks implementation against spec
- *Why single*: Validation is a specific, focused activity

**Compact/Complete/Cleanup**:
- Single-purpose agents for each phase
- *Why restricted*: These are critical workflow boundaries requiring specific agents

---

## Hook System

### pre-task-spawn.sh

**Purpose**: Validate agent spawns against phase whitelist

**When**: Runs before every Task tool use (PreToolUse hook)

**Logic**:
1. Extract agent name from Task tool parameters
2. Load current phase from session-log.xml
3. Load phase-agents.json configuration
4. Validate agent is in allowed list for current phase
5. If unauthorized:
   - Log attempt to orchestrator-actions.xml
   - Return error message and exit with non-zero code
6. If authorized:
   - Log attempt as authorized
   - Allow task to proceed

**Error Message**:
```
❌ Unauthorized agent spawn blocked by phase enforcement

Phase: execute
Agent: compact-agent
Allowed: implement-agent, task-decomposer

Phase enforcement prevents spawning agents outside the allowed whitelist.
See ~/.claude/config/phase-agents.json for phase-agent mappings.
```

### log-orchestrator-action.sh

**Purpose**: Log all orchestrator tool usage for visibility

**When**: Runs before Write, Edit, MultiEdit, Bash tool usage (PreToolUse hook)

**Logic**:
1. Detect worktree context (only logs in orchestration sessions)
2. Extract tool name and parameters from hook input
3. Get current phase from session-log.xml
4. Determine authorization status:
   - Task tool: Always authorized (agent spawning)
   - Other tools: Marked as "n/a" (visibility mode)
5. Append action to orchestrator-actions.xml with file locking
6. Exit successfully (never blocks)

**Action Log Entry**:
```xml
<action id="A1727826180123" ts="2025-10-01T21:30:00Z" phase="execute">
  <tool>Edit</tool>
  <description>Edit operation on scripts/compute-state.py</description>
  <authorized>n/a</authorized>
  <file>scripts/compute-state.py</file>
</action>
```

---

## Action Logging Schema

### orchestrator-actions.xml

**Location**: `.context/orchestrator-actions.xml` (per worktree)

**Lifecycle**: Created during session initialization, archived during compaction

**Schema**:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<orchestrator-actions>
  <action id="A{timestamp}" ts="ISO8601" phase="{phase_name}">
    <tool>{tool_name}</tool>
    <description>{human_readable}</description>
    <authorized>{true|false|n/a}</authorized>
    <file>{optional_file_path}</file>
    <agent>{optional_agent_name}</agent>
  </action>
  ...
</orchestrator-actions>
```

**Field Descriptions**:
- `id`: Unique action ID (A + millisecond timestamp)
- `ts`: ISO 8601 timestamp
- `phase`: Current orchestration phase
- `tool`: Claude Code tool name (Task, Write, Edit, MultiEdit, Bash)
- `description`: Human-readable description
- `authorized`:
  - `true`: Agent spawn that passed validation
  - `false`: Agent spawn that was blocked
  - `n/a`: Direct tool usage (logged for visibility)
- `file`: File path for file operations (optional)
- `agent`: Agent name for Task tool usage (optional)

---

## State Computation Integration

### compute-state.py Extensions

**New Functions**:

1. `parse_orchestrator_actions()`
   - Parses orchestrator-actions.xml
   - Computes action metrics
   - Returns dict with counts and violations

2. `load_phase_agents_config()`
   - Loads phase-agents.json
   - Returns phase-to-agents mapping
   - Includes strict_mode flag

**New State Fields**:

```python
{
  "orchestrator_actions": {
    "total_actions": 15,
    "unauthorized_actions": 2,
    "actions_by_phase": {"execute": 12, "validate": 3},
    "actions_by_tool": {"Task": 8, "Edit": 5, "Bash": 2},
    "recent_violations": [...]  # Last 5 violations
  },
  "phase_compliance": {
    "current_phase": "execute",
    "allowed_agents": ["implement-agent", "task-decomposer"],
    "strict_mode": true,
    "violations": [...]  # Same as recent_violations
  }
}
```

---

## Dashboard Integration

### issue.sh Updates

The `/issue` dashboard now displays enforcement metrics for each active session:

**Example Output**:
```
📋 Issue Orchestration Dashboard:

🔧 Active Sessions:
  #36 [execute]
    📊 15 actions (⚠️  2 unauthorized)
    🔒 Phase agents: implement-agent, task-decomposer
    💻 Use /issue-load 36 to resume
```

**Indicators**:
- ✅ All actions authorized
- ⚠️  Unauthorized actions detected
- 📊 Action count
- 🔒 Phase compliance info

---

## Example Workflows

### Compliant Workflow

```
1. Orchestrator: Load issue #36
2. Orchestrator: Call compute-state.py
3. Orchestrator: Spawn task-decomposer (Execute phase) ✅ ALLOWED
4. Task-decomposer: Generates task list
5. Orchestrator: Spawn implement-agent ✅ ALLOWED
6. Implement-agent: Makes code changes directly
7. Orchestrator: All actions logged, no violations
```

### Non-Compliant Workflow (Blocked)

```
1. Orchestrator: Load issue #36 (Execute phase)
2. Orchestrator: Attempt to spawn compact-agent ❌ BLOCKED
3. Hook: pre-task-spawn.sh validates agent
4. Hook: compact-agent NOT in execute phase whitelist
5. Hook: Logs violation, returns error
6. Orchestrator: Receives error, cannot proceed
7. User: Sees error explaining violation
```

### Non-Compliant Workflow (Logged Only)

```
1. Orchestrator: Load issue #36 (Execute phase)
2. Orchestrator: Direct Edit of src/file.ts ⚠️ LOGGED
3. Hook: log-orchestrator-action.sh captures operation
4. Hook: Logs with authorized="n/a" (visibility mode)
5. Orchestrator: Operation proceeds normally
6. Dashboard: Shows action in metrics
7. User: Can see orchestrator made direct edits
```

---

## Troubleshooting

### Error: "Unauthorized agent spawn blocked"

**Symptom**:
```
❌ Unauthorized agent spawn blocked by phase enforcement
Phase: discussion
Agent: implement-agent
Allowed: spec-agent, spec-sync-validator
```

**Cause**: Attempting to spawn an agent not in the current phase's whitelist

**Resolution**:
1. Check current phase: `compute-state.py | jq '.current_phase'`
2. Verify agent is appropriate for phase
3. Options:
   - Use a different agent from the allowed list
   - Transition to correct phase first
   - Update phase-agents.json if whitelist is wrong

### High Unauthorized Action Count

**Symptom**: Dashboard shows "⚠️  5 unauthorized actions"

**Cause**: Multiple blocked agent spawn attempts

**Resolution**:
1. View violations: `compute-state.py | jq '.phase_compliance.violations'`
2. Identify pattern in blocked agents
3. Check if orchestrator is trying to spawn wrong agents
4. Review orchestrator prompt for phase understanding
5. Consider if phase transition was missed

### Missing orchestrator-actions.xml

**Symptom**: compute-state.py returns empty action metrics

**Cause**: Action log not initialized

**Resolution**:
1. Initialize: `~/.claude/scripts/session-helpers.sh init-orchestrator-actions`
2. Or: Restart session with `/issue-load {number}`
3. File is auto-created by hooks on first action

### Phase Compliance Shows Empty Allowed Agents

**Symptom**: Dashboard shows "Phase agents: ..." with no agents listed

**Cause**: phase-agents.json not found or current phase not in config

**Resolution**:
1. Check file exists: `ls ~/.claude/config/phase-agents.json`
2. Verify JSON is valid: `cat ~/.claude/config/phase-agents.json | jq`
3. Check current phase is in config
4. Reinstall config if missing (from main repo)

---

## Testing the System

### Manual Test Scenario

**Goal**: Verify enforcement blocks unauthorized spawns

**Steps**:
1. Load test issue in Execute phase
2. Attempt to spawn `compact-agent` (wrong phase)
3. Verify error message appears
4. Check orchestrator-actions.xml shows violation
5. Verify dashboard shows unauthorized action

**Expected Results**:
- Agent spawn is blocked
- Clear error message explains violation
- Action is logged as unauthorized=false
- Dashboard reflects violation count

### Compliance Check

**Goal**: Verify compliant workflow works normally

**Steps**:
1. Load issue in Execute phase
2. Spawn `implement-agent` (allowed)
3. Verify agent runs successfully
4. Check orchestrator-actions.xml shows authorized=true
5. Verify dashboard shows all actions authorized

**Expected Results**:
- Agent spawns without error
- Work proceeds normally
- Action logged as authorized
- Dashboard shows clean compliance

---

## Future Enhancements

### Phase 2 Possibilities

1. **Granular File Restrictions**
   - Specify which files each agent can modify
   - Enforce via additional validation in hooks

2. **Time-Based Metrics**
   - Track how long orchestrators spend in each phase
   - Identify bottlenecks

3. **Action Replay**
   - Recreate orchestration sequence from action log
   - Debugging and post-mortem analysis

4. **Dashboard Visualization**
   - Web UI showing action timeline
   - Graphical representation of violations

5. **Automated Remediation**
   - Suggest correct agent when violation occurs
   - Auto-transition to correct phase

---

## Maintenance

### Updating Phase Whitelists

**When**: Adding new agents or changing phase responsibilities

**Steps**:
1. Edit `~/.claude/config/phase-agents.json`
2. Update allowed_agents array for affected phase
3. Commit to main repo (not worktree)
4. Existing sessions pick up changes immediately

**Example**:
```json
{
  "phases": {
    "execute": {
      "allowed_agents": [
        "implement-agent",
        "task-decomposer",
        "new-specialized-agent"  // Added
      ]
    }
  }
}
```

### Reviewing Action Logs

**Goal**: Understand orchestrator behavior patterns

**Tools**:
```bash
# Count actions by tool
python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/orchestrator-actions.xml')
actions = tree.getroot().findall('action')
tools = {}
for a in actions:
    tool = a.find('tool').text
    tools[tool] = tools.get(tool, 0) + 1
print(tools)
"

# List all violations
python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/orchestrator-actions.xml')
for a in tree.getroot().findall('action'):
    if a.find('authorized').text == 'false':
        print(f\"{a.get('id')}: {a.find('description').text}\")
"
```

### Archiving Action Logs

**When**: During compaction phase

**Process**:
- orchestrator-actions.xml is preserved in `.context/` directory
- Can be copied to `.orchestration/archived-sessions/` for long-term storage
- Current implementation leaves in `.context/` until worktree cleanup

---

## Related Documentation

- [Issue Orchestration Architecture](issue-orchestration-architecture.md)
- [Prime Issue Orchestration](/prime_issue_orchestration)
- [CLAUDE.md](../CLAUDE.md) - Global orchestration rules
- [Phase-Agents Config](~/.claude/config/phase-agents.json)
- [Issue #36](https://github.com/cybermelons/claude-code-repo/issues/36) - Original requirement

---

## Changelog

**2025-10-01**: Initial implementation (Issue #36)
- Phase-agent whitelist enforcement
- Orchestrator action logging
- State computation integration
- Dashboard display
