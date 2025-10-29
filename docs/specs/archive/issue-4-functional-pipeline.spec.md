# Issue #4: Functional Pipeline Architecture Specification

## Overview
Transform issue orchestration from defensive programming (guards/blocks) to pure functional architecture where incorrect behavior is structurally impossible.

## Core Principle
```
f(Issue) = Changeset + Learning
```
Issues flow through pure transformations, each producing typed outputs required by the next phase.

## Architecture

### 1. Pure Function Pipeline
```python
def orchestrate_issue(issue: Issue) -> MergedPR:
    spec = specify(issue)              # Issue → Spec
    impl = implement(spec)              # Spec → Implementation
    compacted = compact(impl)           # Implementation → CompactedChangeset
    pr = create_pr(compacted)           # CompactedChangeset → PullRequest
    merged = merge_pr(pr)               # PullRequest → MergedPR
    cleanup(merged)                     # MergedPR → void
    return merged
```

### 2. Type-Enforced Flow
Each function requires specific typed input:
- `create_pr()` requires `CompactedChangeset`, not raw `Implementation`
- `merge_pr()` requires `PullRequest` with passing checks
- Types make skipping compaction impossible

### 3. Event Sourcing
```xml
<event-log>
  <event type="phase-transition" from="specify" to="implement"/>
  <event type="compaction" status="complete" learnings="extracted"/>
  <event type="pr-created" url="https://github.com/..."/>
</event-log>
```
- Immutable append-only log
- State derived from event replay
- Operations impossible without prior events

## Implementation Components

### Claude Code Hooks (Real Enforcement)
```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [{
          "type": "command",
          "command": "~/.claude/hooks/bash-validator.sh"
        }]
      }
    ]
  }
}
```

### Bash Validator Script
```bash
#!/bin/bash
COMMAND=$(jq -r '.command' <<< "$CLAUDE_CODE_TOOL_INPUT")

# Block merge without compaction
if [[ "$COMMAND" == *"gh pr merge"* ]]; then
  if ! grep -q "compaction-complete" .context/event-log.xml; then
    echo "BLOCKED: Compaction required before merge"
    exit 1
  fi
fi

# Block cleanup without merge
if [[ "$COMMAND" == *"git worktree remove"* ]]; then
  if ! grep -q "merge-complete" .context/event-log.xml; then
    echo "BLOCKED: Merge required before cleanup"
    exit 1
  fi
fi
```

### Composable Commands
```bash
# ~/.claude/commands/issue.sh
function orchestrate() {
  local issue=$1

  # Each phase produces output for next
  spec=$(claude-code task spec-agent "Create spec for issue $issue")
  impl=$(claude-code task implement-agent "Implement $spec")
  compact=$(claude-code task compact-agent "Compact $impl")
  pr=$(gh pr create --body "$compact")

  # Type enforcement through command structure
  echo "$pr"
}
```

## Benefits Over Enforcement Approach

| Enforcement (Issue #3) | Functional (Issue #4) |
|------------------------|----------------------|
| Blocks bad behavior | Makes bad behavior impossible |
| Runtime validation | Compile-time types |
| Can be bypassed | Structurally enforced |
| Complex guard logic | Simple function composition |
| 700+ lines of rules | 79 lines of architecture |

## Success Metrics
- Zero skipped compactions
- All PRs include organizational learning
- Event log completeness: 100%
- Type violations: 0

## Migration Path
1. Install PreToolUse hooks for Bash
2. Create event-sourcing infrastructure
3. Update commands to use typed pipelines
4. Remove old guard-based enforcement

## Testing
```bash
# Attempt to merge without compaction
gh pr merge  # Should fail with "Compaction required"

# Attempt to cleanup without merge
git worktree remove  # Should fail with "Merge required"

# Correct flow
/issue orchestrate 5  # Should complete all phases in order
```