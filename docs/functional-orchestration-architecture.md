# Functional Orchestration Architecture (12-Factor Aligned)

## Core Principle: Issue → Changeset Function

```
f(Issue) = Changeset + Learning
```

Everything else is implementation detail. Our orchestration is a pure function with external state management.

## 12-Factor Agents Principles Applied

### 1. Single Responsibility
Each agent is a **pure function** that does ONE transformation:
```
spec-agent:      Issue → Specification
implement-agent: Specification → Implementation
compact-agent:   Implementation → Changeset + Learning
merge-agent:     Changeset → MergedPR
cleanup-agent:   MergedPR → CleanState
```

### 2. External State
Agents are **stateless** - all state lives externally:
```
.context/
├── session-log.xml          # Communication log
├── current-phase.txt         # Where we are
└── issue-state.json          # Issue metadata

.orchestration/
├── compaction-history.xml   # What's been compacted
└── error-patterns.xml        # Learned patterns
```

### 3. Micro-Task Execution
Agents execute **3-5 step micro-tasks**, not "complex multi-step workflows":
```
WRONG: implement-agent does 20 steps of coding
RIGHT: implement-agent spawns 5 micro-agents for each component
```

## Corrected Layer Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    FUNCTIONAL COMPOSITION                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Layer 3: ORCHESTRATORS (Composition)                           │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ • Compose agent functions                               │    │
│  │ • Manage pipeline flow                                  │    │
│  │ • Handle parallel execution                             │    │
│  │ • NO business logic - just coordination                 │    │
│  └──────────────────────┬──────────────────────────────────┘    │
│                          │ Spawns                                │
│                          ▼                                       │
│  Layer 2: AGENTS (Transformation)                               │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ • Pure functions: Input → Output                        │    │
│  │ • 3-5 step micro-tasks                                  │    │
│  │ • Single transformation                                 │    │
│  │ • Stateless execution                                   │    │
│  └──────────────────────┬──────────────────────────────────┘    │
│                          │ Uses                                  │
│                          ▼                                       │
│  Layer 1: PRIMITIVES (Operations)                               │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ • Scripts: Deterministic operations                     │    │
│  │ • Commands: User entry points                           │    │
│  │ • Hooks: Enforcement points                             │    │
│  │ • Pure system operations                                │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## The Real Architecture: Function Pipeline

```
Issue
  │
  ▼
[Specification Function]
  │
  ├──→ [Implementation Function]
  │           │
  │           ├──→ [Component A Function]
  │           ├──→ [Component B Function]  (parallel)
  │           └──→ [Component C Function]
  │
  ├──→ [Testing Function] (parallel)
  │
  ▼
[Compaction Function]
  │
  ▼
Changeset + Learning
```

## Why Agents Are NOT for "Complex Multi-Step Workflows"

### ❌ WRONG: Agent as Workflow Manager
```markdown
implement-agent:
1. Analyze codebase
2. Plan implementation
3. Write 10 components
4. Test everything
5. Fix bugs
6. Refactor
7. Document
```
This violates single responsibility and creates untestable monoliths.

### ✅ RIGHT: Agent as Pure Function
```markdown
implement-agent:
1. Read specification
2. Spawn component agents (parallel)
3. Collect results
4. Return implementation
```
Each component agent is also a pure function doing 3-5 steps.

## Parallel Execution Safety

Since agents are pure functions with external state:

```
                 Orchestrator
                      │
        ┌─────────────┼─────────────┐
        │             │             │
    [Agent A]    [Agent B]     [Agent C]
        │             │             │
    (writes to)   (writes to)  (writes to)
        │             │             │
    stateA.xml   stateB.xml    stateC.xml
        │             │             │
        └─────────────┼─────────────┘
                      ▼
                 [Merge State]
```

**Safe because:**
- Each agent writes to separate state files
- No shared mutable state
- Orchestrator merges results deterministically

## Slash Commands vs Agents

### Slash Commands: User Entry Points
```markdown
/issue 60    → Start orchestration for issue 60
/compact     → Trigger compaction manually
/merge       → Trigger merge when ready
```
These are **NOT workflows** - they're function triggers.

### Agents: Pure Transformations
```markdown
spec-agent(issue) → specification
compact-agent(session) → learning
merge-agent(changeset) → merged_pr
```
These are **NOT workflows** - they're functions.

## Scripts: System Operations
```bash
compute-state.py         # Read files → JSON state
pre-pr-creation.sh      # Check compaction → exit code
extract-patterns.py     # Session log → patterns
```
These are **deterministic operations**.

## The Complete Function

```python
def orchestrate_issue(issue_number: int) -> Changeset:
    """
    Pure function from Issue to Changeset.
    All side effects happen through external state.
    """
    # Each step is a pure function
    spec = spec_agent(issue_number)

    # Parallel execution of pure functions
    implementation = parallel([
        implement_agent(spec.component_a),
        implement_agent(spec.component_b),
        test_agent(spec.test_cases)
    ])

    # Compaction is mandatory (enforced by type system)
    changeset, learning = compact_agent(implementation)

    # Side effect: write learning to external state
    write_learning(learning)

    return changeset
```

## Safety Guarantees

### 1. Type Safety (Conceptual)
```
Issue → Spec → Implementation → Compaction → Changeset
```
Can't skip steps - each function requires output of previous.

### 2. Parallelism Safety
- Pure functions = no race conditions
- External state = explicit coordination
- Separate files = no conflicts

### 3. Failure Safety
- Any function fails = pipeline stops
- State preserved externally = can resume
- Idempotent operations = safe to retry

## Best Practices (12-Factor Aligned)

### ✅ DO
1. Keep agents as pure functions
2. Write state externally
3. Compose small functions
4. Execute in parallel when possible
5. Enforce mandatory steps through types

### ❌ DON'T
1. Put workflows inside agents
2. Share mutable state
3. Skip compaction
4. Create mega-agents
5. Mix concerns

## Summary

Our architecture is **NOT** about "complex multi-step workflows" in agents. It's about:

1. **Pure functions** that transform data
2. **External state** for coordination
3. **Parallel execution** for speed
4. **Mandatory compaction** for learning
5. **Type-safe pipeline** for correctness

The orchestration is just function composition:
```
orchestrate = compact ∘ implement ∘ specify
```

This is the safest architecture because:
- **Deterministic**: Same input → same output
- **Testable**: Each function tested independently
- **Parallelizable**: Pure functions don't conflict
- **Recoverable**: External state enables resume
- **Verifiable**: Can prove correctness