# Close Command

Close GitHub issue after verifying compaction.

## Usage
```bash
/close
```

## Description
Safely closes the GitHub issue associated with current worktree, but only after verifying organizational learning has been preserved.

## Workflow
1. Determine issue number from worktree
2. Check if compaction was completed
3. If compacted, close the issue
4. If not compacted, refuse and suggest /compact-issue

## Implementation
```bash
# Get issue number
ISSUE_NUMBER=$(pwd | grep -oP 'issue-\K\d+')

# Check compaction history
if grep -q "issue=\"$ISSUE_NUMBER\"" .orchestration/compaction-history.xml; then
    gh issue close $ISSUE_NUMBER
else
    echo "ERROR: Issue not compacted yet!"
    echo "Run: /compact-issue first"
    exit 1
fi
```

## Prerequisites
- Must be in an issue worktree
- PR should be merged
- Compaction must be done

## Error Handling
- If not in worktree: Error
- If compaction not done: Error with suggestion to run /compact-issue
- If issue already closed: Success (idempotent)

## Why This Exists
Ensures we don't close issues without preserving the learning from the development session.