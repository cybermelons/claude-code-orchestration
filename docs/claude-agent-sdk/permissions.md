# Claude Agent SDK: Permissions

## Permission Control Mechanisms

1. **Permission Modes**
2. **canUseTool Callback**
3. **Hooks**
4. **Permission Rules** (settings.json)

## Permission Modes

- `default`: Standard permission checks
- `plan`: Read-only tool usage (not currently supported)
- `acceptEdits`: Automatically approve file edits
- `bypassPermissions`: Bypass all permission checks (use cautiously)

## Permission Flow Order

1. **PreToolUse Hook**
2. **Ask Rules**
3. **Deny Rules**
4. **Permission Mode Check**
5. **Allow Rules**
6. **canUseTool Callback**
7. **PostToolUse Hook**

## Key Configuration Example

```json
{
  "permissions": {
    "allow": ["Bash(npm run lint)"],
    "deny": ["Bash(curl:*)", "Read(.env)"],
    "ask": ["Bash(git push:*)"]
  }
}
```

## Best Practices

- **Start with `default` mode**
- **Use permission rules** for static policies
- **Implement hooks** for logging/auditing
- **Use `canUseTool`** for dynamic decisions
- **Layer multiple permission controls**

## Unique Features

- **Integrated bash command parsing**
- **Dynamic mode switching**
- **Granular tool usage control**
- **Supports read/write/execution permissions**

The SDK provides robust, flexible permission management for secure and controlled AI tool interactions.

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/permissions
- Retrieved: 2025-09-30