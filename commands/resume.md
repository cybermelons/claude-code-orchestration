# /resume - Continue from Previous State

## Purpose
Read all `docs/prime/` content to understand the current project state and continue development work. Automatically marks temporary files for cleanup after the next commit to keep documentation slim.

## Usage
```
/resume
```

## Behavior
This command:
1. Loads all markdown files from `docs/prime/`
2. Analyzes the working plan and progress
3. Marks temporary files for cleanup after next commit
4. Prepares context for continued work

## Why Two Commands?
- `/prime` - Emphasizes loading/initializing context
- `/resume` - Emphasizes continuing previous work
- Both do exactly the same thing: load prime docs
- Use whichever feels more natural

## Examples

### Typical Resume
```
User: /resume
Claude: Loading prime context...

Found: User Authentication System
Progress: 8/15 tasks complete

Ready to continue with /implement
```

### No Context
```
User: /resume
Claude: No prime documentation found.

Use /plan to create a working plan.
```

## Documentation Cleanup Strategy

### Automatic Cleanup
When `/resume` is used:
1. Creates `.cleanup-after-commit` marker in `docs/prime/`
2. Next commit via `/implement` will delete:
   - `docs/prime/progress/` directory
   - `docs/prime/decisions/` directory  
   - `docs/prime/context/` directory
   - Any standalone context files (except `working-plan.md`)

### What Persists
- `docs/prime/working-plan.md` - The authoritative log
- Critical architecture files (if explicitly needed)

### Philosophy
Keep documentation slim by consolidating temporary progress and context into the persistent working plan, then cleaning up temporary files automatically.

## Next Steps
After `/resume`, typically:
- `/implement` to continue the plan (will cleanup temp files on commit)
- `/plan` to update the plan
- `/save` to checkpoint progress (now consolidates into working-plan.md)