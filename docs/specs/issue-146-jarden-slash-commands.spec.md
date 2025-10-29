# Specification: Jarden Slash Commands + Interactive UI

**Issue**: #146
**Status**: Finalized
**Created**: 2025-10-23
**Repository**: cybermelons/discord-bot

## Overview

Transform Jarden from an emoji-reaction-based bot to a professional Discord bot with slash commands, interactive buttons, and a full dashboard interface. This enables better discoverability, user control, and multi-issue management.

## Problem Statement

Current Jarden implementation has significant UX issues:

1. **Not Discoverable**: Emoji reactions aren't visible to new users - no way to know what reactions do what
2. **No User Control**: Status updates are always-on, causing notification spam
3. **Text Message Pollution**: Reacting to any text triggers orchestration
4. **Single Issue Focus**: Interface assumes one issue at a time
5. **No Settings**: Cannot configure update frequency, notifications, or display preferences
6. **Not Professional**: Emoji reactions feel like a hack, not a real Discord bot

## Success Criteria

### Must Have
- [ ] Slash commands registered and functional (`/jarden` command group)
- [ ] Dashboard with toggle (`/jarden status on/off`)
- [ ] Multi-issue display showing all active orchestrations
- [ ] Interactive buttons for per-issue controls (approve, deny, pause, stop, refresh)
- [ ] Settings persistence to `.context/jarden-config.json`
- [ ] Backward compatibility: Emoji reactions still work during migration
- [ ] All existing functionality preserved (start, stop, pause, refresh, approve/deny)

### Should Have
- [ ] Settings modal for configuration (update frequency, notifications, display options)
- [ ] Context-aware buttons (only show valid actions per issue state)
- [ ] Compact display mode option
- [ ] Help command (`/jarden help`)

### Nice to Have
- [ ] Slash command autocomplete with descriptions
- [ ] Issue search/filter in dashboard
- [ ] Custom emoji support for statuses

## Architecture

### Component Overview

```
ClaudeOrchestrationBot
├── CommandTree (slash commands)
│   ├── /jarden status [on|off]
│   ├── /jarden start <issue>
│   ├── /jarden stop <issue>
│   ├── /jarden pause <issue>
│   ├── /jarden resume <issue>
│   ├── /jarden list
│   ├── /jarden refresh
│   └── /jarden help
│
├── MultiIssueView (Discord UI View)
│   ├── Per-issue button rows
│   │   ├── Approve button
│   │   ├── Deny button
│   │   ├── Pause button
│   │   ├── Stop button
│   │   └── Refresh button
│   └── Global controls row
│       ├── Start New Issue button
│       ├── Disable Status button
│       └── Settings button
│
├── SettingsModal (Discord UI Modal)
│   ├── Update frequency dropdown
│   ├── Notification checkboxes
│   └── Display options checkboxes
│
├── DashboardState (Configuration)
│   ├── enabled: bool
│   ├── update_frequency: int
│   ├── message_id: int
│   ├── notifications: dict
│   └── display: dict
│
└── Existing Components (unchanged)
    ├── ClaudeSession
    ├── on_reaction_add (deprecated but functional)
    └── orchestration loops
```

### Data Models

#### DashboardState

```python
@dataclass
class DashboardState:
    """Persistent configuration for dashboard."""
    enabled: bool = False
    update_frequency: int = 30  # seconds
    dashboard_message_id: Optional[int] = None
    channel_id: Optional[int] = None

    # Settings
    notifications: dict = field(default_factory=lambda: {
        'phase_transitions': True,
        'approval_requests': True,
        'task_completions': False,
        'errors_only': False
    })

    display: dict = field(default_factory=lambda: {
        'show_progress': True,
        'show_timestamps': True,
        'compact_mode': False,
        'max_issues_shown': 5
    })

    @classmethod
    def load(cls, path: Path) -> 'DashboardState':
        """Load from JSON file."""
        if path.exists():
            with open(path, 'r') as f:
                data = json.load(f)
                return cls(**data)
        return cls()

    def save(self, path: Path):
        """Save to JSON file."""
        path.parent.mkdir(parents=True, exist_ok=True)
        with open(path, 'w') as f:
            json.dump(asdict(self), f, indent=2)
```

#### MultiIssueView

```python
class MultiIssueView(discord.ui.View):
    """Interactive UI for managing multiple issues."""

    def __init__(self, bot: ClaudeOrchestrationBot, sessions: Dict[int, ClaudeSession]):
        super().__init__(timeout=None)  # Persistent view
        self.bot = bot
        self.sessions = sessions

        # Build dynamic UI based on sessions
        self._build_issue_controls()
        self._build_global_controls()

    def _build_issue_controls(self):
        """Add button rows for each active issue."""
        for issue_num, session in sorted(self.sessions.items()):
            # Context-aware buttons
            if session.claude_state == 'waiting':
                self.add_item(ApproveButton(issue_num))
                self.add_item(DenyButton(issue_num))

            if session.process is not None:
                self.add_item(PauseButton(issue_num))
            else:
                self.add_item(ResumeButton(issue_num))

            self.add_item(StopButton(issue_num))
            self.add_item(RefreshButton(issue_num))

    def _build_global_controls(self):
        """Add global control buttons."""
        self.add_item(StartNewIssueButton())
        self.add_item(DisableStatusButton())
        self.add_item(SettingsButton())
```

### Slash Commands Specification

#### `/jarden status [on|off]`

**Purpose**: Enable or disable persistent dashboard with automatic updates

**Parameters**:
- `action`: Choice["on", "off"]

**Behavior**:
- `on`:
  - Create/update persistent dashboard message
  - Start background update loop
  - Save state to `.context/jarden-config.json`
  - Pin dashboard message
- `off`:
  - Stop background updates
  - Optionally delete dashboard message
  - Save state

**Response**:
```
✅ Dashboard enabled! Updates every 30 seconds.
Use /jarden settings to configure update frequency.
```

#### `/jarden start <issue>`

**Purpose**: Start orchestration for a specific issue

**Parameters**:
- `issue`: Integer (required)

**Behavior**:
- Check if issue already running
- Create ClaudeSession
- Add to active_sessions
- Spawn Claude orchestration task
- Update dashboard if enabled

**Response**:
```
🎯 Starting orchestration for issue #146
Spawning Claude in headless mode...
```

#### `/jarden stop <issue>`

**Purpose**: Stop orchestration for a specific issue

**Parameters**:
- `issue`: Integer (required)

**Behavior**:
- Find running task
- Cancel asyncio task (graceful cleanup)
- Kill Claude process
- Preserve state in session-log.xml
- Update dashboard

**Response**:
```
🛑 Stopped issue #146. State preserved in session-log.xml.
Use /jarden resume 146 to continue later.
```

#### `/jarden pause <issue>`

**Purpose**: Gracefully pause orchestration

**Parameters**:
- `issue`: Integer (required)

**Behavior**:
- Same as stop but with different messaging
- Mark as "paused" in state

**Response**:
```
⏸️ Paused issue #146. React 🎯 or use /jarden resume 146 to continue.
```

#### `/jarden resume <issue>`

**Purpose**: Resume a paused/stopped orchestration

**Parameters**:
- `issue`: Integer (required)

**Behavior**:
- Check if session exists
- Restart orchestration task with --continue flag
- Update dashboard

**Response**:
```
▶️ Resuming issue #146 from saved state...
```

#### `/jarden list`

**Purpose**: Show all active orchestrations

**Behavior**:
- List all active_sessions with current state
- Show phase, status, task progress
- Provide issue numbers for other commands

**Response**:
```
📊 Active Orchestrations (3):

#146: Jarden slash commands
├─ Phase: ⚡ Execute (3/5 tasks)
├─ Status: 🔄 Running
└─ Last update: 30 seconds ago

#119: Discord bot orchestration
├─ Phase: ✅ Validate
├─ Status: ⏳ Waiting for approval
└─ Last update: 1 minute ago

#107: Auto-detect current issue
├─ Phase: 💬 Discussion
├─ Status: ⏸️ Paused
└─ Last update: 5 minutes ago
```

#### `/jarden refresh`

**Purpose**: Force immediate dashboard refresh

**Behavior**:
- Re-read all session-log.xml files
- Update dashboard content
- Sync button state

**Response**:
```
🔄 Dashboard refreshed!
```

#### `/jarden help`

**Purpose**: Show command help

**Response**:
```
🤖 Jarden Command Reference

**Status Control:**
/jarden status on     - Enable dashboard with auto-updates
/jarden status off    - Disable dashboard

**Issue Management:**
/jarden start <issue> - Start orchestration
/jarden stop <issue>  - Stop orchestration (saves state)
/jarden pause <issue> - Pause orchestration
/jarden resume <issue> - Resume from saved state
/jarden list          - Show all active issues
/jarden refresh       - Force dashboard update

**Configuration:**
Click [⚙️ Settings] button in dashboard for options

For more info: https://github.com/cybermelons/discord-bot/wiki
```

### Dashboard Display Format

#### Multi-Issue Dashboard (Enabled)

```
🤖 Jarden Orchestration Dashboard

Status Updates: 🟢 Enabled (every 30s)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Active Issues (3):

📊 Issue #146: Jarden slash commands
├─ Phase: ⚡ Execute (3/5 tasks)
├─ Status: 🔄 Running
├─ Updated: 30 seconds ago
└─ [✅ Approve] [❌ Deny] [⏸️ Pause] [🛑 Stop] [🔄 Refresh]

📊 Issue #119: Discord bot orchestration
├─ Phase: ✅ Validate
├─ Status: ⏳ Waiting for approval
├─ Updated: 1 minute ago
└─ [✅ Approve] [❌ Deny] [⏸️ Pause] [🛑 Stop] [🔄 Refresh]

📊 Issue #107: Auto-detect current issue
├─ Phase: 💬 Discussion
├─ Status: ⏸️ Paused
├─ Updated: 5 minutes ago
└─ [▶️ Resume] [🛑 Stop] [🔄 Refresh]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
[➕ Start Issue] [🔴 Disable Status] [⚙️ Settings]
Last Updated: Just now
```

**Button Behavior**:
- Per-issue buttons operate on specific issue
- Global buttons affect entire dashboard
- Buttons update message in-place (ephemeral responses for actions)

#### Compact Mode

```
🤖 Jarden Dashboard | 🟢 Enabled

#146: Execute (3/5) • Running • 30s
[✅] [❌] [⏸️] [🛑] [🔄]

#119: Validate • Waiting • 1m
[✅] [❌] [⏸️] [🛑] [🔄]

#107: Discussion • Paused • 5m
[▶️] [🛑] [🔄]

[➕] [🔴] [⚙️] | Updated: Just now
```

#### Empty Dashboard

```
🤖 Jarden Orchestration Dashboard

Status Updates: 🟢 Enabled

No issues in progress

[➕ Start Issue] [🔴 Disable Status] [⚙️ Settings]
Last Updated: Just now
```

#### Dashboard Disabled

```
🤖 Jarden Status

Status Updates: 🔴 Disabled

Use /jarden status on to enable dashboard
Or use /jarden start <issue> to begin orchestration
```

### Settings Modal

When user clicks **[⚙️ Settings]** button:

```python
class SettingsModal(discord.ui.Modal, title='Jarden Settings'):
    """Configuration modal for dashboard settings."""

    update_freq = discord.ui.TextInput(
        label='Update Frequency (seconds)',
        placeholder='30',
        default='30',
        min_length=1,
        max_length=3
    )

    # Checkboxes via Select
    notifications = discord.ui.Select(
        placeholder='Notification Preferences',
        options=[
            discord.SelectOption(label='Phase transitions', value='phase_transitions'),
            discord.SelectOption(label='Approval requests', value='approval_requests'),
            discord.SelectOption(label='Task completions', value='task_completions'),
            discord.SelectOption(label='Errors only', value='errors_only')
        ],
        min_values=0,
        max_values=4
    )

    display_options = discord.ui.Select(
        placeholder='Display Options',
        options=[
            discord.SelectOption(label='Show task progress', value='show_progress'),
            discord.SelectOption(label='Show timestamps', value='show_timestamps'),
            discord.SelectOption(label='Compact mode', value='compact_mode')
        ],
        min_values=0,
        max_values=3
    )

    async def on_submit(self, interaction: discord.Interaction):
        # Save settings to DashboardState
        # Update dashboard immediately
        await interaction.response.send_message('✅ Settings saved!', ephemeral=True)
```

**Modal Display**:
```
⚙️ Jarden Settings

Update Frequency (seconds)
[ 30                    ]

Notification Preferences
☑ Phase transitions
☑ Approval requests
☐ Task completions
☐ Errors only

Display Options
☑ Show task progress
☑ Show timestamps
☐ Compact mode

[Save] [Cancel]
```

## Implementation Plan

### Phase 1: Slash Command Infrastructure

**Files Modified**: `discord-bot/bot.py`

**Changes**:
1. Add `discord.app_commands.CommandTree` to bot initialization
2. Create `/jarden` command group
3. Implement basic command handlers (status, start, stop, list, help)
4. Sync commands with Discord API on bot startup

**Code Structure**:
```python
class ClaudeOrchestrationBot(commands.Bot):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.tree = app_commands.CommandTree(self)
        # ... existing init

    async def setup_hook(self):
        """Called when bot is starting up."""
        await self.tree.sync()
        logger.info('Slash commands synced')

@bot.tree.command(name="jarden")
@app_commands.describe(
    action="Action to perform",
    issue="Issue number (optional)"
)
async def jarden_command(
    interaction: discord.Interaction,
    action: str,
    issue: Optional[int] = None
):
    # Route to appropriate handler
    pass
```

### Phase 2: Dashboard State Management

**Files Modified**: `discord-bot/bot.py`

**Changes**:
1. Add `DashboardState` dataclass
2. Implement `.context/jarden-config.json` persistence
3. Load state on bot startup
4. Add `/jarden status on/off` functionality

**State File Location**: `/Users/cybermelon/.claude/.context/jarden-config.json`

**State File Format**:
```json
{
  "enabled": true,
  "update_frequency": 30,
  "dashboard_message_id": 1234567890,
  "channel_id": 9876543210,
  "notifications": {
    "phase_transitions": true,
    "approval_requests": true,
    "task_completions": false,
    "errors_only": false
  },
  "display": {
    "show_progress": true,
    "show_timestamps": true,
    "compact_mode": false,
    "max_issues_shown": 5
  }
}
```

### Phase 3: Interactive Button Interface

**Files Modified**: `discord-bot/bot.py`

**Changes**:
1. Create `MultiIssueView` class extending `discord.ui.View`
2. Create button classes:
   - `ApproveButton` (✅)
   - `DenyButton` (❌)
   - `PauseButton` (⏸️)
   - `ResumeButton` (▶️)
   - `StopButton` (🛑)
   - `RefreshButton` (🔄)
   - `StartNewIssueButton` (➕)
   - `DisableStatusButton` (🔴)
   - `SettingsButton` (⚙️)
3. Implement button callbacks
4. Make view persistent (timeout=None)

**Button Pattern**:
```python
class ApproveButton(discord.ui.Button):
    def __init__(self, issue_num: int):
        super().__init__(
            style=discord.ButtonStyle.success,
            label="Approve",
            emoji="✅",
            custom_id=f"approve_{issue_num}"
        )
        self.issue_num = issue_num

    async def callback(self, interaction: discord.Interaction):
        # Get bot instance from view
        bot = self.view.bot

        # Call existing respond_to_claude logic
        await bot.respond_to_claude(
            self.issue_num,
            'yes',
            interaction.channel
        )

        # Respond to interaction
        await interaction.response.send_message(
            f'✅ Approved action for issue #{self.issue_num}',
            ephemeral=True
        )

        # Update dashboard
        await bot.update_dashboard()
```

### Phase 4: Settings Modal

**Files Modified**: `discord-bot/bot.py`

**Changes**:
1. Create `SettingsModal` class extending `discord.ui.Modal`
2. Add form inputs for configuration
3. Implement on_submit handler
4. Wire to Settings button in MultiIssueView

### Phase 5: Message Formatting Updates

**Files Modified**: `discord-bot/bot.py`

**Changes**:
1. Update `format_global_status()` for multi-issue dashboard
2. Add `format_dashboard_with_buttons()` method
3. Implement compact mode formatting
4. Add context-aware button display logic

### Phase 6: Migration Path

**Files Modified**: `discord-bot/bot.py`

**Changes**:
1. Keep `on_reaction_add` handler functional
2. Add deprecation notice when emoji reactions used:
   ```
   ℹ️ Emoji reactions are deprecated. Use /jarden commands instead!
   Try /jarden help for the new interface.
   ```
3. Add flag to disable emoji handlers in future

## Testing Strategy

### Manual Testing Checklist

#### Slash Commands
- [ ] `/jarden status on` creates dashboard
- [ ] `/jarden status off` disables dashboard
- [ ] `/jarden start 146` starts orchestration
- [ ] `/jarden stop 146` stops orchestration
- [ ] `/jarden pause 146` pauses orchestration
- [ ] `/jarden resume 146` resumes from saved state
- [ ] `/jarden list` shows all active issues
- [ ] `/jarden refresh` updates dashboard
- [ ] `/jarden help` shows help text

#### Dashboard
- [ ] Dashboard appears when status enabled
- [ ] Dashboard updates every 30 seconds (default)
- [ ] Dashboard shows multiple issues correctly
- [ ] Dashboard shows correct phase emojis
- [ ] Dashboard shows task progress
- [ ] Dashboard shows time-ago timestamps
- [ ] Dashboard truncates long issue titles
- [ ] Dashboard limits to 5 issues (configurable)

#### Buttons
- [ ] Approve button sends 'yes' to Claude
- [ ] Deny button sends 'no' to Claude
- [ ] Pause button pauses orchestration
- [ ] Resume button resumes from saved state
- [ ] Stop button kills process and preserves state
- [ ] Refresh button updates status from session-log.xml
- [ ] Start New Issue button prompts for issue number
- [ ] Disable Status button disables dashboard
- [ ] Settings button opens modal

#### Settings
- [ ] Settings modal opens
- [ ] Update frequency changes take effect
- [ ] Notification preferences save to JSON
- [ ] Display options save to JSON
- [ ] Settings persist across bot restart

#### State Persistence
- [ ] `.context/jarden-config.json` created on first use
- [ ] Settings load correctly on bot startup
- [ ] Dashboard message ID persists
- [ ] Dashboard re-attaches to existing message on restart

#### Backward Compatibility
- [ ] Emoji reactions still work (with deprecation notice)
- [ ] Can mix emoji reactions and slash commands
- [ ] Existing session-log.xml format unchanged

### Edge Cases

- [ ] Multiple users clicking buttons simultaneously
- [ ] Dashboard disabled while updates in progress
- [ ] Bot restart while orchestrations running
- [ ] Invalid issue number in `/jarden start`
- [ ] Resume non-existent issue
- [ ] Stop already-stopped issue
- [ ] Dashboard with 0 active issues
- [ ] Dashboard with 10+ active issues
- [ ] Very long issue titles (truncation)
- [ ] Session-log.xml missing or corrupted
- [ ] Network interruption during update
- [ ] Discord API rate limits

## Migration Timeline

### Week 1: Slash Commands + Basic Dashboard
- Implement slash command infrastructure
- Add `/jarden status on/off`
- Create basic dashboard without buttons
- Test with single issue

### Week 2: Interactive Buttons
- Implement MultiIssueView
- Add all button types
- Wire buttons to existing logic
- Test with multiple issues

### Week 3: Settings + Polish
- Implement settings modal
- Add state persistence
- Polish message formatting
- Complete testing

### Week 4: Deprecation + Migration
- Add deprecation notices to emoji reactions
- Update documentation
- Monitor for issues
- Plan emoji reaction removal

## Files Changed

### Modified
- `discord-bot/bot.py` - All changes

### Created
- `.context/jarden-config.json` - Settings persistence (at runtime)

### Unchanged
- `discord-bot/.env` - No environment variable changes
- All orchestration scripts and agents - No changes to core workflow

## Acceptance Criteria

### Functional Requirements
1. All slash commands functional and registered
2. Dashboard displays correctly with 0, 1, and multiple issues
3. Buttons work for all operations (approve, deny, pause, stop, resume, refresh)
4. Settings modal saves configuration
5. State persists across bot restarts
6. Backward compatible with emoji reactions

### Non-Functional Requirements
1. Dashboard updates within 1 second of state change
2. Button clicks respond within 500ms
3. No more than 5 Discord API calls per dashboard update
4. Settings save within 100ms
5. Command response time < 1 second

### User Experience
1. Slash commands appear in autocomplete
2. Help text is clear and actionable
3. Error messages are user-friendly
4. Dashboard is readable on mobile
5. Buttons are clearly labeled

## Security Considerations

1. **Command Authorization**: Only respond in allowed channel (respect `ALLOWED_CHANNEL_ID`)
2. **State File Security**: `.context/jarden-config.json` should not contain secrets
3. **Input Validation**: Validate issue numbers, settings values
4. **Rate Limiting**: Respect Discord API rate limits on button clicks
5. **Error Handling**: Never expose internal errors to Discord users

## Performance Considerations

1. **Update Frequency**: Default 30s prevents API spam
2. **Batch Updates**: Update dashboard once per cycle, not per session
3. **Button State**: Only sync buttons when state changes
4. **Message Edits**: Prefer editing over creating new messages
5. **JSON Persistence**: Async file I/O to prevent blocking

## Rollback Plan

If critical issues found:
1. Disable slash commands via feature flag
2. Re-enable emoji reactions exclusively
3. Preserve state file for data recovery
4. Fix issues in separate branch
5. Re-deploy with fixes

## Documentation Updates

### User Documentation
- Update README.md with slash command reference
- Add GIF demos of dashboard usage
- Create troubleshooting guide

### Developer Documentation
- Document MultiIssueView architecture
- Add inline code comments for complex logic
- Update architecture diagrams

## Related Issues

- Issue #119 - Original Discord bot orchestration
- Issue #138 - Per-issue status tracking
- Issue #143 - Persistent status messages
- Issue #145 - Slash commands and buttons (combined with this)

## Notes

This is a major UX overhaul that transforms Jarden from a proof-of-concept into a production-ready Discord bot. The phased approach ensures backward compatibility while migrating to the new interface.

Key design decisions:
- **Slash commands first**: Modern Discord best practice
- **Buttons over reactions**: More discoverable and professional
- **State persistence**: Survives bot restarts
- **Backward compatibility**: Don't break existing users
- **Settings flexibility**: Power users can customize

## Approval

This specification is ready for implementation. No DEBATE markers remain.

**Finalized**: 2025-10-23
**Approved by**: issue-orchestrator (autonomous)
