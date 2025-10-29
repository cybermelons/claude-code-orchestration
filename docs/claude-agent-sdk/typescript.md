# Claude Agent SDK TypeScript Documentation

## Key SDK Capabilities
- Provides a flexible query-based interaction model for AI agents
- Supports streaming message generation
- Enables complex tool and permission management
- Allows programmatic agent and tool definition

## Core Functions

### 1. `query()`
Primary method for interacting with Claude:
- **Streams messages** as they arrive
- **Supports configuration** via `Options` object
- **Can handle both string and streaming input**

### 2. `tool()`
Creates type-safe Model Context Protocol (MCP) tool definitions:
- **Requires**: name, description, input schema, and handler function
- **Enables precise tool creation** with Zod schema validation

### 3. `createSdkMcpServer()`
Instantiates an in-process MCP server:
- **Configurable** with name, version, and tool definitions

## Unique Features

- **Granular permission control** through `PermissionMode`
- **Supports subagent creation** with specialized prompts
- **Flexible configuration** of filesystem settings
- **Comprehensive hook system** for event interception

## Example Workflow

```typescript
const result = query({
  prompt: "Analyze this code",
  options: {
    settingSources: ['project'],
    agents: { /* custom agent definitions */ },
    allowedTools: ['Read', 'Grep']
  }
});
```

## Summary

The SDK provides a powerful, type-safe approach to building AI-powered applications with fine-grained control over agent behavior.

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/typescript
- Retrieved: 2025-09-30