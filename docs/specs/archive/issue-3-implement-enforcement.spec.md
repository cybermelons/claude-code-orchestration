# Spec: Enforce Compaction via Hook Pipeline

**Issue**: #3
**Problem**: Issue #60 lost organizational learning when I skipped compaction
**Solution**: Claude Code hooks enforce pipeline order

## The Architecture

```
Issue → Spec → Implementation → Compaction → PR → Merge → Cleanup
```

Each step must complete before the next. Enforced by hooks, not hopes.

## Implementation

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

### 2. Pipeline Enforcer
**File**: `~/.claude/hooks/enforce-pipeline.sh`
```bash
#!/bin/bash
COMMAND=$(jq -r '.command' <<< "$CLAUDE_CODE_TOOL_INPUT")

# Block merge without compaction
if [[ "$COMMAND" == *"gh pr merge"* ]]; then
    if ! grep -q "COMPACT_COMPLETE" .context/session-log.xml 2>/dev/null; then
        echo "❌ BLOCKED: Run /compact-issue first"
        exit 1
    fi
fi

# Block cleanup without merge
if [[ "$COMMAND" == *"git worktree remove"* ]]; then
    if ! grep -q "MERGE_COMPLETE" .context/session-log.xml 2>/dev/null; then
        echo "❌ BLOCKED: Run /merge first"
        exit 1
    fi
fi

exit 0
```

### 3. Agents Write Events
**compact-agent.md**: Writes `COMPACT_COMPLETE` to session log
**merge-agent.md**: Writes `MERGE_COMPLETE` to session log

## Testing
```bash
cd worktrees/issue-3
gh pr merge          # Blocks - no compaction
/compact-issue             # Creates COMPACT_COMPLETE
gh pr merge          # Now works
git worktree remove  # Blocks - no merge
/merge               # Creates MERGE_COMPLETE
git worktree remove  # Now works
```

## Done Criteria
- [ ] Hooks block commands without prerequisites
- [ ] Agents write completion events
- [ ] Pipeline order enforced
- [ ] Learning never lost

That's it. 50 lines, not 700.