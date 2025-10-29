# Claude Agent SDK: Modifying System Prompts

## System Prompts Overview

A system prompt defines Claude's behavior, capabilities, and response style. By default, the SDK uses an empty system prompt for maximum flexibility.

## Four Methods of Modification

### 1. CLAUDE.md Files (Project-Level Instructions)
- **Located** in project directory or user home directory
- **Provides** persistent project context
- **Requires** explicitly configuring `settingSources`
- **Best for** team-shared coding standards and project conventions

**Example CLAUDE.md:**
```markdown
# Project Guidelines

## Code Style
- Use TypeScript strict mode
- Prefer functional components in React
```

### 2. Output Styles (Persistent Configurations)
- **Saved** markdown configurations
- **Can be reused** across sessions and projects
- **Activated** via CLI or settings
- **Ideal for** creating specialized assistants

### 3. `systemPrompt` with Append
- **Adds** custom instructions while preserving Claude Code's default functionality
- **Session-specific** modifications
- **Useful for** adding coding standards or formatting preferences

**Example:**
```typescript
systemPrompt: {
  type: "preset",
  preset: "claude_code",
  append: "Always include detailed docstrings and type hints"
}
```

### 4. Custom System Prompts
- **Complete replacement** of default system prompt
- **Maximum flexibility**
- **Loses** default tool instructions unless manually included
- **Best for** highly specialized, single-session tasks

## Best Practices

- **Use CLAUDE.md** for long-term, team-wide guidelines
- **Use output styles** for persistent behavior changes
- **Use append** for session-specific enhancements
- **Use custom prompts** for unique, one-off scenarios

**Recommendation:** Combine approaches for maximum adaptability and specificity.

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/modifying-system-prompts
- Retrieved: 2025-09-30