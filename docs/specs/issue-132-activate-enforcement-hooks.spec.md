# Specification: Activate Enforcement Hooks

**Issue**: #132
**Title**: Activate enforcement hooks or update documentation
**Priority**: Critical
**Type**: Bug Fix
**Status**: Discussion
**Created**: 2025-10-23

## Problem Statement

Enforcement hooks exist in `~/.claude/hooks/` but are NOT ACTIVE due to incorrect path configuration in `settings.local.json`. The hooks use Linux paths (`/home/cybermelon/.claude/`) instead of macOS paths (`/Users/cybermelon/.claude/`), causing them to fail silently.

This is a critical issue because:
1. **Issue #64** documented that `pre-pr-creation.sh` hook exists but doesn't trigger
2. Agent created PR without running compaction (organizational learning loss)
3. Multiple hooks provide critical safety features (crash recovery, pipeline enforcement)
4. Hooks are configured but ineffective due to path mismatch

## Investigation Findings

### Hooks That Exist

```bash
hooks/
├── bash-validator.sh           # Validates bash command safety
├── enforce-pipeline.sh         # Enforces workflow order (compaction before PR)
├── install-hooks.sh            # Installation script
├── log-orchestrator-action.sh  # Logs orchestrator actions
├── post-agent.sh               # Post-task cleanup
├── post-compact-orchestration.sh # Post-compaction validation
├── post-compaction.sh          # Compaction finalization
├── pre-agent.sh                # Pre-task validation
├── pre-edit.sh                 # Crash recovery logging (Issue #128)
├── pre-pr-creation.sh          # Compaction enforcement (Issue #64)
└── pre-task-spawn.sh           # Phase agent whitelisting
```

### Current Configuration (BROKEN)

`settings.local.json` lines 74-141 configure hooks with INCORRECT paths:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Task",
        "hooks": [
          {
            "type": "command",
            "command": "/home/cybermelon/.claude/hooks/pre-task-spawn.sh"  // ❌ Linux path
          },
          {
            "type": "command",
            "command": "/home/cybermelon/.claude/hooks/pre-agent.sh"  // ❌ Linux path
          }
        ]
      },
      // ... more hooks with /home/cybermelon path
    ]
  }
}
```

**Problem**: `/home/cybermelon/.claude/` does NOT exist on macOS. Correct path is `/Users/cybermelon/.claude/`.

### Impact Analysis

**Broken Hooks:**
1. ❌ `pre-task-spawn.sh` - Phase agent whitelisting NOT enforced (Issue #36)
2. ❌ `pre-agent.sh` - Agent pre-conditions NOT validated
3. ❌ `log-orchestrator-action.sh` - Actions NOT logged to `.orchestration/orchestrator-actions.xml`
4. ❌ `enforce-pipeline.sh` - Workflow order NOT enforced (Issue #64)
5. ❌ `post-agent.sh` - Post-task cleanup NOT executed
6. ❌ `pre-edit.sh` - Edit logging NOT active (crash recovery disabled)

**Consequences:**
- Organizational learning can be lost (PR created without compaction)
- Phase enforcement not working (agents spawn outside whitelist)
- Crash recovery breadcrumbs not created
- Action logging disabled (reduced visibility)

### Related Issues

- **Issue #64**: "Enforce compaction before PR creation - pre-pr-creation hook not triggered"
  - Hook exists but path is wrong
  - Agent created PR #127 without compaction
  - Organizational learning lost

- **Issue #128**: "Add Pre-Edit Logging for Crash Recovery"
  - Implemented `pre-edit.sh` hook
  - Documented in `hooks/README.md`
  - BUT hook not active due to missing configuration

- **Issue #36**: "Enforce strict phase-agent whitelisting"
  - Implemented `pre-task-spawn.sh` hook
  - Configured in settings but path is wrong
  - Whitelisting not enforced

## Solution Design

### Option 1: Fix Hook Paths in settings.local.json (RECOMMENDED)

**Approach**: Update all hook paths from `/home/cybermelon/.claude/` to `/Users/cybermelon/.claude/`.

**Pros:**
- Minimal change (path replacement)
- Hooks immediately active
- No new code needed

**Cons:**
- Hardcoded absolute paths (not portable)

**Implementation:**
```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Task",
        "hooks": [
          {
            "type": "command",
            "command": "/Users/cybermelon/.claude/hooks/pre-task-spawn.sh"
          },
          {
            "type": "command",
            "command": "/Users/cybermelon/.claude/hooks/pre-agent.sh"
          }
        ]
      },
      // ... update all other hooks
    ]
  }
}
```

### Option 2: Use Relative Paths with $HOME (BETTER)

**Approach**: Use `$HOME/.claude/hooks/...` for portability across environments.

**Pros:**
- Portable (works on Linux and macOS)
- No hardcoded usernames
- Future-proof

**Cons:**
- Need to verify Claude Code supports `$HOME` expansion

**Implementation:**
```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Task",
        "hooks": [
          {
            "type": "command",
            "command": "$HOME/.claude/hooks/pre-task-spawn.sh"
          }
        ]
      }
    ]
  }
}
```

### Option 3: Add Missing Hooks Configuration

**Issue**: `pre-edit.sh` hook is documented (Issue #128) but NOT configured in `settings.local.json`.

**Approach**: Add `pre-edit.sh` to Edit/Write/MultiEdit matchers.

**Implementation:**
```json
{
  "matcher": "Edit",
  "hooks": [
    {
      "type": "command",
      "command": "$HOME/.claude/hooks/log-orchestrator-action.sh"
    },
    {
      "type": "command",
      "command": "$HOME/.claude/hooks/pre-edit.sh"  // ← ADD THIS
    }
  ]
}
```

## Acceptance Criteria

### Primary Goal: Activate All Hooks

- [ ] All hook paths use correct macOS paths (`/Users/cybermelon/.claude/` or `$HOME/.claude/`)
- [ ] All existing hooks are properly configured in `settings.local.json`
- [ ] `pre-edit.sh` hook is added to Edit/Write/MultiEdit matchers
- [ ] Hook configuration is tested and verified working

### Validation Tests

```bash
# Test 1: Verify hook paths resolve
cd /Users/cybermelon/.claude
for hook in hooks/*.sh; do
  if [[ -x "$hook" ]]; then
    echo "✅ $hook is executable"
  else
    echo "❌ $hook NOT executable"
  fi
done

# Test 2: Verify settings.local.json has correct paths
grep -o "/home/cybermelon" settings.local.json && echo "❌ Old paths found" || echo "✅ No old paths"
grep -o "/Users/cybermelon" settings.local.json && echo "✅ macOS paths found" || echo "❌ No macOS paths"

# Test 3: Trigger pre-edit hook
cd worktrees/issue-132-activate-enforcement-hooks
export EDIT_FILE_PATH="test.txt"
bash /Users/cybermelon/.claude/hooks/pre-edit.sh
[[ -f .orchestration/edit-log.xml ]] && echo "✅ pre-edit hook works" || echo "❌ pre-edit hook failed"

# Test 4: Verify pre-pr-creation hook can be called
bash /Users/cybermelon/.claude/hooks/pre-pr-creation.sh --dry-run
```

### Hook Activation Checklist

**PreToolUse Hooks:**
- [ ] `pre-task-spawn.sh` - Task matcher
- [ ] `pre-agent.sh` - Task matcher
- [ ] `log-orchestrator-action.sh` - Write/Edit/MultiEdit/Bash matchers
- [ ] `enforce-pipeline.sh` - Bash matcher
- [ ] `pre-edit.sh` - Edit/Write/MultiEdit matchers (NEW)

**PostToolUse Hooks:**
- [ ] `post-agent.sh` - Task matcher

**Standalone Hooks (called by scripts):**
- [ ] `pre-pr-creation.sh` - Called by PR creation workflow
- [ ] `post-compaction.sh` - Called by compact-issue.sh
- [ ] `post-compact-orchestration.sh` - Called by compaction workflow

### Documentation Updates

- [ ] Update `hooks/README.md` with:
  - List of all active hooks
  - Configuration requirements
  - Testing procedures
- [ ] Update `docs/orchestration-enforcement-guide.md` with:
  - Hook activation status
  - Troubleshooting incorrect paths
- [ ] Add troubleshooting section for hook path issues

## Implementation Plan

### Phase 1: Fix Hook Paths (Immediate)

1. **Backup current settings**
   ```bash
   cp settings.local.json settings.local.json.backup
   ```

2. **Replace all Linux paths with macOS paths**
   ```bash
   sed -i.bak 's|/home/cybermelon/.claude/|/Users/cybermelon/.claude/|g' settings.local.json
   ```

3. **Verify replacement**
   ```bash
   grep "/home/cybermelon" settings.local.json  # Should return nothing
   grep "/Users/cybermelon" settings.local.json  # Should show updated paths
   ```

### Phase 2: Add Missing Hook Configuration

1. **Add pre-edit.sh to Edit matcher**
   - Locate Edit matcher in settings.local.json
   - Add pre-edit.sh hook entry
   - Repeat for Write and MultiEdit matchers

2. **Verify JSON validity**
   ```bash
   python3 -m json.tool settings.local.json > /dev/null && echo "✅ Valid JSON" || echo "❌ Invalid JSON"
   ```

### Phase 3: Testing and Validation

1. **Test each hook individually**
   ```bash
   # Test pre-task-spawn
   cd worktrees/issue-132-activate-enforcement-hooks
   bash /Users/cybermelon/.claude/hooks/pre-task-spawn.sh

   # Test log-orchestrator-action
   export TOOL_NAME="Bash"
   export TOOL_PARAMS='{"command": "echo test"}'
   bash /Users/cybermelon/.claude/hooks/log-orchestrator-action.sh

   # Test enforce-pipeline
   bash /Users/cybermelon/.claude/hooks/enforce-pipeline.sh
   ```

2. **Integration test: Create a dummy edit**
   - Edit a file in issue worktree
   - Verify `.orchestration/edit-log.xml` is created
   - Verify entry is logged correctly

3. **Integration test: Compaction enforcement**
   - Attempt `gh pr create` without compaction
   - Verify hook blocks the operation
   - Run compaction, verify PR creation succeeds

### Phase 4: Documentation

1. **Update hooks/README.md**
   - Add "Active Hooks" section listing all configured hooks
   - Add "Troubleshooting" section for path issues
   - Document testing procedures

2. **Create organizational learning artifact**
   - Document the path mismatch issue
   - Add to error patterns: "hook-path-mismatch"
   - Reference Issue #64 relationship

## Risk Assessment

### Risks

1. **Breaking Existing Workflow**
   - Risk: Hooks might block legitimate operations
   - Mitigation: Test hooks individually before enabling
   - Rollback: Keep backup of settings.local.json

2. **Hook Execution Failures**
   - Risk: Hooks might fail due to missing dependencies
   - Mitigation: Test each hook's dependencies (Python, xmllint, etc.)
   - Fallback: Hooks should be non-blocking where possible

3. **Performance Impact**
   - Risk: Multiple hooks on Edit might slow down operations
   - Mitigation: Profile hook execution time
   - Threshold: <100ms overhead acceptable

### Rollback Plan

```bash
# If hooks cause issues, restore backup
cp settings.local.json.backup settings.local.json

# Verify rollback
diff settings.local.json settings.local.json.backup
```

## Success Metrics

1. **Hook Activation**: All 11 hooks resolve to correct paths
2. **Pre-Edit Logging**: `.orchestration/edit-log.xml` created on file edits
3. **Compaction Enforcement**: `gh pr create` blocked without compaction
4. **Phase Agent Whitelisting**: Task spawns outside whitelist blocked
5. **Action Logging**: `.orchestration/orchestrator-actions.xml` populated
6. **Zero Organizational Learning Loss**: No PRs created without compaction

## References

- **Issue #64**: Compaction enforcement hook not triggered
- **Issue #128**: Pre-edit logging for crash recovery
- **Issue #36**: Phase agent whitelisting enforcement
- **CLAUDE.md**: Issue Orchestration Command Interpretation table
- **hooks/README.md**: Hook documentation
- **docs/orchestration-enforcement-guide.md**: Enforcement patterns

---

**Status**: Discussion
**Next Step**: Finalize specification → Spawn implement-agent
**Estimated Complexity**: Low (path replacement + configuration addition)
**Estimated Time**: 30 minutes (including testing)
