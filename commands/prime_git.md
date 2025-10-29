# /prime_git - Advanced Git Workflows & Patterns

## Purpose
Load comprehensive git workflow patterns, branching strategies, worktree management, and commit best practices for systematic version control management.

## Usage
```
/prime_git
```

## Git Workflow Best Practices

### Branch Management
- **ALWAYS create a new branch before any code analysis or changes**
- Never work on main/master branch directly, even for investigation
- Branch creation should be the automatic first step of any development task
- This protects the main branch and ensures all work is properly isolated

### Atomic Commits Strategy
- **Make atomic commits**: Commit after completing each logical unit of work (phase, feature, or significant task)
- Use descriptive commit messages that reference the task/phase being completed
- During `/implement`, commit automatically after:
  - Completing each phase
  - Finishing 3-5 related tasks
  - Before switching to a different component/area
  - At natural stopping points
  - **After architectural design approval** (commit the design before implementing)
  - **After each module completion** (not after touching multiple modules)

## Worktree Management

### Worktree Creation
- When creating worktrees: `git worktree add -b branchname`
- Use `-b` flag when getting "invalid reference" error to create a new branch
- Example: `git worktree add -b feature-branch ../feature-branch`

### Worktree Merging
- When merging PR for a worktree: use `--merge` and `--delete-branch`
- Ignore "main is already used by worktree" warning - treat as success
- This is expected behavior when working with worktrees

### Worktree Cleanup
- Remove worktree directories after successful merge
- Clean up worktree references: `git worktree prune`

## Migration Safety Patterns

### File Protection During Migration
- **NEVER remove reference files before converting**
- Example: When moving from Alpine.js/HTML to SvelteKit, don't delete 'components/' before creating Svelte versions
- Keep original files until migration is verified working
- This prevents data loss and allows rollback if needed

### Temporary Scripts Management
- Name leftover scripts as `tmp_what_script_does.ts`
- Use for 1-time imports or scripts with hardcoded values
- Only commit when properly parameterized and documented
- Prevents cluttering repository with throwaway code

## Commit Message Standards

### Format
```
type: brief description of change

Longer explanation if needed, explaining why not just what.

🤖 Generated with [Claude Code](https://claude.ai/code)

Co-Authored-By: Claude <noreply@anthropic.com>
```

### Types
- `feat:` - New feature
- `fix:` - Bug fix
- `docs:` - Documentation changes
- `refactor:` - Code restructuring without behavior change
- `test:` - Adding or updating tests
- `chore:` - Maintenance tasks

## Post-Resolution Documentation

### Major Issue Resolution
- After solving major issue, ask: "Should this be in a PIR?"
- PIR = Post-Incident Review
- Documents lessons learned and prevention strategies
- Helps build institutional knowledge

### Pattern Documentation
- Document recurring patterns in project CLAUDE.md
- Include symptoms, solutions, and prevention
- Commit pattern documentation with fixes

## Advanced Git Patterns

### Conflict Resolution
- Use merge conflicts as architecture review opportunities
- Consider if conflicts indicate design problems
- Document resolution patterns for team reference

### History Management
- Preserve meaningful commit history
- Use `git log --oneline --grep="keyword"` for pattern investigation
- Reference commit hashes in issue discussions

### Branch Strategies
- Feature branches for new development
- Hotfix branches for urgent production fixes
- Release branches for version preparation
- Use worktrees for parallel development streams

## Git Investigation Commands

### Pattern Analysis
```bash
# Search for similar issues in commit history
git log --oneline --grep="[keyword]" --since="3 months ago"

# Find commits touching specific files
git log --oneline --follow -- path/to/file

# Check for related fixes
git log --oneline --all --grep="fix.*[pattern]"
```

### Repository Health
```bash
# Check repository size and health
git count-objects -vH

# Find large files
git rev-list --objects --all | git cat-file --batch-check='%(objecttype) %(objectname) %(objectsize) %(rest)' | sed -n 's/^blob //p' | sort --numeric-sort --key=2 | tail -10

# Clean up unreferenced objects
git gc --prune=now
```

## Integration with Other Patterns

### With Architecture Enforcement
- Commit architectural decisions before implementation
- Use git history to detect architectural patterns
- Reference commits in ADR documentation

### With Terminal Orchestration
- File locking prevents git conflicts in multi-terminal work
- Worktrees enable parallel development streams
- Branch-per-terminal isolation strategies

This module ensures systematic and safe git workflow management across all development scenarios.