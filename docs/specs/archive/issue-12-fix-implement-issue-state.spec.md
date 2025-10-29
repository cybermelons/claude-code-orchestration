# Issue #12: Fix Issue State-Aware Loading for /issue-load Command

## Overview
The `/issue-load` command fails to handle different issue states correctly, causing context loading errors and attempted orchestration on completed issues.

## Problem Statement

### Current Failures
1. **Closed/Merged Issues**: Attempts orchestration on completed issues (e.g., issue #10)
2. **Missing Context**: Existing worktrees without `.context/` fall back to wrong session logs
3. **Wrong Working Directory**: `compute-state.py` runs from incorrect directory, finds main repo's session log

### Root Causes
- `issue-load.sh` doesn't validate GitHub issue state before attempting orchestration
- Missing `.context/session-log.xml` validation when resuming existing worktrees
- `compute-state.py` called from wrong working directory in issue-load.sh

## Acceptance Criteria

- [ ] Closed/merged issues show read-only review mode, no orchestration attempt
- [ ] Missing `.context/` directories are properly initialized from template
- [ ] `compute-state.py` always finds correct session log for the worktree
- [ ] Backwards compatible with existing open issues
- [ ] Clear user feedback for all states (open, closed, missing context)
- [ ] No regression in existing orchestration workflows

## Implementation Specification

### 1. GitHub Issue State Validation

**Location**: `~/.claude/commands/issue-load.sh` (before line 35)

Add state detection after fetching issue data:

```bash
# After fetching issue (line 19-23), before worktree check (line 35)
ISSUE_STATE=$(jq -r '.state' /tmp/issue-$ISSUE_NUMBER.json)

if [ "$ISSUE_STATE" = "CLOSED" ] || [ "$ISSUE_STATE" = "MERGED" ]; then
    echo "⚠️  Issue #$ISSUE_NUMBER is closed/merged"

    # Check if worktree exists for review
    if git worktree list | grep -q "issue-$ISSUE_NUMBER"; then
        # Extract title and create slug (reuse existing logic)
        ISSUE_TITLE=$(jq -r '.title' /tmp/issue-$ISSUE_NUMBER.json)
        SLUG=$(echo "$ISSUE_TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-\|-$//g' | cut -c1-30 | sed 's/-[^-]*$//')
        if [ ${#SLUG} -lt 5 ]; then
            SLUG=$(echo "$ISSUE_TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-\|-$//g' | cut -c1-20)
        fi
        WORKTREE_PATH="worktrees/issue-$ISSUE_NUMBER-$SLUG"

        echo "📂 Worktree exists at: $WORKTREE_PATH"
        echo "📋 Available for review only (no orchestration)"

        cd "$WORKTREE_PATH"

        # Look for compaction artifacts
        if ls docs/specs/iss-$ISSUE_NUMBER-*.spec.md 2>/dev/null; then
            echo "📄 Spec available: $(ls docs/specs/iss-$ISSUE_NUMBER-*.spec.md)"
        fi

        echo ""
        echo "ℹ️  This issue has been completed and compacted."
        echo "    Use /cleanup to remove worktree when done reviewing."
    else
        echo "❌ No worktree found. Issue was likely completed elsewhere."
    fi

    rm -f /tmp/issue-$ISSUE_NUMBER.json
    exit 0
fi
```

### 2. Context Validation for Existing Worktrees

**Location**: `~/.claude/commands/issue-load.sh` (lines 36-44)

Replace the existing worktree resume section with validation:

```bash
# Check if worktree already exists
if git worktree list | grep -q "issue-$ISSUE_NUMBER"; then
    echo "Resuming existing worktree for issue #$ISSUE_NUMBER"

    # Extract title and slug (needed for context initialization)
    ISSUE_TITLE=$(jq -r '.title' /tmp/issue-$ISSUE_NUMBER.json)
    SLUG=$(echo "$ISSUE_TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-\|-$//g' | cut -c1-30 | sed 's/-[^-]*$//')
    if [ ${#SLUG} -lt 5 ]; then
        SLUG=$(echo "$ISSUE_TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-\|-$//g' | cut -c1-20)
    fi
    WORKTREE_PATH="worktrees/issue-$ISSUE_NUMBER-$SLUG"

    cd "$WORKTREE_PATH"

    # Ensure .context directory and session-log.xml exist
    if [ ! -f .context/session-log.xml ]; then
        echo "⚠️  Missing session context - initializing..."
        mkdir -p .context
        cp ~/.claude/templates/session-log.xml .context/session-log.xml

        # Replace template variables
        sed -i "s/{{ISSUE_NUMBER}}/$ISSUE_NUMBER/g" .context/session-log.xml
        sed -i "s/{{ISSUE_SLUG}}/$SLUG/g" .context/session-log.xml
        sed -i "s/{{INIT_TIMESTAMP}}/$(date -u +"%Y-%m-%dT%H:%M:%SZ")/g" .context/session-log.xml
        sed -i "s|{{WORKTREE_PATH}}|$WORKTREE_PATH|g" .context/session-log.xml

        echo "✅ Session context initialized"
    fi

    echo "Switched to: $PWD"
    echo "Session log: .context/session-log.xml"
    echo ""
    echo "Run: /spec to create or review implementation specification"
    exit 0
fi
```

### 3. Fix compute-state.py Working Directory

**Location**: `~/.claude/commands/issue-load.sh` (lines 76-95)

Update the orchestration activation section to ensure correct working directory:

```bash
# Load orchestration context and activate Claude as orchestrator
echo ""
echo "✅ Issue #$ISSUE_NUMBER orchestration ready"
echo "📂 Worktree: $WORKTREE_PATH"
echo "📋 Session log: .context/session-log.xml"
echo ""
echo "🔄 Activating Claude as issue orchestrator..."
echo ""
echo "Claude: You are now the active orchestrator for Issue #$ISSUE_NUMBER"
echo ""
echo "Current session state:"

# CRITICAL: Ensure we're in the worktree directory before calling compute-state.py
cd "$WORKTREE_PATH" && ~/.claude/scripts/compute-state.py 2>/dev/null | python3 -c "
import json, sys
try:
    state = json.load(sys.stdin)
    print(f\"  Phase: {state.get('current_phase', 'discussion')}\")
    print(f\"  Spec: {state.get('spec_status', 'none')}\")
    print(f\"  Tasks: {state.get('completion_metrics', {}).get('tasks_completed', 0)} completed, {state.get('completion_metrics', {}).get('tasks_pending', 0)} pending\")
except:
    print('  Phase: discussion (new session)')
    print('  Spec: none')
    print('  Tasks: 0 completed, 0 pending')
"
```

## Test Cases

### Test 1: Closed Issue with Existing Worktree
```bash
# Issue #10 is closed/merged with existing worktree
/issue-load 10
# Expected: Read-only review mode, show spec location, no orchestration
```

### Test 2: Open Issue with Missing Context
```bash
# Remove .context/ from an open issue worktree
rm -rf worktrees/issue-15-*/.context
/issue-load 15
# Expected: Initialize .context/, resume orchestration normally
```

### Test 3: New Open Issue
```bash
# Create orchestration for new issue
/issue-load 20
# Expected: Create worktree, initialize context, start orchestration
```

### Test 4: Closed Issue Without Worktree
```bash
# Issue #5 is closed, no worktree exists
/issue-load 5
# Expected: Inform user issue is closed, no worktree available
```

### Test 5: compute-state.py Directory Validation
```bash
# Run from different directory
cd /tmp && /issue-load 12
# Expected: compute-state.py runs from correct worktree, finds right session log
```

## Risk Assessment

**Low Risk**:
- Changes isolated to `issue-load.sh` script
- Backwards compatible with existing workflows
- Graceful fallbacks for edge cases
- No changes to core orchestration logic

**Mitigations**:
- Test with various issue states before deployment
- Keep original script as backup during testing
- Validate with existing active orchestrations

## Implementation Order

1. **Phase 1**: Add GitHub issue state validation (prevents orchestration on closed issues)
2. **Phase 2**: Add context validation for existing worktrees (fixes missing .context/)
3. **Phase 3**: Fix compute-state.py working directory (ensures correct session log)
4. **Phase 4**: Comprehensive testing with all scenarios
5. **Phase 5**: Update documentation if needed

## Success Metrics

- Zero context loading errors when running `/issue-load`
- Correct behavior for all issue states (open, closed, merged)
- No regression in existing orchestration workflows
- Clear user messaging for all scenarios
- Successful parallel orchestration of multiple issues

## Implementation Notes

**Artifact Detection Pattern:**
- **Implementation**: Uses `docs/specs/iss-$ISSUE_NUMBER-*.spec.md` pattern as specified
- **Fallback**: Shows session log if available in `.context/` for debugging
- **Resolution**: Implementation matches specification exactly

## Notes

- The fix maintains backwards compatibility with existing orchestrations
- Closed issues are handled gracefully with review-only mode
- Missing context directories are automatically initialized
- Working directory issues are resolved with explicit `cd` commands
- All changes are contained within the `issue-load.sh` script for easy rollback if needed
- One minor spec divergence documented and resolved through spec update

---
**Status**: FINALIZED - Implementation complete and validated
**Created**: 2025-09-30T07:00:00Z
**Finalized**: 2025-09-30T19:05:00Z
**Author**: Claude (Issue #12 Orchestrator)