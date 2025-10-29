# Merge Command

Safely merge PR with compaction validation.

## Usage
```bash
/merge
```

## Description
Ensures organizational learning is preserved before merging any PR. Spawns merge-agent to handle the complete merge workflow.

## Workflow
1. Validates compaction completed via pre-pr-creation.sh hook
2. Creates PR if not exists
3. Merges PR
4. Closes associated issue

## Implementation
```bash
# Spawn merge-agent to handle merge workflow
Task: "Merge PR with validation"
Agent: merge-agent
```

The merge-agent will:
- Run `~/.claude/hooks/pre-pr-creation.sh` to validate compaction
- If validation fails, refuse to merge and suggest running compact-agent
- If validation passes, create and merge PR
- Close the associated GitHub issue

## Prerequisites
- Must be in an issue worktree
- Implementation must be complete
- Compaction must be done (enforced by hook)

## Error Handling
- If not in worktree: Error
- If compaction not done: Error with suggestion to run /compact-issue
- If PR has conflicts: Request manual resolution

## Why This Exists
Prevents the loss of organizational learning by ensuring compaction always happens before merge.