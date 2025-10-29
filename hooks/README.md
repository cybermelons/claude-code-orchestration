# Pre-Edit Logging Hook

## Purpose

The `pre-edit.sh` hook provides crash recovery capabilities by logging which files are being edited and what tasks are active. When an agent crashes during implementation, we can check the edit log to see exactly where it left off.

## How It Works

**Before each file edit:**
1. Hook checks if we're in an issue worktree
2. Extracts current task from `.orchestration/session-log.xml`
3. Logs edit to `.orchestration/edit-log.xml`:
   - Timestamp
   - File being edited
   - Active task (if any)
4. Always succeeds (exit 0) - never blocks edits

## Usage

### Automatic (Recommended)

Configure in your settings.json:

```json
{
  "hooks": {
    "pre-edit": "hooks/pre-edit.sh"
  }
}
```

### Manual Testing

```bash
cd worktrees/issue-XXX

# Set file being edited
export EDIT_FILE_PATH="agents/my-agent.md"

# Run hook
bash hooks/pre-edit.sh

# Check log
cat .orchestration/edit-log.xml
```

## Output Format

### edit-log.xml

```xml
<?xml version="1.0" encoding="UTF-8"?>
<edit-log>
  <edit ts="2025-10-23T10:15:00Z" file="agents/implement-agent.md" task="T1: Update implement-agent"/>
  <edit ts="2025-10-23T10:17:00Z" file="settings.json" task="T2: Configure hooks"/>
  <edit ts="2025-10-23T10:20:00Z" file="README.md" task="none"/>
</edit-log>
```

## Crash Recovery

### When Agent Crashes

```bash
# 1. Check last edit
tail -5 .orchestration/edit-log.xml

# Output:
# <edit ts="2025-10-23T10:20:00Z" file="agents/implement-agent.md" task="T2: Update agent"/>

# 2. Check task status
grep 'task id="T2"' .orchestration/session-log.xml

# 3. Resume from last known state
# - Open: agents/implement-agent.md
# - Continue: Task T2
```

### Dashboard Integration

The `/issue` command can show last edit:

```bash
/issue

# Output:
Last Edit: agents/implement-agent.md (T2: Update agent, 5 mins ago)
```

## Testing

Run the test suite:

```bash
bash tests/test-pre-edit-hook.sh
```

### Test Coverage

- ✓ Hook exists and is executable
- ✓ Runs successfully in worktree
- ✓ Logs file path correctly
- ✓ Captures task context from session-log.xml
- ✓ Handles missing session-log.xml (logs task="none")
- ✓ Skips execution outside worktree
- ✓ Multiple edits append correctly
- ✓ Always exits 0 (non-blocking)

## Behavior

### In Worktree

```bash
cd worktrees/issue-128
# Hook runs, logs edits
```

### Outside Worktree

```bash
cd /Users/myuser/.claude
# Hook exits immediately (no logging)
```

### With Task Active

```xml
<!-- session-log.xml has in_progress task -->
<task id="T1" status="in_progress">
  <assign>Implement feature X</assign>
</task>

<!-- edit-log.xml entry -->
<edit ts="..." file="..." task="T1: Implement feature X"/>
```

### Without Task

```xml
<!-- No in_progress task in session-log.xml -->

<!-- edit-log.xml entry -->
<edit ts="..." file="..." task="none"/>
```

## Configuration

### Environment Variables

- `EDIT_FILE_PATH`: Path to file being edited (required)

### Files Used

- `.orchestration/session-log.xml`: Source for current task
- `.orchestration/edit-log.xml`: Output log (created if missing)

### .gitignore

The edit log is worktree-local and excluded from git:

```
.orchestration/edit-log.xml
```

## Non-Blocking Design

The hook **always succeeds** (exit 0), even if:
- session-log.xml is missing
- session-log.xml is corrupted
- Python fails
- File system errors occur

**Result**: Edits are never blocked, ensuring smooth agent operation.

## Performance

- **Overhead**: ~10-20ms per edit
- **Impact**: Negligible for normal agent workflows
- **Optimization**: Only runs in issue worktrees

## Future Enhancements

Possible improvements (not currently implemented):

- Log edit diffs for rollback capability
- Compress old edit logs (> 1000 entries)
- Cross-reference with git commits
- Real-time edit streaming to monitoring dashboard
- Predict crash points from edit patterns

## References

- **Specification**: `docs/specs/issue-128-session-logging-crash-recovery.spec.md`
- **Issue**: #128 - Add Pre-Edit Logging for Crash Recovery
- **Session Log Format**: `.orchestration/session-log.xml`
- **Test Suite**: `tests/test-pre-edit-hook.sh`
