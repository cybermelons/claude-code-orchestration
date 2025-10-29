# Claude Agentic Development Commands

## Overview
These commands implement an agentic development workflow where Claude acts as a persistent development agent with long-term memory through the `docs/prime/` directory.

## Command Quick Reference

### Core Workflow Commands

| Command | Purpose | When to Use |
|---------|---------|-------------|
| `/prime` or `/resume` | Load all prime context | Start of session, continue work |
| `/plan` | Iterative planning with user | After branch creation, before coding |
| `/implement` | Execute the approved plan | After plan approval |
| `/save` | Save current state to prime | At break points, before ending |

### Supporting Commands

| Command | Purpose | When to Use |
|---------|---------|-------------|
| `/discuss` | Explore without modifying | Analysis, planning, review |
| `/prompt-guide` | Access prompt engineering patterns | When writing prompts |

### Manual Error Pattern Capture

| Method | Purpose | When to Use |
|--------|---------|-------------|
| `session-helpers.sh log-error-pattern` | Direct pattern logging | During implementation when issues arise |
| `session-helpers.sh start-phase [phase]` | Phase transition with checkpoint | Moving between orchestration phases |
| `session-helpers.sh checkpoint-errors` | Standalone review | Ad-hoc pattern capture without phase change |
| Automatic validation capture | Spec divergence detection | During spec-sync validation process |

**Quick Examples:**
```bash
# Log implementation challenge
session-helpers.sh log-error-pattern \
  "Docker environment setup" \
  "Port 3000 already in use" \
  "Kill existing processes and add port detection" \
  "docker,port-conflict,environment"

# Phase transition with learning checkpoint
session-helpers.sh start-phase implementation
# [Interactive prompt for pattern capture]

# Standalone pattern review
session-helpers.sh checkpoint-errors
```

## Workflow Example

```bash
# 1. Start new feature
git checkout -b feature/user-auth

# 2. Load context (or start fresh)
/resume  # or /prime

# 3. Create plan iteratively  
/plan
# [Refine with user until approved]

# 4. Implement the plan
/implement
# [Work progresses with periodic saves]

# 5. Before ending session
/save

# 6. In new session
/resume
# [Continues exactly where left off]

# 7. Complete and create PR
gh pr create
gh pr merge --squash
```

## Key Concepts

### Prime Directory (`docs/prime/`)
Persistent context that survives:
- Session disconnections
- PR merges  
- Instance switches
- Time gaps

### Simplified Structure:
```
docs/prime/
├── working-plan.md         # Development plan with checkboxes (serves as log)
└── [other-context].md      # Any other files needed in context window
```

### Agentic Principles
1. **Context Persistence**: All understanding lives in prime
2. **Session Resilience**: Any instance can resume work
3. **Continuous Memory**: Knowledge accumulates
4. **Explicit Saves**: State preserved for handoffs

## Command Details

### Context Commands
- **`/prime` or `/resume`**: Loads all markdown files from `docs/prime/`
- **`/save`**: Updates prime docs with current state and progress

### Planning Commands
- **`/plan`**: Iteratively develops working-plan.md with user feedback
- **`/discuss`**: Explores ideas without making changes

### Implementation Commands  
- **`/implement`**: Executes plan tasks with progress tracking

### Utility Commands
- **`/prompt-guide`**: Access battle-tested prompt engineering patterns

## Benefits

1. **True Persistence**: Work continues seamlessly across sessions
2. **No Context Loss**: Full understanding preserved
3. **Simple Structure**: Just markdown files in prime directory
4. **Audit Trail**: Complete development history in prime
5. **Reduced Errors**: Consistent patterns maintained

## Best Practices

### Always Start With Context
```
/resume  # Load any existing context
/plan    # Create or update the plan
```

### Save State Regularly
- Use `/save` at natural break points
- Always save before ending session
- Document important discoveries

### Trust the System
- Prime docs are source of truth
- Commands handle state management
- Focus on the work, not session management

### Keep Prime Updated
- Document decisions as made
- Add context files as needed
- Maintain clear next steps in working-plan.md

## Troubleshooting

### Lost Context?
```
/resume  # Rebuilds from prime
```

### Plan Needs Changes?
```
/plan    # Updates existing plan
```

### Need to Explore?
```
/discuss <topic>  # Analyze without changing
```

### Ending Session?
```
/save    # Capture current state
```

## See Also
- Individual command docs for detailed usage
- `CLAUDE.md` for complete workflow philosophy
- Prime docs in your project for current state
- [Manual Error Patterns Guide](../docs/manual-error-patterns-guide.md) for detailed pattern capture usage
- [Issue Orchestration Architecture](../docs/issue-orchestration-architecture.md) for workflow integration