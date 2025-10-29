# tasks.xml Format and Git Commit Conventions

This document describes the `.context/tasks.xml` file format and git commit message conventions for task completion tracking.

## Overview

The task decomposition system uses two complementary mechanisms:
1. **tasks.xml** - The canonical task plan (immutable after generation)
2. **Git commit messages** - The source of truth for task completion (immutable audit trail)

This separation provides:
- Clear distinction between plan (tasks.xml) and reality (git history)
- Immutable completion tracking via git commits
- Session resumption capability by parsing git history
- No state duplication or synchronization issues

## tasks.xml File Format

### Location
- **Path**: `.context/tasks.xml` (gitignored, per-worktree)
- **Created by**: `/decompose` command (task-decomposer agent)
- **Updated**: Never (immutable once created)
- **Consumed by**: `compute-state.py`, `/validate` command

### XML Schema

```xml
<?xml version="1.0" encoding="UTF-8"?>
<tasks issue="{{ISSUE_NUMBER}}" title="{{ISSUE_TITLE}}" created="{{TIMESTAMP}}">

  <phase name="{{PHASE_NAME}}">
    <task id="{{TASK_ID}}">
      <title>{{TASK_TITLE}}</title>
      <description>{{TASK_DESCRIPTION}}</description>
      <files>{{FILE_PATHS}}</files>
      <dependencies>{{DEPENDENCY_TASK_IDS}}</dependencies>
      <validation>{{VALIDATION_CRITERIA}}</validation>
      <complexity>{{COMPLEXITY}}</complexity>
    </task>
    <!-- More tasks... -->
  </phase>

  <!-- More phases... -->
</tasks>
```

### Element Descriptions

#### `<tasks>` (Root Element)
- **Attributes**:
  - `issue` (required): GitHub issue number
  - `title` (required): Issue title
  - `created` (required): ISO 8601 timestamp of task decomposition

#### `<phase>` (Optional, Repeatable)
- **Attributes**:
  - `name` (required): Phase name (e.g., "foundation", "implementation", "integration")
- **Purpose**: Logical grouping of related tasks for organization

#### `<task>` (Required, Repeatable)
- **Attributes**:
  - `id` (required): Unique task identifier (T001, T002, etc.)
- **Child Elements**:
  - `<title>`: Short task name
  - `<description>`: Detailed task description
  - `<files>`: File paths affected (space or newline separated)
  - `<dependencies>`: Space-separated task IDs that must complete first
  - `<validation>`: Acceptance criteria for task completion
  - `<complexity>`: Estimated difficulty (`low`, `medium`, or `high`)

### Example

```xml
<?xml version="1.0" encoding="UTF-8"?>
<tasks issue="57" title="Add task decomposition file output to /decompose command" created="2025-10-03T22:20:00Z">

  <phase name="foundation">
    <task id="T001">
      <title>Create XML schema and tasks.xml template</title>
      <description>Design and document the XML schema for tasks.xml</description>
      <files>docs/schemas/tasks.xml.template</files>
      <dependencies></dependencies>
      <validation>Template file exists with complete XML structure</validation>
      <complexity>low</complexity>
    </task>

    <task id="T002">
      <title>Create Python utility for tasks.xml generation</title>
      <description>Build Python module for generating tasks.xml files</description>
      <files>scripts/task_writer.py</files>
      <dependencies>T001</dependencies>
      <validation>Module can generate valid tasks.xml files</validation>
      <complexity>medium</complexity>
    </task>
  </phase>

</tasks>
```

## Git Commit Message Conventions

### Format

```
feat: implement {{TASK_ID}} - {{description}}

{{optional detailed body}}

🤖 Generated with [Claude Code](https://claude.com/claude-code)

Co-Authored-By: Claude <noreply@anthropic.com>
```

### Task ID Pattern

- **Pattern**: `T` followed by 3+ digits
- **Examples**: T001, T002, T023, T145
- **Case**: Uppercase recommended, but case-insensitive matching
- **Placement**: Anywhere in commit message (usually in subject line)

### Commit Examples

**Single Task:**
```
feat: implement T001 - create XML schema template

Created tasks.xml.template with complete schema documentation.
Includes element descriptions and usage examples.
```

**Multiple Tasks in One Commit:**
```
feat: implement T001, T002, T004, T005, T006 - task decomposition foundation

Implemented core infrastructure:
- T001: XML schema template
- T002: task_writer.py utility
- T004: session-log.xml template update
- T005: task_completion_tracker.py
- T006: compute-state.py integration
```

**Task Mentioned in Body:**
```
fix: correct task completion detection logic

Fixed regex pattern in task_completion_tracker.py to properly
detect T001-style task IDs in commit messages.

Resolves issue with T005 validation.
```

## Task Completion Detection

### How It Works

1. **Parse tasks.xml** to get all planned task IDs (T001, T002, ...)
2. **Scan git log** from `main..HEAD` for commit messages
3. **Extract task IDs** using regex pattern `\bT\d{3,}\b`
4. **Mark as complete** any task ID found in commit messages
5. **Calculate metrics**: completion rate, pending tasks, etc.

### Implementation

```python
from task_completion_tracker import get_task_completion_stats

# Get task IDs from tasks.xml
task_ids = ["T001", "T002", "T003", ...
]

# Check completion status against git history
stats = get_task_completion_stats(task_ids)

print(f"Completed: {stats['completed']}/{stats['total']}")
print(f"Rate: {stats['completion_rate']:.1%}")
print(f"Pending: {stats['pending_tasks']}")
```

### Output Example

```json
{
  "total": 10,
  "completed": 6,
  "pending": 4,
  "completion_rate": 0.6,
  "completed_tasks": ["T001", "T002", "T003", "T004", "T005", "T006"],
  "pending_tasks": ["T007", "T008", "T009", "T010"],
  "status": {
    "T001": true,
    "T002": true,
    "T003": false,
    ...
  }
}
```

## Integration with Orchestration

### session-log.xml Reference

The session-log.xml file includes a minimal reference to tasks.xml:

```xml
<!-- Task Decomposition Reference -->
<tasks path=".context/tasks.xml" />
```

No task state is duplicated in session-log.xml - all state queries parse tasks.xml and git history on-demand.

### compute-state.py Integration

When `compute-state.py` runs:

1. Reads `<tasks path=".context/tasks.xml" />` from session-log.xml
2. Parses `.context/tasks.xml` to get all tasks and metadata
3. Calls `task_completion_tracker.get_task_completion_stats()` for git-based completion
4. Merges completion status into task data
5. Returns comprehensive state including task decomposition

```json
{
  "task_decomposition": {
    "tasks": [...],
    "stats": {
      "total": 10,
      "completed": 6,
      "pending": 4,
      "completion_rate": 0.6
    }
  },
  "completion_metrics": {
    "tasks_completed": 6,
    "tasks_pending": 4,
    "total_tasks": 10,
    "completion_rate": 0.6
  }
}
```

### /validate Command

The `/validate` command uses task completion data to:
- Report progress: "📊 Task Completion: 6/10 (60%)"
- List completed tasks: "✅ Completed: T001, T002, T003..."
- List pending tasks: "⏳ Pending: T007, T008, T009..."
- Validate planned vs implemented features

### /compact-issue Command

The `/compact-issue` command extracts task metrics for organizational learning:
- Task decomposition accuracy
- Completion rate analysis
- Dependency ordering effectiveness
- Phase structure validation

## Best Practices

### Task ID Assignment

- Use sequential IDs: T001, T002, T003...
- Start from T001 for each issue (not globally unique)
- Pad with zeros for sortability
- Reserve T000 for meta-tasks (if needed)

### Commit Message Guidelines

**DO:**
- ✅ Reference task IDs in every implementation commit
- ✅ Use descriptive commit messages beyond just the task ID
- ✅ Group related tasks in single commits when appropriate
- ✅ Include task IDs in both subject and body

**DON'T:**
- ❌ Create commits without task ID references (unless it's a fix or refactor)
- ❌ Skip task IDs for minor changes (better to be explicit)
- ❌ Use non-standard ID formats (stick to T### pattern)

### Task Decomposition

**Effective tasks.xml files:**
- Have 3-10 tasks (atomic enough but not too granular)
- Include clear validation criteria for each task
- Specify file dependencies explicitly
- Group tasks into logical phases
- Use descriptive titles and detailed descriptions

**Ineffective tasks.xml files:**
- Too many micro-tasks (>15) - overhead of tracking exceeds value
- Too few tasks (<3) - not granular enough for progress tracking
- Vague validation criteria - hard to determine completion
- Missing dependency information - parallel work conflicts

## Troubleshooting

### Task Not Marked as Complete

**Symptom**: Task completed but `compute-state.py` shows it as pending

**Causes**:
1. Task ID not in commit message
2. Typo in task ID (T01 instead of T001)
3. Wrong case (t001 instead of T001) - should still work but verify
4. Commit not pushed/visible in `git log main..HEAD`

**Solution**:
```bash
# Check if task ID is in any commits
git log main..HEAD --grep="T001"

# Amend last commit if needed
git commit --amend -m "feat: implement T001 - description"
```

### compute-state.py Not Finding tasks.xml

**Symptom**: No task_decomposition section in state output

**Causes**:
1. tasks.xml doesn't exist
2. session-log.xml doesn't reference it
3. File path mismatch

**Solution**:
```bash
# Verify file exists
ls -la .context/tasks.xml

# Check session-log.xml reference
grep "tasks path" .context/session-log.xml

# Regenerate if needed
/decompose
```

### Import Error for task_completion_tracker

**Symptom**: `compute-state.py` can't import task_completion_tracker

**Solution**:
The script handles this gracefully - task completion tracking will be skipped but tasks.xml will still be parsed. All tasks will show as pending.

To fix:
```bash
# Ensure module exists
ls ~/.claude/scripts/task_completion_tracker.py

# Test import
cd ~/.claude/scripts && python3 -c "from task_completion_tracker import get_task_completion_stats"
```

## See Also

- **Schema Template**: `docs/schemas/tasks.xml.template`
- **Task Writer Utility**: `~/.claude/scripts/task_writer.py`
- **Completion Tracker**: `~/.claude/scripts/task_completion_tracker.py`
- **State Computer**: `~/.claude/scripts/compute-state.py`
- **Task Decomposer Agent**: `~/.claude/agents/task-decomposer.md`
- **Issue Orchestration**: `/prime_issue_orchestration` command
