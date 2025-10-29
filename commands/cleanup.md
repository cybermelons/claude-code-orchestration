# Cleanup Command

Remove worktree and branches after verifying compaction.

## Usage
```bash
/cleanup
```

## Description
Safely removes issue worktree and cleans up branches, but ONLY after verifying organizational learning has been preserved through compaction.

## Workflow
1. Verify compaction was completed
2. If not compacted, refuse to cleanup
3. If compacted, remove worktree
4. Delete local and remote branches

## Implementation
```bash
# Spawn cleanup-agent to handle cleanup with validation
Task: "Clean up worktree with validation"
Agent: cleanup-agent
```

The cleanup-agent will:
- Check `.orchestration/compaction-history.xml` for issue entry
- Check `.orchestration/archived-sessions/` for session archive
- If either missing, REFUSE to cleanup
- If verified, remove worktree and branches

## Prerequisites
- PR must be merged
- Issue should be closed
- **Compaction MUST be done (enforced by agent)**

## Error Handling
- **If compaction not done: REFUSE to proceed**
- If worktree remove fails: Try with --force
- If branch already deleted: Continue

## Critical Safety Feature
**This command will FAIL if compaction was not done, preventing loss of organizational learning.**

## Why This Exists
The #1 failure mode is cleaning up without preserving session learning. This command makes that impossible by checking compaction before ANY cleanup action.