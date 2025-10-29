# Building Agents with the Claude Agent SDK

**Source**: https://www.anthropic.com/engineering/building-agents-with-the-claude-agent-sdk

## Overview
The Claude Agent SDK is a toolset that helps developers build powerful AI agents by giving Claude access to a computer where it can write files, run commands, and iterate on tasks.

## Core Agent Loop
The SDK operates on a fundamental feedback loop:
1. **Gather context**
2. **Take action**
3. **Verify work**
4. **Repeat**

## Key Features and Capabilities

### Gathering Context
- **Agentic search** through file systems
- **Semantic search** capabilities
- **Subagents** for parallel processing
- **Context compaction** to manage long conversations

### Taking Action
- **Custom tools** for primary agent actions
- **Bash and scripting** capabilities
- **Code generation**
- **Model Context Protocol (MCP)** for external service integrations

### Verifying Work
- **Defining clear rules**
- **Visual feedback**
- **Using language models as judges**

## Example Agent Types
- Finance agents
- Personal assistant agents
- Customer support agents
- Deep research agents

## Best Practices
- Design tools carefully
- Test agent performance
- Iterate and improve based on failures
- Build representative test sets

## Technical Architecture
The SDK enables developers to create flexible, autonomous agents that can perform complex tasks across various domains by providing a structured approach to agent development.

## Key Takeaways
- The SDK provides a systematic approach to building AI agents
- Focus on the core loop of context, action, and verification
- Custom tools and external integrations expand agent capabilities
- Testing and iteration are crucial for agent performance