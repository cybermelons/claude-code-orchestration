# Claude Code Settings Reference

**Source**: [Official Claude Code Settings Documentation](https://docs.claude.com/en/docs/claude-code/settings.md)

**Last Verified**: 2025-10-01

## Settings File Locations

### 1. User Settings (Global)
**Path**: `~/.claude/settings.json`
- Applies globally to all projects
- Personal global settings

### 2. Project Settings (Repository-level)

**Shared Settings** (checked into git):
**Path**: `.claude/settings.json`
- Team/project-wide configuration
- Committed to version control

**Local Settings** (gitignored):
**Path**: `.claude/settings.local.json`
- Personal project-specific overrides
- NOT committed to version control
- Takes precedence over shared project settings

### 3. Enterprise Managed Settings
- **macOS**: `/Library/Application Support/ClaudeCode/managed-settings.json`
- **Linux/WSL**: `/etc/claude-code/managed-settings.json`
- **Windows**: `C:\ProgramData\ClaudeCode\managed-settings.json`

## Settings Precedence (Highest to Lowest)

1. Enterprise managed policies (cannot be overridden)
2. Command line arguments
3. **Local project settings** (`.claude/settings.local.json`)
4. **Shared project settings** (`.claude/settings.json`)
5. **User settings** (`~/.claude/settings.json`)

## Merge Behavior

Settings are **merged**, with more specific settings overriding broader ones. This allows:
- Global defaults in user settings
- Team standards in shared project settings
- Personal customization in local project settings

## Related Documentation

- [IAM/Permissions](https://docs.claude.com/en/docs/claude-code/iam.md)
- [SDK Permissions](https://docs.claude.com/en/docs/claude-code/sdk/sdk-permissions.md)
- [IDE Integrations](https://docs.claude.com/en/docs/claude-code/ide-integrations.md)
- [Terminal Config](https://docs.claude.com/en/docs/claude-code/terminal-config.md)

## Verified Facts (Issue #27 Context)

✅ **User settings** at `~/.claude/settings.json` apply globally to all projects
✅ **Local project settings** at `.claude/settings.local.json` are gitignored
✅ Settings precedence: Local > Shared > User
⚠️ **Correction**: There are TWO project-level files (shared + local), not just local

## Current Implementation

We edited `/home/cybermelon/.claude/settings.json` (user/global settings) to add implementer agent permissions. These will apply to all orchestration sessions across all repositories.

For project-specific overrides, use `.claude/settings.local.json` in the repository.
