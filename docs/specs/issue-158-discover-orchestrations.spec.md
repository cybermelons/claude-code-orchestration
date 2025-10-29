# Specification: Discord Bot Filesystem Discovery

**Issue**: #158
**Title**: Discord bot should discover running orchestrations from filesystem
**Created**: 2025-10-23
**Status**: Draft

## Problem Statement

The Discord bot (`integrations/discord-bot/jarden.py`) only tracks sessions started via `/jarden start`, missing manually-started orchestrations in the terminal. When a user runs `/finish 123` in Discord after starting an issue in terminal, the bot reports "No issues in progress" because it only tracks in-memory sessions.

**Root Cause**: Bot relies solely on `bot.active_sessions` dictionary populated only by Discord commands. It never scans the filesystem for existing worktrees.

## Current Behavior

```python
# Bot only knows about sessions it starts
@bot.tree.command(name="start")
async def start_issue(interaction, issue_number: int):
    # Adds to bot.active_sessions
    bot.active_sessions[issue_number] = {...}

@bot.tree.command(name="finish")
async def finish_issue(interaction, issue_number: int):
    if issue_number not in bot.active_sessions:
        await interaction.response.send_message("No issues in progress")
        # User started in terminal - bot has no idea!
```

## Expected Behavior

Bot should:
1. **On startup**: Scan filesystem for active worktrees and populate `bot.active_sessions`
2. **Periodic refresh**: Re-scan every 30 seconds (aligned with dashboard updates) to detect:
   - New manually-started issues
   - Completed issues (worktree removed)
   - Phase transitions
3. **Parse session state**: Read `.orchestration/session-log.xml` from each worktree to extract:
   - Issue number
   - Current phase
   - Progress percentage
   - Started timestamp
   - Current status

## Architecture

### 1. Discovery Function

```python
async def discover_active_sessions(bot) -> Dict[int, SessionInfo]:
    """
    Scan filesystem for active orchestrations.

    Returns:
        Dict mapping issue_number -> SessionInfo
    """
    workspace = Path(bot.dashboard_state.workspace_path).expanduser()
    worktrees_dir = workspace / 'worktrees'

    discovered = {}

    # Find all issue worktrees
    for worktree in worktrees_dir.glob('issue-*'):
        if not worktree.is_dir():
            continue

        session_log = worktree / '.orchestration' / 'session-log.xml'
        if not session_log.exists():
            continue

        # Parse session info
        session = parse_session_log(session_log)
        if session:
            discovered[session.issue_num] = session

    return discovered
```

### 2. Session Parser

```python
def parse_session_log(session_log_path: Path) -> Optional[SessionInfo]:
    """
    Parse session-log.xml to extract orchestration state.

    Returns:
        SessionInfo or None if parsing fails
    """
    try:
        tree = ET.parse(session_log_path)
        root = tree.getroot()

        return SessionInfo(
            issue_num=int(root.find('.//issue-number').text),
            title=root.find('.//title').text,
            phase=root.find('.//current-phase').text,
            started=root.find('.//started').text,
            worktree=root.find('.//worktree').text,
            # Calculate progress from phase status
            progress=calculate_progress(root)
        )
    except Exception as e:
        logger.error(f"Failed to parse {session_log_path}: {e}")
        return None

def calculate_progress(root: ET.Element) -> int:
    """Calculate progress percentage from phase completion."""
    phases = ['discussion', 'execute', 'validate', 'compact', 'complete']
    completed = 0

    for phase in root.findall('.//phase'):
        status = phase.get('status')
        if status == 'completed':
            completed += 1

    return int((completed / len(phases)) * 100)
```

### 3. Startup Integration

```python
@bot.event
async def on_ready():
    print(f'{bot.user} has connected to Discord!')

    # Discover existing sessions
    discovered = await discover_active_sessions(bot)
    bot.active_sessions.update(discovered)

    print(f"Discovered {len(discovered)} active sessions from filesystem")

    # Start periodic refresh
    refresh_loop.start()
```

### 4. Periodic Refresh Loop

```python
from discord.ext import tasks

@tasks.loop(seconds=30)
async def refresh_loop():
    """Periodically refresh active sessions from filesystem."""
    try:
        discovered = await discover_active_sessions(bot)

        # Add new sessions
        for issue_num, session in discovered.items():
            if issue_num not in bot.active_sessions:
                bot.active_sessions[issue_num] = session
                logger.info(f"Discovered new session: #{issue_num}")

        # Remove completed sessions (worktree deleted)
        for issue_num in list(bot.active_sessions.keys()):
            if issue_num not in discovered:
                logger.info(f"Session completed: #{issue_num}")
                del bot.active_sessions[issue_num]

        # Update existing sessions
        for issue_num in discovered:
            if issue_num in bot.active_sessions:
                bot.active_sessions[issue_num] = discovered[issue_num]

    except Exception as e:
        logger.error(f"Refresh loop error: {e}")

@refresh_loop.before_loop
async def before_refresh():
    await bot.wait_until_ready()
```

## Implementation Plan

### Phase 1: Core Discovery
1. Create `parse_session_log()` function in `jarden.py`
2. Create `discover_active_sessions()` function
3. Add unit tests for parsing logic

### Phase 2: Startup Integration
1. Call `discover_active_sessions()` in `on_ready()`
2. Populate `bot.active_sessions` with discovered sessions
3. Log discovery results

### Phase 3: Periodic Refresh
1. Implement `refresh_loop` task with 30-second interval
2. Handle new sessions, completed sessions, and updates
3. Add error handling and logging

### Phase 4: Testing
1. Test with manually-started worktree
2. Verify `/finish` command works across terminal/Discord boundary
3. Verify dashboard shows correct state after discovery
4. Test refresh loop detects new/completed issues

## Acceptance Criteria

- [ ] Bot discovers active worktrees on startup
- [ ] `bot.active_sessions` populated from filesystem
- [ ] Dashboard shows manually-started issues
- [ ] `/finish` command works for terminal-started issues
- [ ] Periodic refresh (30s) detects new issues
- [ ] Refresh detects completed/removed issues
- [ ] Session state synced from `session-log.xml`
- [ ] Parser handles missing/malformed XML gracefully
- [ ] Logging shows discovery and refresh activity

## Files Modified

- `integrations/discord-bot/jarden.py`
  - Add `parse_session_log()`
  - Add `discover_active_sessions()`
  - Update `on_ready()` to call discovery
  - Add `refresh_loop` task

## Testing Strategy

**Manual Test**:
```bash
# Terminal
cd ~/.claude
/issue 159  # Start new issue in terminal

# Discord
/jarden status  # Should show issue #159
/finish 159     # Should work (currently fails)
```

**Unit Tests** (optional):
```python
def test_parse_session_log():
    # Test valid XML
    # Test missing fields
    # Test malformed XML

def test_discover_active_sessions():
    # Test with mock worktrees
    # Test empty worktrees directory
    # Test mixed manual/discord sessions
```

## Benefits

1. **Seamless handoff**: Start in terminal, finish in Discord (or vice versa)
2. **Accurate state**: Bot always reflects filesystem truth
3. **Resilient**: Works across bot restarts
4. **No breaking changes**: Existing Discord-started sessions still work

## Edge Cases

1. **Malformed XML**: Parser returns None, session ignored with warning
2. **Missing worktree**: Refresh loop removes from active_sessions
3. **Concurrent updates**: Filesystem scan may catch mid-update state - acceptable
4. **Permission errors**: Log error, continue with other worktrees

## Future Enhancements

- [ ] Cache parsed sessions to reduce filesystem reads
- [ ] Notify Discord channel when new issues detected
- [ ] Show discovery status in `/jarden status` output
- [ ] Support filtering by phase in status display

## Dependencies

- Python `xml.etree.ElementTree` (stdlib)
- `pathlib.Path` (stdlib)
- `discord.ext.tasks` (existing dependency)

## Risks

- **Performance**: Scanning filesystem every 30s - mitigated by glob pattern efficiency
- **Race conditions**: Reading XML during writes - mitigated by XML being atomic file writes
- **Stale data**: 30s lag between changes and bot awareness - acceptable for current use case

## References

- Issue #158: https://github.com/cybermelons/claude-code-repo/issues/158
- Session log schema: `.orchestration/schemas/session-log.xsd`
- Discord bot: `integrations/discord-bot/jarden.py`
