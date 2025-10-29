# /prime or /resume - Prime the context window with everything

## Purpose
Read all `docs/prime/` content to understand the current project state and continue development work. This command loads the complete context from prime documentation.

## Usage
```
/prime
# or
/resume
```

## Philosophy
Prime documentation serves as persistent context that survives session cuts, PR merges, and instance switches. Loading this context enables any Claude instance to continue work seamlessly.

## Behavior

### Context Loading Process
1. **Read Prime Directory**
   - Load `docs/prime/working-plan.md`
   - Read any additional context files (`docs/prime/*.md`)
   - Understand current progress from checkboxes

2. **Analyze State**
   - Identify completed vs pending tasks
   - Find current working point
   - Review any decisions or blockers

3. **Prepare for Work**
   - Summarize current status
   - Identify next steps
   - Offer to continue implementation

### Simplified Structure
```
docs/prime/
├── working-plan.md         # Development plan with checkboxes (serves as log)
└── [other-context].md      # Any other files needed in context window
```

## Output Format

### Standard Resume
```
Loading prime context...

📋 Working Plan: User Authentication System
Progress: 8/15 tasks complete (53%)

✅ Completed:
- Set up project structure
- Create user model
- Implement password hashing
- Build JWT utilities

⏳ Current Task:
- [ ] Create login endpoint

📝 Additional Context:
- architecture-decisions.md loaded
- api-design.md loaded

Ready to continue with /implement
```

### Empty Prime
```
No prime documentation found.

To start a new feature:
1. Create a feature branch
2. Run /plan to create working-plan.md
3. Use /implement to execute the plan
```

### With Blockers
```
Loading prime context...

📋 Feature: Payment Integration
Progress: 5/12 tasks (42%)

⚠️ Blocker noted:
- Need decision on payment provider
- Options: Stripe vs PayPal

Otherwise ready to continue.
Shall we resolve the blocker first?
```

## Implementation

```python
def execute_prime_or_resume():
    prime_path = "docs/prime"
    
    if not exists(prime_path):
        return "No prime documentation found. Use /plan to start."
    
    # Load all markdown files in prime
    context_files = glob(f"{prime_path}/*.md")
    
    if not context_files:
        return "Prime directory exists but is empty. Use /plan to start."
    
    # Load and analyze content
    working_plan = None
    additional_context = []
    
    for file in context_files:
        content = read_file(file)
        if "working-plan.md" in file:
            working_plan = analyze_working_plan(content)
        else:
            additional_context.append(basename(file))
    
    # Present summary
    return format_resume_output(working_plan, additional_context)
```

## Integration

### After /prime or /resume
Common next commands:
- `/plan` - Create or update the working plan
- `/implement` - Execute the current plan
- `/save` - Update prime docs with current state

### Typical Workflow
```bash
# Start of session
/resume

# If no context exists
/plan

# Continue work
/implement

# Before ending
/save
```

## Examples

### Resuming Existing Work
```
User: /resume
Claude: Loading prime context...

Found: User Authentication System
Progress: 8/15 tasks complete

Last completed: Implement JWT generation
Current task: Create login endpoint

I can see the authentication patterns established:
- Using bcrypt for passwords
- JWT with 24h expiry
- Middleware-based auth

Ready to continue with the login endpoint.
Type /implement to proceed.
```

### Fresh Start
```
User: /prime
Claude: No prime documentation found in docs/prime/

This appears to be a new feature or project.
Would you like to:
1. Run /plan to create a working plan
2. Tell me about what you're building

The prime directory will store our persistent context.
```

### Multiple Context Files
```
User: /resume
Claude: Loading prime context...

📋 Working Plan: API Redesign
Progress: 12/20 tasks complete (60%)

📝 Additional Context Loaded:
- api-standards.md
- migration-strategy.md
- deprecated-endpoints.md

Current focus: Implementing v2 user endpoints
Next: Update authentication middleware

All context loaded. Ready to continue.
```

## Best Practices

### Effective Usage
- Run at start of every session
- Use after branch switches
- Run when context feels lost
- Combine with other commands

### Context Quality
- Keep working-plan.md updated
- Add context files as needed
- Document decisions in prime
- Update progress regularly

### Session Management
- Always /resume to start
- Use /save before ending
- Keep prime docs current
- Commit prime with code