# Implementation Specification: Enforce Compaction via Functional Composition

**Issue**: #3
**Problem**: Organizational learning lost when compaction skipped (Issue #60)
**Solution**: Functional pipeline with hook enforcement

## Core Architecture: Issue → Changeset Function

```
f(Issue) = Changeset + Learning
```

Our orchestration is a **pure function** where compaction is mandatory:

```python
def orchestrate(issue: Issue) -> MergedPR:
    spec = specify(issue)
    impl = implement(spec)
    compacted = compact(impl)  # MANDATORY - enforced by hooks
    pr = create_pr(compacted)
    merged = merge(pr)
    cleanup(merged)
    return merged
```

## Enforcement Mechanism: Claude Code Hooks

### The Problem
I (Claude) decide to run commands directly. I can't stop myself from deciding, but Claude Code can stop me from executing.

### The Solution
```
Claude decides: "gh pr merge"
    ↓
Claude Code: PreToolUse hook fires
    ↓
Hook: Check compaction status
    ↓
No compaction? Block with exit 1
```

## Implementation Components

### 1. Hook Configuration
**File**: `~/.claude/settings.local.json`

```json
{
  "hooks": {
    "PreToolUse": [{
      "matcher": "Bash",
      "hooks": [{
        "type": "command",
        "command": "~/.claude/hooks/enforce-pipeline.sh"
      }]
    }]
  }
}
```

### 2. Pipeline Enforcement Script
**File**: `~/.claude/hooks/enforce-pipeline.sh`

```bash
#!/bin/bash
# Enforces functional pipeline: can't skip steps

COMMAND=$(jq -r '.command' <<< "$CLAUDE_CODE_TOOL_INPUT")

# Function composition enforcement
enforce_pipeline() {
    local cmd="$1"

    # merge requires compaction
    if [[ "$cmd" == *"gh pr merge"* ]]; then
        require_event "COMPACT_COMPLETE" \
            "Cannot merge without compaction. Run /compact-issue first."
    fi

    # cleanup requires merge
    if [[ "$cmd" == *"git worktree remove"* ]]; then
        require_event "MERGE_COMPLETE" \
            "Cannot cleanup without merge. Run /merge first."
    fi
}

# Check for required event in session log
require_event() {
    local event_type="$1"
    local error_msg="$2"

    if ! grep -q "<type>$event_type</type>" .context/session-log.xml 2>/dev/null; then
        echo "❌ BLOCKED: $error_msg" >&2
        exit 1
    fi
}

enforce_pipeline "$COMMAND"
exit 0
```

### 3. Agent Event Writers
Each agent writes events that enable the next step:

**compact-agent.md**:
```bash
# After successful compaction
echo "<event><type>COMPACT_COMPLETE</type></event>" >> .context/session-log.xml
```

**merge-agent.md**:
```bash
# After successful merge
echo "<event><type>MERGE_COMPLETE</type></event>" >> .context/session-log.xml
```

## Composable Layer Architecture

### Layer 1: Commands (User Interface)
- `/compact` - Triggers compaction
- `/merge` - Triggers merge (requires compaction)
- `/cleanup` - Triggers cleanup (requires merge)

### Layer 2: Agents (Pure Functions)
- `compact-agent`: Implementation → CompactedChangeset
- `merge-agent`: CompactedChangeset → MergedPR
- `cleanup-agent`: MergedPR → CleanState

### Layer 3: Hooks (Enforcement)
- Enforce function composition order
- Block operations without prerequisites
- Maintain pipeline integrity

## Why This Works

1. **Functional Composition**: Each step requires output of previous
2. **Hook Enforcement**: Can't execute commands out of order
3. **Event Trail**: Session log proves steps completed
4. **Real Blocking**: Claude Code actually prevents execution

## Testing

```bash
# Test 1: Try merge without compaction
cd worktrees/issue-test
gh pr merge  # Should block with "Cannot merge without compaction"

# Test 2: Proper flow
/compact-issue     # Creates COMPACT_COMPLETE event
gh pr merge  # Now succeeds

# Test 3: Try cleanup without merge
git worktree remove .  # Should block with "Cannot cleanup without merge"
```

## Success Criteria

- [ ] PR merge blocked without COMPACT_COMPLETE event
- [ ] Worktree removal blocked without MERGE_COMPLETE event
- [ ] Commands must follow pipeline order
- [ ] Organizational learning always preserved

## Key Insight

We're not preventing bad decisions, we're preventing bad execution. The functional pipeline is enforced at the execution boundary by Claude Code hooks - the only place we have real control.