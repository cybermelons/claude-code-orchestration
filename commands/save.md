# /save - Save Context to docs/prime

## Purpose
Update `docs/prime/working-plan.md` with current state, completed work, and next steps. Consolidates information to keep documentation slim and focused.

## Usage
```
/save
```

## Philosophy
Save consolidates current understanding into the working plan, avoiding creation of temporary files that clutter the documentation. Focus on keeping `working-plan.md` as the authoritative source.

## Behavior

### Save Process
1. **Update Working Plan**
   - Mark completed tasks with [x]
   - Add detailed notes about current progress
   - Document any blockers or decisions inline
   - Add architectural discoveries to plan notes
   - Include technical patterns found

2. **Consolidate Context**
   - Add important discoveries directly to working-plan.md
   - Avoid creating separate context files
   - Keep all context in one authoritative document

3. **Minimal Documentation**
   - Focus on working-plan.md as single source of truth
   - Only create separate files for critical architecture (rare)
   - Prefer inline notes over separate documentation

### What Gets Saved
```
docs/prime/
└── working-plan.md         # All context consolidated here
```

### Consolidated Working Plan Format
```markdown
# Working Plan: Feature Name

## Progress: X/Y tasks complete

### Phase 1: Foundation
- [x] Task 1 ✓ (Note: discovered pattern X, using approach Y)
- [x] Task 2 ✓ (Decision: chose Redis over memory cache)
- [ ] Task 3 (Blocker: need API key from team)

## Technical Notes
- Architecture: Using middleware pattern for auth
- Key files: src/auth/middleware.js, src/routes/auth.js
- Next session: Complete rate limiting in auth routes

## Current State
Working on: Task 3 - Rate limiting implementation
Last commit: abc123 "Add JWT middleware"
Branch: feature/auth-system
```

## Output Format

### Standard Save
```
Saving current state to docs/prime/working-plan.md...

✅ Updated working-plan.md:
- Marked 5 tasks complete
- Added inline notes about authentication approach
- Documented JWT decision in task notes
- Added middleware pattern to technical notes
- Recorded error handling approach

Current progress: 8/15 tasks (53%)
Next: Create login endpoint

State consolidated. Ready for handoff or resume.
```

### With Blockers
```
Saving current state...

✅ Updated working-plan.md
⚠️ Documented blocker:
- Rate limiting approach needs decision
- Added options to consider

Ready for handoff. Next instance should address blocker.
```

## Integration

### During Implementation
- Called automatically at checkpoints
- Can be called manually anytime
- Updates preserve all context

### Before Ending Session
```
/save
/handoff  # Optional for detailed transition
```

### What to Document

1. **Progress Updates**
   - Check completed tasks
   - Note partially complete work
   - Document what was learned

2. **Technical Decisions**
   - Architecture choices made
   - Patterns discovered/established
   - Trade-offs considered

3. **Context for Next Session**
   - Current working file/function
   - Next immediate steps
   - Any blockers or open questions

## Examples

### Mid-Implementation Save
```
User: /save
Claude: Saving current state to docs/prime/...

Updated working-plan.md:
- Completed: Build user model ✓
- Completed: Add password hashing ✓
- In progress: Create login endpoint

Created authentication-patterns.md:
- JWT structure and claims
- Middleware approach
- Error response format

Next task: Complete login endpoint validation
State saved successfully.
```

### End of Session Save
```
User: I need to stop for today
Claude: Let me save the current state...

✅ Saved to docs/prime/:
- Progress: 12/20 tasks complete
- Current: Implementing rate limiting
- Documented Redis configuration

Key context for next session:
- Rate limiter uses sliding window
- Redis connection in src/lib/redis.js
- Next: Add rate limit to auth routes

Run /resume to continue from this point.
```

### Discovery Documentation
```
User: /save
Claude: Saving discoveries to docs/prime/...

Created api-patterns.md:
- RESTful endpoint structure
- Consistent error format
- Pagination approach

Updated working-plan.md:
- Added note about following existing patterns
- Marked API research complete

This context will help maintain consistency.
```

## Best Practices

### Save Frequently
- After completing major tasks
- When discovering important patterns
- Before context switches
- At natural break points

### Quality Documentation
- Write for future Claude instances
- Include specific file references
- Document "why" not just "what"
- Keep focused on current work

### Effective Handoffs
- Clear current state
- Specific next steps
- Known blockers highlighted
- All context in prime docs