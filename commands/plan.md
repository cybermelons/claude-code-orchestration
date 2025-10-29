# /plan - Iterative Planning Mode

## Purpose
Collaboratively develop and refine the development plan in `docs/prime/working-plan.md` through iterative feedback with the user.

## Usage
```
/plan
```

## Philosophy
Planning is an iterative conversation, not a one-shot generation. The plan evolves through collaborative refinement until it perfectly captures the development intent. This plan becomes the persistent source of truth in `docs/prime/working-plan.md`.

## Behavior

### Planning Loop
1. **Initialize**: Read prime context and any existing plan
2. **Draft**: Create or update plan based on context
3. **Present**: Show plan to user with clear structure
4. **Listen**: Gather user feedback
5. **Refine**: Update plan based on feedback
6. **Persist**: Save to `docs/prime/working-plan.md`
7. **Repeat**: Continue until user approves

### Plan Structure
```markdown
# Development Plan: [Feature Name]

## Overview
[Clear description of what we're building]

## Approach
[High-level strategy and key decisions]

## Implementation Checklist

### Phase 1: [Foundation]
- [ ] Task with specific details
- [ ] Another concrete task
- [ ] Testing considerations

### Phase 2: [Core Implementation]  
- [ ] Specific implementation step
- [ ] Integration points
- [ ] Error handling approach

### Phase 3: [Polish & Testing]
- [ ] Complete test coverage
- [ ] Documentation updates
- [ ] Performance validation

## Technical Considerations
- [Key challenges and solutions]
- [Dependencies and risks]
- [Alternative approaches considered]

## Success Criteria
- [ ] Feature works as specified
- [ ] Tests pass
- [ ] Documentation updated
- [ ] Code follows conventions
```

## Interaction Pattern

### Initial Presentation
```
I've created a development plan for [feature]:

[Display formatted plan]

Please review and provide feedback:
- Any tasks I've missed?
- Different approaches to consider?
- Specific requirements to add?
- Type "approve" when the plan is ready
```

### Iterative Refinement
```
I've updated the plan based on your feedback:

[Show updated sections with changes highlighted]

Changes made:
✓ Added [specific additions]
✓ Revised [approach/tasks]
✓ Clarified [requirements]

Continue refining or type "approve" to proceed.
```

## Plan Quality Criteria

### Good Plans Have
- **Concrete Tasks**: Specific, actionable items
- **Clear Phases**: Logical progression with dependencies
- **Testing First**: Quality built into each phase
- **Technical Details**: Implementation specifics included
- **Realistic Scope**: Achievable with clear boundaries

### Avoid
- Vague tasks like "implement feature"
- Missing error handling strategies
- No testing approach defined
- Unclear dependencies between tasks
- Over-engineering or unnecessary complexity

## Feedback Processing

### Types of Feedback

1. **Additions**
   - User: "Add caching layer"
   - Response: Insert caching tasks in appropriate phase

2. **Revisions**
   - User: "Use PostgreSQL instead of MySQL"  
   - Response: Update technical approach and affected tasks

3. **Clarifications**
   - User: "API should follow REST conventions"
   - Response: Add constraints and update task details

4. **Scope Changes**
   - User: "Include admin dashboard"
   - Response: Add new phase with dashboard tasks

## Prime Integration

### Location
Plan always lives at `docs/prime/working-plan.md`

### Persistence
- Updates save immediately to prime
- Plan survives session disconnects
- Other instances can read current plan

### Progress Tracking
- Checkboxes track implementation progress
- `/implement` follows this plan exactly
- `/checkpoint` updates checkbox states

## Workflow Integration

### Prerequisites
- Feature branch created
- `/prime` run to establish context

### Next Steps
- `/implement` to execute approved plan
- Plan remains in prime for reference
- Progress tracked via checkboxes

## Examples

### Simple Feature
```
User: /plan
Claude: [Creates initial plan for current feature]
User: Add rate limiting to the API endpoints
Claude: [Updates plan with rate limiting tasks]
User: approve
Claude: Plan approved and saved to docs/prime/working-plan.md
```

### Complex Refinement
```
User: /plan  
Claude: [Creates comprehensive plan]
User: The authentication should use JWT not sessions
Claude: [Revises authentication approach throughout plan]
User: Also need to support OAuth providers
Claude: [Adds OAuth integration phase]
User: approve
Claude: Plan approved and ready for implementation
```