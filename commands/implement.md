# /implement - Execute Approved Plan

## Purpose
Execute the approved plan from `docs/prime/working-plan.md`, making actual code changes while maintaining progress in prime docs.

## Usage
```
/implement
```

## Philosophy
Implementation follows the plan exactly, with periodic checkpoints to maintain state. Progress is tracked in real-time through checkbox updates, ensuring any Claude instance can resume if needed.

## Behavior

### Execution Flow
1. **Load Plan**: Read approved plan from `docs/prime/working-plan.md`
2. **Find Next Task**: Identify first unchecked task
3. **Execute Task**: Make code changes for that task
4. **Update Progress**: Check off completed task
5. **Checkpoint**: Periodically save state to prime
6. **Continue**: Repeat until all tasks complete

### Progress Tracking
```markdown
### Phase 1: Foundation
- [x] Set up directory structure ✓
- [x] Create base configuration ✓
- [ ] Add error handling <- Currently working on this
- [ ] Write initial tests

### Phase 2: Core Implementation
- [ ] Build main feature logic
- [ ] Add API endpoints
```

### Checkpoint Strategy
Checkpoint automatically after:
- Completing each phase
- Every 3-5 tasks
- Before any risky operations
- When switching between major components
- At natural break points

## Implementation Patterns

### Task Execution
```python
def execute_implement():
    plan = load_working_plan()
    
    while has_unchecked_tasks(plan):
        task = get_next_task(plan)
        
        # Mark as in progress
        update_task_status(task, "in_progress")
        save_working_plan(plan)
        
        # Execute the task
        try:
            execute_task(task)
            
            # Mark complete
            update_task_status(task, "complete")
            save_working_plan(plan)
            
            # Checkpoint if needed
            if should_checkpoint():
                run_checkpoint()
                
        except Exception as e:
            document_blocker(task, e)
            run_handoff()
            break
    
    return "Implementation complete"
```

### Git Integration
- Make atomic commits per task or logical unit
- Commit messages reference the task:
  ```
  Implement user authentication endpoint
  
  - Add JWT token generation
  - Create login/logout routes
  - Add session management
  
  Task: Phase 2 - Build authentication logic
  ```

### Automatic Cleanup
After each commit, checks for `.cleanup-after-commit` marker and removes:
- `docs/prime/progress/` directory
- `docs/prime/decisions/` directory  
- `docs/prime/context/` directory
- Standalone context files (keeps only `working-plan.md`)

This keeps documentation slim while preserving the authoritative working plan.

## Checkpoint Behavior

### Automatic Checkpoints
Updates `docs/prime/working-plan.md` with consolidated progress:
```markdown
# Working Plan: User Authentication System

## Progress: 8/15 tasks complete (53%)

### Phase 1: Foundation
- [x] Set up directory structure ✓
- [x] Create base configuration ✓
- [x] Add error handling ✓ (Note: using middleware pattern)

### Phase 2: Implementation  
- [ ] Write initial tests (Current: working on error test cases)

## Technical Notes
- Architecture: Middleware pattern for error handling
- Discovered: Need for rate limiting in Phase 3
- Consider: Caching strategy for Phase 3

## Current State
Working on: Write initial tests
Branch: feature/user-auth
Last Commit: abc123 "Add error handling"
Next: Complete test suite for error cases
```

### Manual Checkpoint
User can request checkpoint anytime:
```
User: checkpoint progress
Claude: [Updates working-plan.md with current state and shows summary]
```

## Error Handling

### Blocked Tasks
If implementation hits a blocker:
1. Document the issue inline in working-plan.md
2. Mark task as blocked with note
3. Try next task if possible
4. If critical path blocked, update working-plan.md with handoff context

### Recovery
After error or disconnect:
```
/resume
# Reads checkpoint and continues from last task
```

## Integration with Commands

### Prerequisites
- `/prime` established context
- `/plan` created approved plan

### During Implementation
- Periodic checkpoint updates to `working-plan.md`
- Automatic cleanup of temporary files after commits
- Progress visible in real-time in working plan

### Completion
- All tasks checked off in working-plan.md
- Final update with summary
- Temporary files cleaned up automatically
- Ready for PR creation

## Examples

### Standard Flow
```
User: /implement
Claude: Starting implementation of User Authentication System

✓ Set up directory structure
✓ Create base configuration  
⚡ Currently: Add error handling

[Makes code changes]

✓ Add error handling
⚡ Currently: Write initial tests

[Continues until done]

Implementation complete! All tasks finished.
```

### With Interruption
```
User: /implement
Claude: [Working on tasks...]
User: I need to stop for now
Claude: Updating working-plan.md...

Saved progress:
- Completed: 5/12 tasks
- Currently on: API endpoint creation
- State consolidated in working-plan.md
- Ready for resume with /resume
```

### Resuming Work
```
User: /resume
Claude: Resuming implementation from working-plan.md
[Marks temporary files for cleanup]

Previous progress:
- Completed: 5/12 tasks  
- Resuming: API endpoint creation

⚡ Currently: Create login endpoint
[Continues where left off, will cleanup temp files on next commit]
```