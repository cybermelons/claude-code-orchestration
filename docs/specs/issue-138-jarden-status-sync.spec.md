# Specification: Jarden Status Message Sync

**Issue**: #138
**Status**: Finalized
**Created**: 2025-10-23

## Overview

Enhance Jarden Discord bot to maintain persistent status messages that synchronize with issue orchestration state from `session-log.xml`. This provides real-time visibility into Claude orchestration progress with context-aware reaction controls.

## Problem Statement

Current limitations:
1. No persistent status visibility
2. Users can't see current phase (discussion/execute/validate/compact/complete)
3. No progress indication within phases
4. Limited understanding of available actions at current state

## Solution

### Core Components

#### 1. StatusMessage Class Enhancement
Extend existing `ClaudeSession` dataclass to track persistent status message:

```python
@dataclass
class ClaudeSession:
    """Tracks active Claude orchestration session."""
    issue_num: int
    process: Optional[subprocess.Popen] = None
    status_message: Optional[discord.Message] = None  # Already exists
    worktree_path: Path = None
    current_phase: str = "unknown"  # Already exists
    task_progress: Tuple[int, int] = (0, 0)  # (completed, total)
    last_update: Optional[datetime] = None
    claude_state: str = "unknown"  # running/waiting/paused/stopped/completed
```

#### 2. Phase Emoji Mapping
Add constant for phase-specific emojis:

```python
PHASE_EMOJIS = {
    'discussion': '💬',
    'execute': '⚡',
    'validate': '✅',
    'compact': '📦',
    'complete': '🎉',
    'unknown': '❓',
}
```

#### 3. Status Message Format

```
📊 Issue #138: Jarden Status Message Sync

Phase: ⚡ Execute (3/5 tasks complete)
Status: 🔄 Running
Last Update: 2 minutes ago

React to control:
🎯 Resume | ⏸️ Pause | 🛑 Stop | 🔄 Refresh
```

### Implementation Details

#### Method: `update_status(session: ClaudeSession, channel: discord.TextChannel)`

**Purpose**: Read session-log.xml and update Discord status message

**Logic**:
1. Parse `session-log.xml` from `worktree_path/.context/session-log.xml`
2. Extract:
   - Current phase from `<phase status="in_progress">`
   - Task progress from `<tasks>` section (count completed vs total)
   - Last action timestamp
   - Blocking actions if any
3. Update `session.current_phase`, `session.task_progress`, `session.last_update`
4. Call `format_status_message()` to generate text
5. Edit `session.status_message` with new content
6. Call `sync_reactions()` to update available reactions

**Error Handling**:
- If session-log.xml doesn't exist: Show "Not initialized" status
- If parse fails: Log error, show "State unknown"
- If no in_progress phase: Check for completed phases

#### Method: `sync_reactions(session: ClaudeSession, message: discord.Message)`

**Purpose**: Add/remove reactions based on current state context

**Logic**:
1. Get current message reactions
2. Define context-aware reaction set:
   - Always available: 🛑 Stop, 🔄 Refresh
   - If `session.process is None`: Add 🎯 Resume
   - If `session.process is not None`: Add ⏸️ Pause
   - If blocking on approval question: Add ✅ Yes, ❌ No
3. Remove reactions not in context set
4. Add missing reactions from context set

**Example Context Rules**:
```python
def get_context_reactions(session: ClaudeSession) -> List[str]:
    """Determine which reactions should be available."""
    reactions = ['🛑', '🔄']  # Always available

    if session.process is None:
        reactions.append('🎯')  # Can start/resume
    else:
        reactions.append('⏸️')  # Can pause

    # Check if waiting for user input (from session state)
    if session.claude_state == 'waiting':
        reactions.extend(['✅', '❌'])

    return reactions
```

#### Method: `format_status_message(session: ClaudeSession) -> str`

**Purpose**: Generate formatted status message text

**Logic**:
```python
def format_status_message(session: ClaudeSession) -> str:
    """Format status message with phase, progress, and controls."""
    phase_emoji = PHASE_EMOJIS.get(session.current_phase, '❓')
    state_emoji = STATUS_EMOJI.get(session.claude_state, '❓')

    completed, total = session.task_progress
    progress = f"({completed}/{total} tasks)" if total > 0 else ""

    time_ago = format_time_ago(session.last_update) if session.last_update else "Unknown"

    return f"""📊 Issue #{session.issue_num}: [Title from session-log.xml]

Phase: {phase_emoji} {session.current_phase.title()} {progress}
Status: {state_emoji} {session.claude_state.title()}
Last Update: {time_ago}

React to control:
[Context-aware reactions list]
"""
```

#### Reaction Handler: 🔄 Refresh

Add to `REACTION_MAP`:
```python
REACTION_MAP = {
    '🎯': 'start',
    '✅': 'yes',
    '❌': 'no',
    '⏸️': 'pause',
    '🛑': 'stop',
    '🔄': 'refresh',  # NEW
}
```

Handler in `on_reaction_add()`:
```python
elif action == 'refresh':
    await self.refresh_status(issue_num, reaction.message.channel)
```

New method:
```python
async def refresh_status(self, issue_num: int, channel: discord.TextChannel):
    """Manual refresh of status from session-log.xml."""
    if issue_num not in self.active_sessions:
        await channel.send(f"⚠️ No active session for issue #{issue_num}")
        return

    session = self.active_sessions[issue_num]
    await self.update_status(session, channel)
    logger.info(f"Status refreshed for issue #{issue_num}")
```

### Integration Points

#### Update Triggers

Call `update_status()` after:
1. Starting orchestration (`start_orchestration()`)
2. Claude process completes (`run_claude_orchestration()`)
3. User responds to question (`respond_to_claude()`)
4. Stop/pause actions (`stop_orchestration()`, `pause_orchestration()`)
5. Manual refresh reaction (🔄)

Example integration in `start_orchestration()`:
```python
async def start_orchestration(self, channel: discord.TextChannel, issue_num: int):
    # ... existing code ...

    session = ClaudeSession(issue_num=issue_num)
    self.active_sessions[issue_num] = session

    # Create initial status message
    status_msg = await channel.send("🔄 Initializing...")
    session.status_message = status_msg

    # Read state and update status
    await self.update_status(session, channel)

    # Sync reactions based on current state
    await self.sync_reactions(session, status_msg)

    # ... continue with orchestration ...
```

### XML Parsing Examples

#### Extract Current Phase
```python
tree = ET.parse(session_log_path)
root = tree.getroot()

phase_elem = root.find('.//phase[@status="in_progress"]')
current_phase = phase_elem.get('name', 'unknown') if phase_elem else 'unknown'
```

#### Extract Task Progress
```python
tasks = root.findall('.//tasks/task')
completed = sum(1 for t in tasks if t.get('status') == 'completed')
total = len(tasks)
```

#### Extract Last Action
```python
actions = root.findall('.//actions/action')
if actions:
    last_action = actions[-1]
    timestamp = last_action.get('timestamp')
    last_update = datetime.fromisoformat(timestamp) if timestamp else None
```

#### Extract Blocking Actions
```python
blocking = root.find('.//state/blocking_actions')
if blocking:
    actions = [a.text for a in blocking.findall('action')]
    # Show in status or adjust reactions accordingly
```

## Acceptance Criteria

### Functional Requirements
- [ ] Status message persists throughout orchestration lifecycle
- [ ] Message updates reflect session-log.xml state accurately
- [ ] Phase emojis display correctly (💬/⚡/✅/📦/🎉)
- [ ] Task progress shows (completed/total) when available
- [ ] Context-aware reactions appear/disappear based on state
- [ ] 🔄 Refresh reaction manually updates from session-log.xml
- [ ] Status shows time since last update
- [ ] Status indicates Claude state (running/waiting/paused/stopped)

### Edge Cases
- [ ] Handle missing session-log.xml gracefully
- [ ] Handle malformed XML with error logging
- [ ] Show appropriate message when no phase is in_progress
- [ ] Handle sessions without tasks (progress = 0/0 or omitted)
- [ ] Reaction sync doesn't remove user reactions on shared messages

### Non-Functional Requirements
- [ ] Status updates complete within 1 second
- [ ] XML parsing errors logged but don't crash bot
- [ ] Reaction management doesn't exceed Discord rate limits
- [ ] Status message edits use Discord's edit API (not delete/recreate)

## Implementation Plan

### Phase 1: Core Status Update
1. Add `PHASE_EMOJIS` constant
2. Implement `update_status()` method with XML parsing
3. Implement `format_status_message()` helper
4. Add `format_time_ago()` utility
5. Update `ClaudeSession` dataclass fields

### Phase 2: Reaction Management
1. Implement `sync_reactions()` method
2. Add `get_context_reactions()` helper
3. Add 🔄 to `REACTION_MAP`
4. Implement `refresh_status()` handler

### Phase 3: Integration
1. Add `update_status()` calls to existing lifecycle methods
2. Add `sync_reactions()` calls after status updates
3. Test with real orchestration flow
4. Handle edge cases (missing XML, parse errors)

## Testing Strategy

### Unit Tests
- XML parsing with various session-log.xml structures
- Status message formatting with different phase/progress states
- Context reaction logic for different session states

### Integration Tests
1. Start orchestration → verify initial status message
2. Progress through phases → verify status updates
3. React with 🔄 → verify manual refresh works
4. Stop/pause → verify reactions update correctly
5. Missing session-log.xml → verify graceful degradation

### Manual Testing
1. Create test issue
2. Start orchestration via Discord reaction
3. Observe status message throughout lifecycle
4. Test all reaction controls
5. Verify refresh works after manual session-log.xml edits

## File Modifications

### `/Users/cybermelon/.claude/discord-bot/bot.py`

**Additions**:
- `PHASE_EMOJIS` constant (after `STATUS_EMOJI`)
- Update `ClaudeSession` dataclass (add fields)
- `update_status()` method (async)
- `format_status_message()` method
- `format_time_ago()` utility method
- `sync_reactions()` method (async)
- `get_context_reactions()` helper
- `refresh_status()` method (async)
- Add 🔄 to `REACTION_MAP`

**Modifications**:
- `start_orchestration()`: Call `update_status()` after creating session
- `run_claude_orchestration()`: Call `update_status()` after completion
- `continue_claude_session()`: Call `update_status()` after completion
- `stop_orchestration()`: Call `update_status()` before stopping
- `pause_orchestration()`: Call `update_status()` before pausing
- `on_reaction_add()`: Add handler for 'refresh' action

**Imports**:
- Add `from datetime import datetime, timedelta`

## Dependencies

- Existing: `xml.etree.ElementTree` (already imported)
- Existing: `discord.py` (already used)
- Existing: `asyncio` (already used)
- New: `datetime` module (standard library)

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| XML parsing errors crash bot | Wrap in try/except, log errors, show fallback status |
| Discord rate limits on reactions | Track rate limit usage, batch reaction changes |
| session-log.xml not found | Check existence first, show "Not initialized" status |
| Concurrent status updates | Use asyncio locks if needed (likely not required) |
| Status message deleted by user | Check message existence before edit, recreate if needed |

## Open Questions

None - specification is complete and ready for implementation.

## References

- Issue #138: https://github.com/cybermelons/claude-code-repo/issues/138
- Discord.py Reactions: https://discordpy.readthedocs.io/en/stable/api.html#discord.Message.add_reaction
- session-log.xml Schema: Defined in orchestration system
