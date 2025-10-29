# Claude Agent SDK: Subagents

## Subagents Overview

Subagents are specialized AI agents that can be orchestrated by a main agent, offering several key benefits:

## Key Benefits

### 1. Context Management
- **Each subagent maintains a separate context**
- **Prevents "information overload"** in the main conversation
- **Keeps interactions focused** on specific tasks

### 2. Parallelization
- **Multiple subagents can run concurrently**
- **Dramatically speeds up complex workflows**
- **Example:** Simultaneously running code review, security scanning, and test coverage checks

### 3. Specialized Capabilities
- **Tailored system prompts** with specific expertise
- **Unique constraints and knowledge domains**
- **Can be limited to specific tools** for controlled interactions

## Key Implementation Approaches

### A. Programmatic Definition (Recommended)

```typescript
query({
  prompt: "Review authentication module",
  options: {
    agents: {
      'code-reviewer': {
        description: 'Expert code review specialist',
        prompt: 'Analyze code for security and best practices',
        tools: ['Read', 'Grep', 'Glob'],
        model: 'sonnet'
      }
    }
  }
})
```

### B. Filesystem-Based Definition
- **Create markdown files** in `.claude/agents/` directories
- **Include YAML frontmatter** with agent configuration
- **Project-level and user-level** agent definitions supported

## Subagent Configuration Options

- `description`: When to use the agent
- `prompt`: Agent's system prompt
- `tools`: Allowed tool interactions
- `model`: Optional model override

## Automatic SDK Features

The SDK automatically:
- **Loads agents**
- **Matches tasks to appropriate agents**
- **Maintains isolated agent contexts**
- **Supports both automatic and explicit agent invocation**

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/subagents
- Retrieved: 2025-09-30