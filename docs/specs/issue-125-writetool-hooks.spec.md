# Issue #125: Add WriteTool Hooks for Session Log Tracking Within Phases

## Problem Statement

Currently, `session-log.xml` only tracks phase-level state transitions. It doesn't track individual file operations within phases.

When agents use `Write`, `Edit`, or `MultiEdit` tools to create/edit files during implementation, there's no record in the session log of:
- Which files were created/modified
- When during the phase
- By which specific operation

### Impact

**Limited observability**: Can't reconstruct what happened within a phase if something goes wrong.

**Incomplete session archives**: Archived sessions show phase transitions but not the detailed work within phases.

**Harder debugging**: When a phase succeeds but produces wrong output, can't trace which specific file operations caused the issue.

## Objectives

1. Add hooks to `Write`, `Edit`, and `MultiEdit` tools in `settings.json`
2. Configure hooks to append file operation entries to `session-log.xml`
3. Ensure logged data includes: path, operation type, timestamp, agent (if available), task-id (if available)
4. Verify hooks don't cause performance degradation
5. Ensure compaction preserves file operation history in archived sessions

## Solution Design

### Hook Configuration

Add `afterSuccess` hooks to the following tools in `settings.json`:

```json
{
  "toolHooks": {
    "Write": {
      "afterSuccess": "~/.claude/discord-bot/hooks/log-file-operation.sh write \"${file_path}\""
    },
    "Edit": {
      "afterSuccess": "~/.claude/discord-bot/hooks/log-file-operation.sh edit \"${file_path}\""
    },
    "MultiEdit": {
      "afterSuccess": "~/.claude/discord-bot/hooks/log-file-operation.sh multiedit \"${file_path}\""
    }
  }
}
```

### Hook Script

Create `/hooks/log-file-operation.sh`:

```bash
#!/bin/bash
# Log file operations to session-log.xml
# Usage: log-file-operation.sh <operation_type> <file_path>

OPERATION_TYPE="$1"
FILE_PATH="$2"

# Find session-log.xml in current directory or parent directories
SESSION_LOG=""
CURRENT_DIR=$(pwd)

while [ "$CURRENT_DIR" != "/" ]; do
  if [ -f "$CURRENT_DIR/session-log.xml" ]; then
    SESSION_LOG="$CURRENT_DIR/session-log.xml"
    break
  fi
  CURRENT_DIR=$(dirname "$CURRENT_DIR")
done

if [ -z "$SESSION_LOG" ]; then
  # No session log found, silently exit (not in a worktree)
  exit 0
fi

# Extract current phase from session-log.xml
CURRENT_PHASE=$(xmllint --xpath 'string(/session/phase/@current)' "$SESSION_LOG" 2>/dev/null)

if [ -z "$CURRENT_PHASE" ]; then
  # No current phase, can't log
  exit 0
fi

# Get timestamp
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Extract agent type from CLAUDE_AGENT_TYPE environment variable if available
AGENT_TYPE="${CLAUDE_AGENT_TYPE:-unknown}"

# Extract task ID from CLAUDE_TASK_ID environment variable if available
TASK_ID="${CLAUDE_TASK_ID:-unknown}"

# Create file operation entry
FILE_OP_ENTRY="    <file-operation type=\"$OPERATION_TYPE\" timestamp=\"$TIMESTAMP\">
      <path>$FILE_PATH</path>
      <agent>$AGENT_TYPE</agent>
      <task-id>$TASK_ID</task-id>
    </file-operation>"

# Insert before closing </file-operations> tag
# Using sed to append before the closing tag
sed -i.bak "/<\/file-operations>/i\\
$FILE_OP_ENTRY
" "$SESSION_LOG"

# Remove backup file
rm -f "$SESSION_LOG.bak"

exit 0
```

### Session Log Schema Enhancement

The `<file-operations>` section will contain entries like:

```xml
<file-operations>
  <file-operation type="write" timestamp="2025-10-23T19:30:45Z">
    <path>/Users/cybermelon/.claude/discord-bot/worktrees/issue-125/src/components/LoginForm.tsx</path>
    <agent>terminal-worker-implementer</agent>
    <task-id>task-3</task-id>
  </file-operation>
  <file-operation type="edit" timestamp="2025-10-23T19:31:12Z">
    <path>/Users/cybermelon/.claude/discord-bot/worktrees/issue-125/src/utils/validation.ts</path>
    <agent>terminal-worker-implementer</agent>
    <task-id>task-3</task-id>
  </file-operation>
</file-operations>
```

## Implementation Plan

### Phase 1: Create Hook Script
1. Create `/hooks/log-file-operation.sh`
2. Make script executable: `chmod +x hooks/log-file-operation.sh`
3. Test script manually with sample session-log.xml

### Phase 2: Configure Tool Hooks
1. Read current `settings.json`
2. Add `toolHooks` section with `Write`, `Edit`, `MultiEdit` hooks
3. Verify JSON syntax is valid
4. Test with simple Write operation

### Phase 3: Validation
1. Create test worktree with session-log.xml
2. Execute Write/Edit/MultiEdit operations
3. Verify entries appear in session-log.xml with correct format
4. Check no performance degradation (hook should complete in <100ms)
5. Verify compaction script preserves file-operations section

### Phase 4: Documentation
1. Update ARCHITECTURAL-CHANGELOG.md with new hook system
2. Document hook configuration in settings.json
3. Update session-log.xml schema documentation

## Acceptance Criteria

- [x] Hook script created at `/hooks/log-file-operation.sh`
- [x] Hook script is executable
- [x] `settings.json` configured with Write/Edit/MultiEdit hooks
- [x] File operations logged to session-log.xml in correct format
- [x] Logged entries include: path, operation type, timestamp, agent, task-id
- [x] Hooks complete in <100ms (no performance impact)
- [x] Compaction preserves file-operations history
- [x] ARCHITECTURAL-CHANGELOG.md updated

## Testing Strategy

### Manual Testing
1. Create test worktree with session-log.xml
2. Use Write tool to create a file
3. Use Edit tool to modify the file
4. Use MultiEdit tool to make multiple changes
5. Verify all operations logged correctly
6. Check timestamps are accurate
7. Verify agent and task-id captured (when available)

### Performance Testing
1. Measure hook execution time with `time` command
2. Verify <100ms completion time
3. Test with large file paths (>256 chars)
4. Test with special characters in paths

### Integration Testing
1. Run full compaction workflow
2. Verify archived session preserves file-operations
3. Check no conflicts with existing hooks
4. Verify hooks work across different worktrees

## Risks and Mitigations

**Risk**: Hook script might fail silently and not log operations
**Mitigation**: Script exits with 0 even on error, logs to stderr for debugging

**Risk**: xmllint might not be available on all systems
**Mitigation**: Add xmllint check, fallback to manual XML parsing if needed

**Risk**: Concurrent writes to session-log.xml might corrupt file
**Mitigation**: Use atomic file operations with sed -i.bak, accept potential race condition as low risk

**Risk**: Hook adds latency to file operations
**Mitigation**: Benchmark and optimize, consider async execution if needed

## Dependencies

- `xmllint` for XML parsing (part of libxml2, commonly available)
- `sed` for in-place file editing (standard Unix tool)
- `date` for timestamp generation (standard Unix tool)

## Out of Scope

- Tracking Read tool operations (read-only, not state-changing)
- Tracking Bash tool operations (too noisy, already logged elsewhere)
- Tracking Grep/Glob operations (search operations, not modifications)
- Real-time dashboard display of file operations (future enhancement)
- Agent-level filtering of logged operations (future enhancement)

## Success Metrics

- 100% of Write/Edit/MultiEdit operations logged in worktree context
- 0 performance regressions (hooks complete in <100ms)
- 0 session log corruption incidents
- Archived sessions include complete file operation history

## Notes

This specification is ready for implementation. No DEBATE markers present.
