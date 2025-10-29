# Specification: Issue #143 - Jarden: Always display persistent status (even when idle)

## Overview

Add a persistent pinned status message to the Jarden Discord bot that displays the global state of all orchestration sessions. The message should be visible at all times (even when idle) and update automatically every 30 seconds.

## Problem Statement

Currently, Jarden only shows status messages when an issue is actively running. When no issues are in progress, the channel has no status indicator, making it unclear whether the bot is operational or what its current state is.

## Success Criteria

1. Bot creates or finds a persistent status message on startup
2. Status message is pinned to the configured channel
3. Message displays "No issues in progress" when idle
4. Message displays list of active issues with phase and progress when running
5. Background task updates message every 30 seconds
6. Message updates immediately after any session state change
7. Message shows last update timestamp in human-readable format

## Functional Requirements

### FR1: Persistent Status Message on Startup

**Behavior:**
- On `on_ready()` event, bot searches for existing pinned status message
- Searches pinned messages for message authored by bot containing "Jarden Status"
- If found, reuses existing message
- If not found, creates new message and pins it
- Stores reference in `self.global_status_message`

**Implementation:**
```python
async def on_ready(self):
    """Bot initialization complete."""
    logger.info(f'{self.user} has connected to Discord!')

    # Find or create persistent status message
    allowed_channel_id = int(os.getenv('ALLOWED_CHANNEL_ID', '0'))
    if allowed_channel_id:
        channel = self.get_channel(allowed_channel_id)
        if channel:
            await self.init_global_status(channel)

    # Start background update task
    self.loop.create_task(self.update_global_status_loop())
```

### FR2: Global Status Message Initialization

**Behavior:**
- Search pinned messages for existing bot status message
- Pattern: Message authored by bot with "Jarden Status" in content
- If found: Store reference and update content
- If not found: Create new message with initial content and pin it

**Implementation:**
```python
async def init_global_status(self, channel: discord.TextChannel):
    """Initialize or find persistent global status message."""
    try:
        # Check pinned messages for existing status
        pins = await channel.pins()
        status_msg = None

        for msg in pins:
            if msg.author == self.user and 'Jarden Status' in msg.content:
                status_msg = msg
                break

        # Create if not exists
        if not status_msg:
            status_msg = await channel.send(self.format_global_status())
            await status_msg.pin()
            logger.info('Created new persistent status message')
        else:
            logger.info('Found existing persistent status message')

        self.global_status_message = status_msg

        # Perform initial update
        await self.update_global_status()

    except Exception as e:
        logger.exception('Error initializing global status message')
```

### FR3: Background Update Loop

**Behavior:**
- Runs continuously in background
- Updates every 30 seconds
- Catches exceptions to prevent crash
- Logs update completion

**Implementation:**
```python
async def update_global_status_loop(self):
    """Background task to update global status every 30 seconds."""
    await self.wait_until_ready()  # Wait for bot to be ready

    while not self.is_closed():
        try:
            await asyncio.sleep(30)
            await self.update_global_status()
        except Exception as e:
            logger.exception('Error in global status update loop')
```

### FR4: Global Status Update Method

**Behavior:**
- Checks if global status message exists
- Generates formatted status content
- Edits message with new content
- Logs update

**Implementation:**
```python
async def update_global_status(self):
    """Update the persistent global status message."""
    if not hasattr(self, 'global_status_message') or self.global_status_message is None:
        return

    try:
        content = self.format_global_status()
        await self.global_status_message.edit(content=content)
        logger.debug('Updated global status message')
    except Exception as e:
        logger.exception('Error updating global status message')
```

### FR5: Status Message Formatting

**Idle State Format:**
```
🤖 Jarden Status

No issues in progress

React 🎯 on an issue message to start orchestration
Last Updated: Just now
```

**Active State Format:**
```
🤖 Jarden Status

Active Issues:
• Issue #107: Auto-detect (⚡ Execute - 3/5 tasks)
• Issue #119: Discord bot (✅ Validate - Running)

React to issue message to control
Last Updated: Just now
```

**Implementation:**
```python
def format_global_status(self) -> str:
    """Format global status message content."""
    now = datetime.now()

    if not self.active_sessions:
        return f"""🤖 Jarden Status

No issues in progress

React 🎯 on an issue message to start orchestration
Last Updated: Just now"""

    # Format active issues
    issue_lines = []
    for issue_num, session in sorted(self.active_sessions.items()):
        phase_emoji = self.PHASE_EMOJIS.get(session.current_phase, '❓')
        state_emoji = self.STATUS_EMOJI.get(session.claude_state, '❓')

        # Get title (short form)
        title = session.issue_title
        if title and ':' in title:
            # Extract just the description part
            title = title.split(':', 1)[1].strip()
            # Truncate if too long
            if len(title) > 40:
                title = title[:37] + '...'
        else:
            title = f"Issue #{issue_num}"

        # Add task progress if available
        completed, total = session.task_progress
        progress = f" - {completed}/{total} tasks" if total > 0 else ""

        issue_lines.append(
            f"• Issue #{issue_num}: {title} ({phase_emoji} {session.current_phase.title()}{progress})"
        )

    # Limit to 5 issues
    if len(issue_lines) > 5:
        shown = issue_lines[:5]
        shown.append(f"• + {len(issue_lines) - 5} more issues...")
        issue_lines = shown

    issues_text = '\n'.join(issue_lines)

    return f"""🤖 Jarden Status

Active Issues:
{issues_text}

React to issue message to control
Last Updated: Just now"""
```

### FR6: Trigger Updates on State Changes

**Behavior:**
- Call `update_global_status()` after any session state change
- Integration points:
  - After `update_status()` completes
  - After `start_orchestration()` creates session
  - After `stop_orchestration()` removes session
  - After `respond_to_claude()` changes state

**Implementation:**
Add calls to `await self.update_global_status()` after:
- `start_orchestration()` - after creating session
- `stop_orchestration()` - after removing session
- `update_status()` - after updating session
- End of orchestration runs (cleanup)

## Non-Functional Requirements

### NFR1: Performance
- Background update loop should not block other bot operations
- Message edits should be rate-limited by Discord API naturally
- No additional API calls beyond periodic updates

### NFR2: Reliability
- Bot should handle missing permissions gracefully
- Exception in update loop should not crash bot
- Missing global status message should not break other functionality

### NFR3: Maintainability
- Status formatting logic separated into dedicated method
- Clear logging at key points
- Consistent with existing bot patterns

## Technical Design

### New Attributes
- `self.global_status_message: Optional[discord.Message]` - Reference to persistent status message

### New Methods
1. `init_global_status(channel)` - Initialize or find persistent message
2. `update_global_status_loop()` - Background task for 30s updates
3. `update_global_status()` - Update message content
4. `format_global_status()` - Generate status message content

### Modified Methods
- `on_ready()` - Add initialization and background task launch
- `start_orchestration()` - Add global status update call
- `stop_orchestration()` - Add global status update call
- `update_status()` - Add global status update call

### Control Flow
```
Bot Startup
  └─> on_ready()
       ├─> init_global_status(channel)
       │    ├─> Search pinned messages
       │    ├─> Create if missing, reuse if found
       │    └─> Perform initial update
       └─> Start update_global_status_loop()
            └─> Every 30s: update_global_status()

State Changes
  └─> Any session modification
       └─> update_global_status()
            └─> Edit global_status_message
```

## Test Plan

### Manual Testing

1. **Test: Bot Startup (No Existing Message)**
   - Stop bot if running
   - Delete any existing "Jarden Status" messages
   - Start bot
   - VERIFY: New status message created and pinned
   - VERIFY: Message shows "No issues in progress"

2. **Test: Bot Startup (Existing Message)**
   - Keep existing "Jarden Status" message pinned
   - Restart bot
   - VERIFY: Bot reuses existing message (no duplicate created)
   - VERIFY: Message updates with current state

3. **Test: Idle State Display**
   - Ensure no active sessions
   - VERIFY: Message shows "No issues in progress"
   - VERIFY: Message shows "React 🎯 on an issue message to start"

4. **Test: Single Active Issue**
   - Start orchestration on issue #143
   - VERIFY: Message updates to show active issue
   - VERIFY: Shows issue number, title, phase, and progress
   - VERIFY: Format matches specification

5. **Test: Multiple Active Issues**
   - Start orchestration on 3 different issues
   - VERIFY: All 3 issues shown in list
   - VERIFY: Each shows correct phase and progress

6. **Test: Background Updates**
   - Start issue orchestration
   - Wait 30 seconds
   - VERIFY: Timestamp updates
   - VERIFY: State reflects any changes

7. **Test: State Change Updates**
   - Start issue orchestration
   - Wait for phase transition
   - VERIFY: Global status updates immediately (not waiting for 30s)
   - VERIFY: Phase emoji and progress update

8. **Test: Session Completion**
   - Complete an issue orchestration
   - VERIFY: Issue removed from active list
   - VERIFY: If last issue, shows "No issues in progress"

## Edge Cases

1. **Missing Permissions**: Bot cannot pin messages
   - SOLUTION: Log error, continue without pinning
   - Status message still created and updated

2. **Channel Not Found**: ALLOWED_CHANNEL_ID invalid
   - SOLUTION: Skip global status initialization
   - Log warning, continue bot operation

3. **Message Deleted**: User deletes pinned status message
   - SOLUTION: Next update_global_status() will fail gracefully
   - Manual restart will recreate message

4. **Many Active Issues**: More than 5 issues running
   - SOLUTION: Show first 5, add "... + N more" line

## Migration Plan

1. Deploy updated bot.py to production
2. Restart bot
3. Bot will auto-create persistent status message
4. Verify message displays correctly
5. Monitor logs for any exceptions

## Files Modified

- `/Users/cybermelon/.claude/discord-bot/bot.py`
  - Add `global_status_message` attribute
  - Modify `on_ready()` to initialize persistent message
  - Add `init_global_status()` method
  - Add `update_global_status_loop()` method
  - Add `update_global_status()` method
  - Add `format_global_status()` method
  - Add update calls in state change locations

## Acceptance Criteria

- [ ] Bot creates persistent status message on startup
- [ ] Message is pinned to configured channel
- [ ] Idle state shows "No issues in progress"
- [ ] Active state shows list of issues with phase and progress
- [ ] Background task updates message every 30 seconds
- [ ] State changes trigger immediate updates
- [ ] Last update timestamp displayed
- [ ] Multiple issues (up to 5) display correctly
- [ ] Bot reuses existing message on restart (no duplicates)
- [ ] Exception handling prevents crashes

## Notes

- This builds on existing session tracking from Issue #138
- Reuses existing emoji mappings and formatting helpers
- No breaking changes to existing functionality
- Purely additive feature

## References

- Issue #143: https://github.com/cybermelons/claude-code-repo/issues/143
- Issue #138: Per-issue status tracking (foundation)
- Discord.py documentation: Message pinning and editing
