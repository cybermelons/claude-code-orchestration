# Automation Layers Architecture

## Overview

Our automation system consists of three distinct layers, each with specific responsibilities and composition patterns. These layers work together to create a flexible, maintainable automation ecosystem.

```
┌─────────────────────────────────────────────────────────────────┐
│                     AUTOMATION LAYERS HIERARCHY                  │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Layer 3: AGENTS (Strategic)                                    │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ • Autonomous decision-making                            │    │
│  │ • Multi-step workflows                                  │    │
│  │ • Context-aware execution                               │    │
│  │ • Can spawn other agents                                │    │
│  └──────────────────────┬──────────────────────────────────┘    │
│                          │ Composes                              │
│                          ▼                                       │
│  Layer 2: SLASH COMMANDS (Tactical)                             │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ • User-triggered workflows                              │    │
│  │ • Orchestrates scripts and agents                       │    │
│  │ • Validates preconditions                               │    │
│  │ • Manages state transitions                             │    │
│  └──────────────────────┬──────────────────────────────────┘    │
│                          │ Calls                                 │
│                          ▼                                       │
│  Layer 1: SCRIPTS (Operational)                                 │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ • Single-purpose utilities                              │    │
│  │ • Stateless execution                                   │    │
│  │ • Direct system operations                              │    │
│  │ • Pure functions / side effects                         │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## Layer Definitions

### Layer 1: Scripts (Operational Layer)
**Purpose**: Direct system operations and utilities

**Characteristics**:
- **Stateless**: No memory between invocations
- **Deterministic**: Same input → same output
- **Atomic**: Complete single operation
- **Fast**: Minimal overhead, direct execution

**Location**: `~/.claude/scripts/`

**Examples**:
```bash
# compute-state.py - Calculate current state from files
# session-helpers.sh - Extract session information
# pre-pr-creation.sh - Validate compaction status
```

**When to Use Scripts**:
- File system operations
- Data transformations
- System checks and validations
- Git operations
- Simple calculations

### Layer 2: Slash Commands (Tactical Layer)
**Purpose**: User-triggered workflows that coordinate operations

**Characteristics**:
- **Workflow orchestration**: Sequences multiple operations
- **State management**: Tracks workflow progress
- **User interaction**: Presents options, gathers input
- **Precondition validation**: Ensures safe execution

**Location**: `~/.claude/commands/`

**Examples**:
```markdown
# /issue - Initialize issue orchestration
# /spec - Create/review specifications
# /compact - Prepare changeset and extract learning
# /merge - Orchestrate PR creation and merging
```

**When to Use Slash Commands**:
- Multi-step user workflows
- Operations requiring confirmation
- State transitions in workflows
- Coordinating between scripts and agents

### Layer 3: Agents (Strategic Layer)
**Purpose**: Autonomous task execution with decision-making

**Characteristics**:
- **Autonomous**: Makes decisions based on context
- **Multi-step**: Executes complex sequences
- **Context-aware**: Adapts to current state
- **Composable**: Can spawn other agents

**Location**: `~/.claude/agents/`

**Examples**:
```markdown
# spec-agent - Autonomously creates specifications
# implement-agent - Codes and tests features
# compact-agent - Extracts organizational learning
# merge-agent - Handles PR lifecycle
```

**When to Use Agents**:
- Tasks requiring judgment
- Complex multi-step operations
- Parallel task execution
- Adaptive workflows

## Composition Patterns

### Pattern 1: Command → Script
```
/compact (command)
    ├── compute-state.py (script)
    ├── extract-learning.sh (script)
    └── update-history.sh (script)
```

### Pattern 2: Command → Agent
```
/issue 60 (command)
    └── Task: spawn orchestrator
         ├── Task: spec-agent
         ├── Task: implement-agent
         └── Task: compact-agent
```

### Pattern 3: Agent → Script
```
compact-agent
    ├── compute-state.py (script)
    ├── session-helpers.sh (script)
    └── git operations (direct bash)
```

### Pattern 4: Agent → Agent
```
orchestrator (agent)
    ├── spec-agent (agent)
    ├── implement-agent (agent)
    └── compact-agent (agent)
```

## Communication Between Layers

### Upward Communication (Script → Command → Agent)
- **Return codes**: 0 = success, non-zero = failure
- **Output**: Structured data (JSON/XML) or plain text
- **Side effects**: File system changes, git commits

### Downward Communication (Agent → Command → Script)
- **Parameters**: Command-line arguments
- **Environment**: Variables for configuration
- **Files**: Shared state via filesystem

### Lateral Communication (Within Layer)
- **Scripts**: Via files or pipes
- **Commands**: Via slash command invocation
- **Agents**: Via Task tool spawning

## Best Practices

### Script Design
1. **Single Responsibility**: One script, one purpose
2. **Exit Codes**: Always return meaningful codes
3. **Idempotent**: Safe to run multiple times
4. **Validation**: Check inputs before operations

### Command Design
1. **User Feedback**: Clear progress indicators
2. **Preconditions**: Validate before executing
3. **Rollback**: Plan for failure scenarios
4. **Documentation**: Clear help text

### Agent Design
1. **Bounded Context**: Clear scope of responsibility
2. **State Tracking**: Know where you are in workflow
3. **Error Recovery**: Graceful degradation
4. **Completion Criteria**: Clear success conditions

## Example: Issue Orchestration

```
User Input: "merge"
     │
     ▼
CLAUDE.md Lookup (Configuration)
     │
     ▼
/merge (Slash Command)
     │
     ├── pre-pr-creation.sh (Script: validation)
     │
     ▼
merge-agent (Agent)
     │
     ├── compute-state.py (Script: check compaction)
     ├── gh pr create (Direct command)
     └── gh pr merge (Direct command)
```

## Anti-Patterns to Avoid

### ❌ Script Doing Too Much
```bash
# BAD: Script trying to be a workflow
complete-issue.sh  # Does spec, implement, compact, merge
```

### ❌ Command Without Validation
```markdown
# BAD: Command directly executing without checks
/merge → immediate gh pr merge
```

### ❌ Agent Without Boundaries
```markdown
# BAD: Agent doing everything
super-agent.md  # Handles all phases, all decisions
```

## Composition Rules

1. **Scripts** are composed by **Commands** and **Agents**
2. **Commands** can spawn **Agents** via Task tool
3. **Agents** can spawn other **Agents** via Task tool
4. **Scripts** NEVER spawn agents (no AI context)
5. **Commands** are user-facing entry points
6. **Agents** are autonomous executors

## Testing Strategy

### Script Testing
- Unit tests for pure functions
- Integration tests for system operations
- Mock external dependencies

### Command Testing
- Scenario testing with different states
- User interaction simulation
- Error condition handling

### Agent Testing
- Behavioral testing via orchestration
- Context variation testing
- Decision path validation

## Migration Path

When functionality needs to move between layers:

### Script → Command
When a script needs:
- User interaction
- Multiple steps
- State management

### Command → Agent
When a command needs:
- Autonomous decisions
- Parallel execution
- Complex adaptation

### Agent → Command
When an agent becomes:
- Too deterministic
- User-driven only
- Simple workflow

## Summary

This layered architecture provides:
- **Clear Responsibilities**: Each layer has distinct purpose
- **Composability**: Layers can be combined effectively
- **Maintainability**: Changes isolated to appropriate layer
- **Scalability**: New functionality fits clear patterns
- **Testability**: Each layer tested appropriately

The key is choosing the right layer for each piece of functionality and composing them effectively to create powerful, maintainable automation workflows.