# Claude Agent SDK: Slash Commands

## Slash Commands Overview

### Key Characteristics
- **Special commands starting with "/"**
- **Control Claude Code sessions**
- **Can be built-in or custom-defined**
- **Configurable through markdown files**

## Discovering Available Commands

Developers can retrieve available slash commands during session initialization:

```typescript
for await (const message of query({
  prompt: "Hello Claude",
  options: { maxTurns: 1 }
})) {
  if (message.type === "system" && message.subtype === "init") {
    console.log("Available slash commands:", message.slash_commands);
  }
}
```

## Built-in Commands

1. `/compact` - Reduces conversation history size
2. `/clear` - Starts a fresh conversation

## Custom Command Creation

### File Locations
- **Project commands:** `.claude/commands/`
- **Personal commands:** `~/.claude/commands/`

### Basic Command Example
Create `.claude/commands/refactor.md`:
```markdown
Refactor the selected code to improve readability and maintainability.
Focus on clean code principles and best practices.
```

### Advanced Command with Frontmatter
```markdown
---
allowed-tools: Read, Grep, Glob
description: Run security vulnerability scan
model: claude-3-5-sonnet-20241022
---

Analyze the codebase for security vulnerabilities including:
- SQL injection risks
- XSS vulnerabilities
- Exposed credentials
- Insecure configurations
```

## Advanced Features
- **Support for arguments** using placeholders
- **Bash command execution**
- **File references**
- **Namespacing** for organization

## Usage in SDK

```typescript
for await (const message of query({
  prompt: "/refactor src/auth/login.ts",
  options: { maxTurns: 3 }
})) {
  if (message.type === "assistant") {
    console.log("Refactoring suggestions:", message.message);
  }
}
```

The slash commands system provides a flexible, extensible way to control and enhance Claude Code sessions.

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/slash-commands
- Retrieved: 2025-09-30