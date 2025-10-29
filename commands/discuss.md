# /discuss - Explore Without Modifying

## Purpose
Explore ideas, analyze code, and plan approaches without making file changes. Prime-aware discussions that can reference persistent context.

## Usage
```
/discuss <topic>
```

## Philosophy
Discussion informs but doesn't change. It can reference prime context for continuity and can suggest updates to prime docs, but never modifies files directly.

## Behavior

### Discussion Modes

#### Conceptual Exploration
- Explore ideas and approaches
- Compare alternatives
- Analyze tradeoffs
- Reference similar patterns in codebase

#### Code Analysis
- Examine existing implementations
- Identify improvement opportunities  
- Find patterns and anti-patterns
- Suggest refactoring approaches

#### Planning Assistance
- Break down complex features
- Identify dependencies
- Suggest implementation order
- Estimate complexity

#### Context-Aware Discussion
- Reference current prime context
- Build on previous decisions
- Maintain consistency with plan
- Suggest prime updates if needed

### Prime Integration

#### Reading Context
```python
def discuss_with_context(topic):
    # Load prime if available
    if exists("docs/prime"):
        context = load_prime_context()
        plan = load_working_plan()
        decisions = load_decisions()
        
        # Incorporate into discussion
        use_context_for_consistency(context)
        reference_plan_if_relevant(plan)
        respect_prior_decisions(decisions)
```

#### Suggesting Updates
When discussion reveals new insights:
```
Based on our discussion, I recommend updating prime:

1. Add to decisions/auth-approach.md:
   - Rate limiting via Redis
   - 100 requests per hour per IP

2. Update working-plan.md:
   - Add rate limiting task to Phase 2

Run /prime to incorporate these insights.
```

## Output Patterns

### Architecture Discussion
```
Discussing authentication architecture:

Current Context (from prime):
- Using JWT with 24hr expiry
- Bcrypt for password hashing

Options for session management:
1. **Stateless JWT** ✓ (current choice)
   - Pros: Scalable, no session store
   - Cons: Can't revoke tokens
   
2. **Redis Sessions**
   - Pros: Revocable, more control
   - Cons: Additional dependency

Recommendation: Stay with JWT but add refresh token 
rotation for security.
```

### Code Analysis
```
Analyzing routes/auth.js:

Patterns Found:
✓ Consistent async/await usage
✓ Error handling middleware
⚠️ Missing input validation on lines 45-50
⚠️ No rate limiting implementation

Suggestions:
1. Add Joi validation schemas
2. Implement rate limiting middleware
3. Consider extracting magic numbers

These align with Phase 2 tasks in your working plan.
```

### Planning Discussion
```
Breaking down OAuth implementation:

Referencing current auth setup from prime:
- JWT infrastructure in place ✓
- User model has provider fields ✓

Suggested phases:
1. Provider Setup (2-3 hours)
   - Configure OAuth apps
   - Add provider strategies
   
2. Integration (3-4 hours)
   - Extend current auth flow
   - Handle provider callbacks
   
3. Account Linking (2 hours)
   - Link OAuth to existing accounts
   - Handle email conflicts

This would extend your current Phase 3 plan.
```

## Integration Examples

### With Prime Context
```
User: /discuss should we use microservices?

Claude: Looking at your current architecture (from prime):
- Monolithic Express.js app
- 15 endpoints currently
- Single database

For your scale, I'd recommend staying monolithic because...
[continues with context-aware analysis]
```

### Suggesting Plan Updates
```
User: /discuss handling file uploads

Claude: For file uploads in your application:
[detailed discussion]

This isn't in your current plan. Should I add tasks for:
- File upload endpoint
- Storage configuration  
- Size/type validation

You can update the plan with /plan to include these.
```

### Referencing Decisions
```
User: /discuss changing to PostgreSQL

Claude: I see in docs/prime/decisions/database.md you chose 
MongoDB for flexibility with user metadata.

Switching to PostgreSQL would require:
[migration analysis based on current setup]

This would conflict with your current decision unless 
the requirements have changed.
```

## Best Practices

### Maintain Boundaries
- Never modify files during discussion
- Suggest changes, don't make them
- Respect the discuss/implement separation

### Use Context Wisely
- Reference prime when relevant
- Build on established patterns
- Maintain consistency with decisions

### Guide Next Actions
- Suggest concrete next steps
- Reference appropriate commands
- Link to specific plan tasks

## Common Patterns

### Pre-Implementation Review
```
User: /discuss review before I implement auth
Claude: [Reviews plan, checks patterns, identifies risks]
```

### Post-Implementation Analysis  
```
User: /discuss code review for auth implementation
Claude: [Analyzes code, suggests improvements, identifies issues]
```

### Decision Documentation
```
User: /discuss we decided on Redis for caching
Claude: [Acknowledges decision, suggests documenting in prime]
```

### Architecture Evolution
```
User: /discuss scaling considerations
Claude: [Analyzes current architecture from prime, suggests evolution path]
```