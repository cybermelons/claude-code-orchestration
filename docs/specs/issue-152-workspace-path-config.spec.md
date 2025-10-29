# Specification: Add Workspace Path Configuration to Discord Bot

**Issue**: #152
**Status**: Finalized
**Created**: 2025-10-23

## Overview

Enable configurable workspace directory for the Discord bot (Jarden) to support multi-project orchestration without code changes.

## Problem Statement

The Discord bot currently hardcodes worktree paths to `worktrees/issue-{issue_num}` with no ability to configure the base workspace directory. This prevents users from working on different projects/repos without manually editing code.

## Proposed Solution

Add a `workspace_path` configuration field that integrates with existing DashboardState persistence and UI.

## Technical Design

### 1. Data Model Changes

**File**: `discord-bot/bot.py`

#### DashboardState Class (lines 50-91)

Add new field:
```python
@dataclass
class DashboardState:
    enabled: bool = False
    update_frequency: int = 30
    dashboard_message_id: Optional[int] = None
    channel_id: Optional[int] = None
    workspace_path: str = str(Path.home() / '.claude')  # NEW FIELD

    notifications: dict = field(default_factory=lambda: {...})
    display: dict = field(default_factory=lambda: {...})
```

**Default Value**: `~/.claude` (expanded to absolute path)
**Persistence**: Saved to `~/.claude/.context/jarden-config.json`

#### ClaudeSession Class (lines 32-48)

Modify `__post_init__` to accept workspace path:
```python
def __post_init__(self):
    if self.worktree_path is None:
        # Use configured workspace_path from bot.dashboard_state
        base_path = Path(self.workspace_base) if hasattr(self, 'workspace_base') else Path('.')
        self.worktree_path = base_path / f"worktrees/issue-{self.issue_num}"
```

### 2. UI Integration

**File**: `discord-bot/bot.py`

#### SettingsModal Class (lines 1061-1099)

Add workspace path input field:
```python
class SettingsModal(discord.ui.Modal, title='Jarden Settings'):
    update_freq = discord.ui.TextInput(...)

    workspace_path = discord.ui.TextInput(
        label='Workspace Directory',
        placeholder='/Users/username/.claude',
        min_length=1,
        max_length=200,
        required=True
    )

    def __init__(self, bot: 'ClaudeOrchestrationBot'):
        super().__init__()
        self.bot = bot
        self.update_freq.default = str(bot.dashboard_state.update_frequency)
        self.workspace_path.default = bot.dashboard_state.workspace_path  # NEW
```

#### SettingsModal.on_submit (lines 1078-1098)

Add validation and saving:
```python
async def on_submit(self, interaction: discord.Interaction):
    try:
        # Validate update frequency
        new_freq = int(self.update_freq.value)
        if new_freq < 10 or new_freq > 300:
            await interaction.response.send_message(...)
            return

        # Validate workspace path (NEW)
        workspace = Path(self.workspace_path.value).expanduser().resolve()
        if not workspace.exists():
            await interaction.response.send_message(
                f'❌ Workspace directory does not exist: {workspace}',
                ephemeral=True
            )
            return

        if not workspace.is_dir():
            await interaction.response.send_message(
                f'❌ Workspace path is not a directory: {workspace}',
                ephemeral=True
            )
            return

        # Save settings
        self.bot.dashboard_state.update_frequency = new_freq
        self.bot.dashboard_state.workspace_path = str(workspace)
        self.bot.dashboard_state.save(self.bot.dashboard_config_path)

        await interaction.response.send_message(
            f'✅ Settings saved!\n'
            f'  - Update frequency: {new_freq}s\n'
            f'  - Workspace: {workspace}',
            ephemeral=True
        )
    except ValueError:
        await interaction.response.send_message(...)
```

### 3. Session Creation Integration

**File**: `discord-bot/bot.py`

#### start_orchestration Method (lines 501-527)

Pass workspace path to session:
```python
async def start_orchestration(self, channel: discord.TextChannel, issue_num: int):
    if issue_num in self.active_sessions:
        await channel.send(f"⚠️ Issue #{issue_num} already running")
        return

    logger.info(f'Starting orchestration for issue #{issue_num}')

    # Create session with workspace path
    session = ClaudeSession(issue_num=issue_num)
    session.workspace_base = self.dashboard_state.workspace_path  # NEW
    session.__post_init__()  # Recalculate worktree_path

    self.active_sessions[issue_num] = session
    ...
```

### 4. Path Validation

**Validation Rules**:
1. Path must exist
2. Path must be a directory
3. Path is converted to absolute path (using `.expanduser().resolve()`)
4. Show helpful error if invalid

**Optional Enhancement** (not required for MVP):
- Check if path is a git repository (`.git` directory exists)
- Warn if repository is on wrong branch

## Implementation Plan

### Phase 1: Data Model
- [ ] Add `workspace_path` field to DashboardState with default `~/.claude`
- [ ] Verify persistence in jarden-config.json
- [ ] Add `workspace_base` attribute to ClaudeSession
- [ ] Update `ClaudeSession.__post_init__` to use workspace_base

### Phase 2: UI Integration
- [ ] Add workspace_path TextInput to SettingsModal
- [ ] Pre-fill with current value from dashboard_state
- [ ] Implement path validation in on_submit
- [ ] Show workspace path in success message

### Phase 3: Session Integration
- [ ] Update start_orchestration to pass workspace_path to session
- [ ] Update run_claude_orchestration to use session.worktree_path with configured workspace
- [ ] Update continue_claude_session to use configured workspace

### Phase 4: Testing
- [ ] Test with default workspace (`~/.claude`)
- [ ] Test changing workspace to different directory
- [ ] Test with non-existent path (should show error)
- [ ] Test with file instead of directory (should show error)
- [ ] Test that settings persist across bot restarts
- [ ] Test that Claude processes spawn in correct worktree

## Acceptance Criteria

1. ✅ Settings modal displays workspace path field
2. ✅ Default workspace path is `~/.claude`
3. ✅ Workspace path validates existence before saving
4. ✅ Workspace path validates it's a directory before saving
5. ✅ Workspace path persists in `~/.claude/.context/jarden-config.json`
6. ✅ Claude sessions use configured workspace for worktree paths
7. ✅ Claude processes spawn with `cwd` set to configured worktree
8. ✅ Helpful error messages for invalid paths
9. ✅ Settings survive bot restart

## Files Modified

- `discord-bot/bot.py`:
  - DashboardState dataclass (add field)
  - ClaudeSession.__post_init__ (use workspace_base)
  - SettingsModal (add input field)
  - SettingsModal.on_submit (validate and save)
  - start_orchestration (pass workspace to session)

## Testing Scenarios

### Scenario 1: Default Workspace
```python
# Start bot fresh (no config)
# Settings should show: /Users/username/.claude
# Create session for issue #152
# Verify worktree path: /Users/username/.claude/worktrees/issue-152
```

### Scenario 2: Custom Workspace
```python
# Open Settings modal
# Set workspace: /Users/username/projects/my-repo
# Save settings
# Create session for issue #152
# Verify worktree path: /Users/username/projects/my-repo/worktrees/issue-152
```

### Scenario 3: Invalid Path
```python
# Open Settings modal
# Set workspace: /nonexistent/path
# Try to save
# Expect error: "❌ Workspace directory does not exist: /nonexistent/path"
```

### Scenario 4: Persistence
```python
# Set workspace: /custom/path
# Restart bot
# Verify settings show: /custom/path
# Verify new sessions use /custom/path/worktrees/issue-X
```

## Edge Cases

1. **Relative Paths**: Convert to absolute using `.expanduser().resolve()`
2. **Tilde Expansion**: Handle `~/path` correctly with `.expanduser()`
3. **Trailing Slashes**: Normalize with Path object
4. **Permissions**: User might not have write access (not validated in MVP, Claude will fail gracefully)
5. **Missing worktrees/ Subdirectory**: Git worktree commands will create it automatically

## Non-Goals (Out of Scope)

- Multi-workspace support (switching between multiple repos)
- Automatic git repository detection
- Workspace-specific configuration files
- Migration of existing sessions to new workspace

## Success Metrics

- Can configure workspace path via Discord UI
- Settings persist across bot restarts
- Claude processes spawn in correct workspace
- Clear error messages for invalid paths

## References

- Issue #152: https://github.com/cybermelons/claude-code-repo/issues/152
- Discord bot spec: `discord-bot/bot.py`
- Dashboard state config: `~/.claude/.context/jarden-config.json`
