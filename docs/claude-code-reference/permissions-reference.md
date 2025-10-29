# Claude Code Permissions Reference

**Source**: [Official Claude Code IAM Documentation](https://docs.claude.com/en/docs/claude-code/iam.md)

**Last Verified**: 2025-10-01

## Permission System Overview

Claude Code uses a **tiered permission system** with three main levels:

1. **Read-only tools** - No approval needed
2. **Bash commands** - Requires approval
3. **File modifications** - Requires approval

## Permission Configuration

### Configuration Methods
- UI: `/permissions` command
- Settings files: `permissions.allow` array in settings.json

### Permission Rules

Rules support specific matching:
```json
{
  "permissions": {
    "allow": [
      "Bash(npm run build)",              // Exact command
      "Bash(git add:*)",                  // Prefix matching
      "Read(worktrees/**)",               // Path-based with gitignore-like patterns
      "Task(implement-agent:*)"           // Agent spawning
    ]
  }
}
```

### Permission Modes

- `default`: Prompt on first tool use
- `acceptEdits`: Auto-accept file edits
- `plan`: Analysis without modification (read-only)
- `bypassPermissions`: Skip all prompts (⚠️ use with caution)

## Spawned Agents & Task Tool

When orchestrator spawns agents via `Task(...)`, the spawned agent inherits permissions based on the allow list:

```json
"Task(implement-agent:*)"  // Allows spawning implementer
"Edit(worktrees/**)"       // Implementer can edit in worktrees
```

This enables **orchestrator-controlled delegation**: The orchestrator can spawn implementer agents that have edit permissions, without manual approval for each file operation.

## Path-Based Restrictions

Supports gitignore-like patterns for scoping permissions:
- `Read(worktrees/**)` - Read any file under worktrees/
- `Edit(worktrees/**)` - Edit any file under worktrees/
- `Write(worktrees/**)` - Create files under worktrees/

This confines implementer agents to isolated worktree directories, preventing accidental changes to main repository.

## Enterprise Policies

Enterprise managed settings take **highest precedence** and cannot be overridden by user/project settings.

**Locations**:
- macOS: `/Library/Application Support/ClaudeCode/managed-settings.json`
- Linux/WSL: `/etc/claude-code/managed-settings.json`
- Windows: `C:\ProgramData\ClaudeCode\managed-settings.json`

## Best Practices for Orchestration

### Orchestrator (Main Session)
```json
{
  "permissions": {
    "allow": [
      "SlashCommand(/issue-load)",
      "SlashCommand(/spec)",
      "Task(implement-agent:*)",
      "Task(task-decomposer:*)",
      "Bash(~/.claude/scripts/*)",
      "Bash(git add:*)",
      "Bash(git commit:*)"
    ]
  }
}
```

### Implementer Agents (Spawned)
Inherit these from orchestrator's allow list:
```json
"Read(worktrees/**)",
"Write(worktrees/**)",
"Edit(worktrees/**)",
"MultiEdit(worktrees/**)",
"Bash(git add:*)",
"Bash(git commit:*)"
```

Result: Orchestrator controls workflow, implementers execute changes without manual approval gates.

## Related Documentation

- [Settings Reference](./settings-reference.md)
- [SDK Permissions](https://docs.claude.com/en/docs/claude-code/sdk/sdk-permissions.md)

## Current Implementation (Issue #27)

We configured global user settings (`~/.claude/settings.json`) to allow:
- Spawning implementer agents via Task tool
- File operations within worktrees/** only
- Git operations for commits/pushes
- GitHub CLI operations

This enables orchestration workflow where implementer agents can work autonomously within issue-specific worktrees.
