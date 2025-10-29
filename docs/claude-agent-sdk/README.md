# Claude Agent SDK Documentation

## Overview

Complete documentation for the Claude Agent SDK, scraped from https://docs.claude.com/en/api/agent-sdk/

## Documentation Files

### Core Concepts
- [**Overview**](overview.md) - SDK capabilities and key strengths
- [**TypeScript SDK**](typescript.md) - TypeScript implementation guide
- [**Python SDK**](python.md) - Python implementation guide

### Interaction Modes
- [**Streaming vs Single Mode**](streaming-vs-single-mode.md) - Comparison of interaction patterns

### Configuration & Security
- [**Permissions**](permissions.md) - Permission control mechanisms and best practices
- [**Sessions**](sessions.md) - Session management, resumption, and forking
- [**Modifying System Prompts**](modifying-system-prompts.md) - Four methods for customizing behavior

### Advanced Features
- [**Custom Tools**](custom-tools.md) - Creating and integrating specialized functions
- [**Subagents**](subagents.md) - Agent coordination and orchestration patterns
- [**Slash Commands**](slash-commands.md) - Command creation and usage patterns

### Monitoring & Management
- [**Cost Tracking**](cost-tracking.md) - Usage monitoring and billing insights
- [**Todo Tracking**](todo-tracking.md) - Task management and progress tracking

### Analysis
- [**Orchestration Analysis**](orchestration-analysis.md) - How SDK can improve current orchestration system

## Key SDK Advantages for Orchestration

1. **Type-Safe Agent Definitions** - Formal schemas vs ad-hoc prompts
2. **Reliable State Management** - Built-in session handling vs XML parsing
3. **Deterministic Tool Control** - Programmatic validation vs permission-based restrictions
4. **Structured Error Handling** - Built-in pattern learning vs manual extraction
5. **Agent Coordination Primitives** - Native orchestration vs hook-based coordination

## Implementation Recommendations

### Phase 1: Hybrid Approach
- Keep existing shell-based orchestration
- Migrate critical components to SDK (spec-validator, task-decomposer)
- Add SDK-based error pattern learning

### Phase 2: Core Migration
- Replace session-log.xml parsing with SDK session management
- Implement agent pipeline for deterministic phase transitions
- Add SDK-based state validation and recovery

### Phase 3: Full Integration
- Complete migration to SDK-based orchestration
- Advanced features: agent clustering, load balancing
- Production monitoring and reliability improvements

## Benefits

- **Deterministic behavior** through type safety
- **Improved reliability** through built-in error handling
- **Better testing** through agent isolation
- **Reduced complexity** in orchestration logic
- **Production-ready infrastructure** for scaling

## Retrieved

All documentation retrieved on 2025-09-30 from official Claude docs.