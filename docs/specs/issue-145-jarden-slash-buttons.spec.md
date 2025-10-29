# Issue #145: Jarden - Use Slash Commands and Buttons Instead of Text Messages

**Status**: Finalized
**Issue**: #145
**Type**: Enhancement - Discord Bot UX Improvement
**Priority**: High
**Related**: Issue #119 (headless Discord orchestration), #138 (per-issue status), #143 (global status)

## Problem Statement

Current Jarden Discord bot implementation creates channel spam and poor UX:
- Text messages like "Start issue #107" create chat noise
- Emoji reactions for controls are not discoverable
- Messages clutter the channel instead of updating in place
- Not mobile-friendly or professional-looking

## Objectives

Replace text-based interaction with Discord's native UI components:
1. **Slash Commands** - Discoverable, autocomplete-enabled commands
2. **Buttons** - Clear, labeled controls instead of emoji reactions
3. **Message Editing** - Update existing messages instead of creating new ones
4. **Professional UX** - Look like a real Discord bot

## Success Criteria

### Required
- [ ] All bot commands accessible via slash commands (no text message parsing)
- [ ] Status messages use Discord buttons instead of emoji reactions
- [ ] Status updates edit existing messages instead of posting new ones
- [ ] Slash commands registered with Discord and show in autocomplete
- [ ] Button interactions respond correctly (approve, deny, stop, pause, refresh)
- [ ] Backward compatibility: graceful degradation if old emoji reactions occur
- [ ] No functionality lost in migration

### Optional
- [ ] Modal dialogs for complex inputs
- [ ] Global status view with persistent buttons
- [ ] Context menus (right-click options)

## Design

### 1. Slash Commands

Replace all text message commands with Discord slash commands:

```python
# Command registration
@bot.tree.command(name="start", description="Start issue orchestration")
@app_commands.describe(issue_number="Issue number to orchestrate")
async def start_issue(interaction: discord.Interaction, issue_number: int):
    await interaction.response.defer()
    await start_orchestration(interaction.channel, issue_number)
    await interaction.followup.send(f"Started issue #{issue_number}", ephemeral=True)

@bot.tree.command(name="stop", description="Stop issue orchestration")
@app_commands.describe(issue_number="Issue number to stop")
async def stop_issue(interaction: discord.Interaction, issue_number: int):
    await interaction.response.defer()
    await stop_orchestration(issue_number, interaction.channel)
    await interaction.followup.send(f"Stopped issue #{issue_number}", ephemeral=True)

@bot.tree.command(name="status", description="Show orchestration status")
async def show_status(interaction: discord.Interaction):
    await interaction.response.defer()
    await update_global_status()
    await interaction.followup.send("Status refreshed", ephemeral=True)

@bot.tree.command(name="pause", description="Pause issue orchestration")
@app_commands.describe(issue_number="Issue number to pause")
async def pause_issue(interaction: discord.Interaction, issue_number: int):
    await interaction.response.defer()
    # Pause logic
    await interaction.followup.send(f"Paused issue #{issue_number}", ephemeral=True)

@bot.tree.command(name="resume", description="Resume issue orchestration")
@app_commands.describe(issue_number="Issue number to resume")
async def resume_issue(interaction: discord.Interaction, issue_number: int):
    await interaction.response.defer()
    # Resume logic
    await interaction.followup.send(f"Resumed issue #{issue_number}", ephemeral=True)

@bot.tree.command(name="refresh", description="Refresh issue status")
@app_commands.describe(issue_number="Issue number to refresh (optional)")
async def refresh_status(interaction: discord.Interaction, issue_number: Optional[int] = None):
    await interaction.response.defer()
    if issue_number:
        await update_status(sessions.get(issue_number))
    else:
        await update_global_status()
    await interaction.followup.send("Status refreshed", ephemeral=True)
```

### 2. Button Views

Replace emoji reactions with Discord UI buttons:

```python
from discord.ui import Button, View

class IssueControlView(View):
    """Control buttons for individual issue."""
    def __init__(self, issue_num: int):
        super().__init__(timeout=None)  # Persistent buttons
        self.issue_num = issue_num

    @discord.ui.button(label="✅ Approve", style=discord.ButtonStyle.success, custom_id="approve")
    async def approve_button(self, interaction: discord.Interaction, button: Button):
        await interaction.response.defer()
        await respond_to_claude(self.issue_num, 'yes', interaction.channel)
        await interaction.followup.send("Approved", ephemeral=True)

    @discord.ui.button(label="❌ Deny", style=discord.ButtonStyle.danger, custom_id="deny")
    async def deny_button(self, interaction: discord.Interaction, button: Button):
        await interaction.response.defer()
        await respond_to_claude(self.issue_num, 'no', interaction.channel)
        await interaction.followup.send("Denied", ephemeral=True)

    @discord.ui.button(label="⏸️ Pause", style=discord.ButtonStyle.secondary, custom_id="pause")
    async def pause_button(self, interaction: discord.Interaction, button: Button):
        await interaction.response.defer()
        # Pause logic
        await interaction.followup.send("Paused", ephemeral=True)

    @discord.ui.button(label="🛑 Stop", style=discord.ButtonStyle.secondary, custom_id="stop")
    async def stop_button(self, interaction: discord.Interaction, button: Button):
        await interaction.response.defer()
        await stop_orchestration(self.issue_num, interaction.channel)
        await interaction.followup.send("Stopped", ephemeral=True)

    @discord.ui.button(label="🔄 Refresh", style=discord.ButtonStyle.primary, custom_id="refresh")
    async def refresh_button(self, interaction: discord.Interaction, button: Button):
        await interaction.response.defer()
        session = bot.sessions.get(self.issue_num)
        if session:
            await update_status(session)
        await interaction.followup.send("Refreshed", ephemeral=True)


class GlobalStatusView(View):
    """Control buttons for global status."""
    def __init__(self):
        super().__init__(timeout=None)

    @discord.ui.button(label="🚀 Start Issue", style=discord.ButtonStyle.primary, custom_id="start_issue")
    async def start_issue_button(self, interaction: discord.Interaction, button: Button):
        # Show modal to enter issue number
        modal = IssueNumberModal()
        await interaction.response.send_modal(modal)

    @discord.ui.button(label="🔄 Refresh Status", style=discord.ButtonStyle.secondary, custom_id="refresh_status")
    async def refresh_button(self, interaction: discord.Interaction, button: Button):
        await interaction.response.defer()
        await update_global_status()
        await interaction.followup.send("Status refreshed", ephemeral=True)


class IssueNumberModal(discord.ui.Modal, title="Start Issue Orchestration"):
    """Modal dialog for entering issue number."""
    issue_number = discord.ui.TextInput(
        label="Issue Number",
        placeholder="Enter issue number (e.g., 107)",
        required=True,
        max_length=10
    )

    async def on_submit(self, interaction: discord.Interaction):
        await interaction.response.defer()
        try:
            issue_num = int(self.issue_number.value)
            await start_orchestration(interaction.channel, issue_num)
            await interaction.followup.send(f"Started issue #{issue_num}", ephemeral=True)
        except ValueError:
            await interaction.followup.send("Invalid issue number", ephemeral=True)
```

### 3. Message Editing Pattern

Replace new message creation with message editing:

```python
# OLD: Creates spam
async def update_status(session: ClaudeSession):
    await session.channel.send(f"Issue #{session.issue_num} updated")

# NEW: Edit existing message
async def update_status(session: ClaudeSession):
    if session.status_message:
        content = format_status_message(session)
        view = IssueControlView(session.issue_num)
        await session.status_message.edit(content=content, view=view)
    else:
        # Create initial message
        content = format_status_message(session)
        view = IssueControlView(session.issue_num)
        session.status_message = await session.channel.send(content, view=view)
```

### 4. Command Tree Setup

Add CommandTree to bot initialization:

```python
class ClaudeOrchestrationBot(commands.Bot):
    def __init__(self):
        super().__init__(command_prefix='!', intents=intents)
        self.tree = app_commands.CommandTree(self)

    async def setup_hook(self):
        # Sync commands with Discord
        await self.tree.sync()
        logger.info("Slash commands synced with Discord")
```

## Implementation Plan

### Phase 1: Add Slash Commands (Parallel to Existing)
1. Import `app_commands` from discord
2. Add `CommandTree` to `ClaudeOrchestrationBot.__init__`
3. Implement slash commands: `/start`, `/stop`, `/status`, `/pause`, `/resume`, `/refresh`
4. Add `setup_hook` to sync commands with Discord
5. Test slash commands work alongside existing text commands

### Phase 2: Add Button Views
1. Create `IssueControlView` class with buttons
2. Create `GlobalStatusView` class with buttons
3. Create `IssueNumberModal` for start issue dialog
4. Update `update_status()` to attach views to messages
5. Implement button callbacks to call existing functions

### Phase 3: Message Editing
1. Store `status_message` reference in `ClaudeSession`
2. Update `update_status()` to edit existing message instead of posting new
3. Update `update_global_status()` to edit dashboard message
4. Ensure views are reattached on every edit

### Phase 4: Deprecate Text Commands (Optional)
1. Add deprecation notice to text command responses
2. Keep both systems running for migration period
3. After 1 week, remove text command parsing (if desired)

### Phase 5: Remove Emoji Reactions
1. Remove emoji reaction handlers from `on_raw_reaction_add`
2. Add notice if old emoji reactions detected
3. Keep reaction map for reference/documentation

## Files to Modify

### `discord-bot/bot.py`
**Changes**:
- Import `app_commands` from discord (already imported)
- Add `CommandTree` to `ClaudeOrchestrationBot.__init__`
- Add `setup_hook()` method for command sync
- Create slash command handlers (`start`, `stop`, `status`, etc.)
- Create `IssueControlView`, `GlobalStatusView`, `IssueNumberModal` classes
- Update `update_status()` to use message editing
- Update `update_global_status()` to use message editing
- Store `status_message` reference in `ClaudeSession`
- Implement button callbacks
- (Optional) Deprecate or remove text command parsing
- (Optional) Deprecate or remove emoji reaction handlers

## Testing Plan

### Manual Testing
1. **Slash Commands**:
   - Type `/` in Discord and verify Jarden commands appear
   - Run `/start 107` and verify it starts orchestration
   - Run `/status` and verify status displays
   - Run `/stop 107` and verify it stops orchestration
   - Run `/pause 107` and `/resume 107`

2. **Buttons**:
   - Verify status message has visible buttons
   - Click "✅ Approve" and verify it responds to Claude
   - Click "❌ Deny" and verify it sends 'no'
   - Click "🛑 Stop" and verify orchestration stops
   - Click "🔄 Refresh" and verify message updates

3. **Message Editing**:
   - Start an issue and verify initial status message
   - Wait for status update and verify same message edits (no new message)
   - Verify buttons remain functional after edit

4. **Global Status**:
   - Verify global status message has "🚀 Start Issue" button
   - Click button and verify modal appears
   - Enter issue number and verify orchestration starts

### Edge Cases
- Button clicked on old/deleted session
- Multiple users clicking buttons simultaneously
- Discord rate limiting on message edits
- Bot restart with persistent button custom_ids

## Migration Strategy

### Option A: Hard Switch
- Deploy new version with slash commands only
- Announce change in Discord
- Remove text command parsing immediately

### Option B: Gradual Migration (Recommended)
- Deploy both systems simultaneously
- Add deprecation notice to text command responses
- Monitor usage for 1 week
- Remove text commands after migration complete

## Acceptance Criteria

### Must Have
- [ ] All slash commands implemented and functional
- [ ] All buttons work correctly (approve, deny, stop, pause, refresh)
- [ ] Status messages edit in place instead of posting new messages
- [ ] No regressions in existing functionality
- [ ] Commands sync with Discord successfully

### Should Have
- [ ] Modal dialog for starting issues via button
- [ ] Global status view with start button
- [ ] Graceful handling of old emoji reactions (notice/ignore)

### Nice to Have
- [ ] Context menu commands (right-click options)
- [ ] Rich embeds instead of plain text
- [ ] Autocomplete for issue numbers

## Open Questions

1. **Backward Compatibility**: Should we keep emoji reactions as fallback?
   - **Decision**: Add deprecation notice, keep for 1 week, then remove

2. **Slash Command Permissions**: Should commands be restricted to certain roles?
   - **Decision**: No restrictions initially, can add later if needed

3. **Global vs Guild Commands**: Should commands be global or per-server?
   - **Decision**: Guild-specific for faster updates during development

## References

- Discord.py Slash Commands: https://discordpy.readthedocs.io/en/stable/interactions/api.html
- Discord.py UI Components: https://discordpy.readthedocs.io/en/stable/interactions/api.html#discord.ui.View
- Issue #119: Headless Discord orchestration (foundation)
- Issue #138: Per-issue status messages (message structure)
- Issue #143: Global persistent status (dashboard)

## Non-Goals

- Voice channel integration
- Custom emoji/stickers
- Webhook integration
- Third-party service integration
- Advanced permission system
