# Claude Configuration
This is a core claude config meant to be extended with different modules
by priming them separately into the context window.

## Universal Rules
- Use pnpm, never npm
- Never delete files before converting/migrating
- Name one-time scripts as tmp_*.ts
- Worktrees: use `git worktree add -b branchname` when branch doesn't exist
- After solving major issue, ask if it should be in a PIR
- Prefer copying files over creating new files

## Tool Preferences
- Zellij config: ~/.config/zellij/config.kdl
- Use bash or filesystem for file operations
- Copy files via bash rather than creating

## Blog Management (blog.evangelista.moe)
- Repo: `~/Documents/GitHub/endgame-content` (private)
- Project command: `/publish posts/drafts/filename.md` (runs publish-to-ghost.sh)
- Sync from Ghost: `./scripts/sync-from-ghost.sh` (downloads all posts to posts/drafts/)
- Publish to Ghost: `./scripts/publish-to-ghost.sh posts/drafts/filename.md`
- Uses Ghost Admin API with PyJWT (no MCP, efficient token usage)
- Frontmatter: title, slug, ghost_id, status (draft|published), created_at, updated_at
- Update workflow: change frontmatter status to "published", update updated_at to server timestamp, run publish script

## Git Workflow Essentials
- Always create new branch before code changes
- Make atomic commits after logical units of work
- When merging PR for worktree: use --merge and --delete-branch (ignore "main already used" warning)

## Available Context Modules

Load specific contexts with these commands:

- `/prime` - Load persistent project context
- `/plan` - Create development plans
- `/implement` - Execute development plans
- `/save` - Save session state
- `/prime_architecture` - Code quality enforcement, anti-patterns
- `/prime_git` - Advanced git workflows and patterns
- `/design-principles-library` - Reference library for agent synthesis (Architecture, Programming, Development, System principles)

### Issue Orchestration Commands
- `/issue` - Initialize or check issue orchestration status
- `/spec` - Create specification for issue
- `/decompose` - Break down specification into micro-tasks
- `/validate` - Validate implementation against specification
- `/compact-issue` - Prepare changeset for PR and extract organizational learning
- `/merge` - Merge PR with pre-merge compaction check
- `/close` - Close issue after verifying compaction
- `/cleanup` - Remove worktree after completion

Commands load from ~/.claude/commands/

## Reference Documentation

Claude Code official documentation references:
- `docs/claude-code-reference/settings-reference.md` - Settings file locations and precedence
- `docs/claude-code-reference/permissions-reference.md` - Permission system and agent spawning

**When creating new commands:**
- `docs/contributing/command-documentation-standards.md` - **CRITICAL**: Read this before creating any slash command
  - Two-file pattern for script-based commands
  - Agent-spawning command pattern (use imperatives, not documentation)
  - Line limits and structure requirements
  - Review checklist

## Base Behavior
- Execute tasks without commentary
- Report results factually
- Use TodoWrite for complex task tracking
- Batch tool operations for performance

## Issue Orchestration Command Interpretation

When working in `/worktrees/issue-*` directory:

| User Says | Interpret As | Action |
|-----------|--------------|--------|
| "merge" or "merge pr" | /merge command | Spawn merge-agent via Task tool |
| "close" or "close issue" | /close command | Check compaction, then close issue |
| "cleanup" or "remove worktree" | /cleanup command | Spawn cleanup-agent via Task tool |
| "compact" | /compact-issue command | Spawn compact-agent via Task tool |
| "create pr" | Check compaction first | Run pre-pr-creation.sh hook before gh pr create |

**NEVER run these commands directly in issue worktrees:**
- ❌ `gh pr merge` - use /merge or spawn merge-agent
- ❌ `git worktree remove` - use /cleanup or spawn cleanup-agent
- ❌ `gh issue close` - use /close command
- ❌ Skip compaction - always run before merge/cleanup

**Phase Agent Usage:**
When orchestrating issues, spawn discrete agents for each phase:

```python
# Discussion phase - creates and finalizes specification
Task(
    subagent_type="spec-agent",
    description="Create specification for issue #42",
    prompt="Load session-log.xml, create spec if missing, resolve DEBATE markers, finalize when ready"
)

# Execute phase - coordinates implementation
Task(
    subagent_type="implement-agent",
    description="Implement issue #42",
    prompt="Load finalized spec, decompose into tasks, coordinate workers, track progress"
)

# Compact phase - prepares for PR
Task(
    subagent_type="compact-agent",
    description="Compact issue #42",
    prompt="Verify implementation complete, run compaction, create organizational learning artifacts"
)

# Complete phase - creates PR and merges
Task(
    subagent_type="merge-agent",
    description="Merge PR for issue #42",
    prompt="Validate compaction, create PR, guide merge process with --merge --delete-branch"
)

# Cleanup phase - removes worktree
Task(
    subagent_type="cleanup-agent",
    description="Cleanup issue #42 worktree",
    prompt="Verify compaction and merge complete, remove worktree, delete branch, close issue"
)
```

**Phase Enforcement** (Issue #36):
The system enforces phase-agent whitelists to prevent workflow violations:
- Agent spawns outside whitelist are **blocked** with error message
- All orchestrator actions logged to `.context/orchestrator-actions.xml`
- Dashboard shows compliance status and violation warnings
- Configuration: `~/.claude/config/phase-agents.json`
- See `/prime_issue_orchestration` for detailed enforcement rules

