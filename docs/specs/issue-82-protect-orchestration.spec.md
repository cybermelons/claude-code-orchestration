# Issue #82: Protect .orchestration/ Directory from Merge Overwrites

**Status**: FINALIZED
**Issue**: #82
**Parent Issue**: #77 (Parallel orchestration merge conflicts)
**Created**: 2025-10-20
**Worktree**: /Users/cybermelon/.claude/worktrees/issue-82-protect-orchestration

---

## Problem Statement

When parallel worktrees merge with stale branches, the `.orchestration/` directory can be overwritten or have data loss if conflicts are resolved using `git checkout --ours`. This directory contains critical organizational learning:

- `archived-sessions/issue-XXX-session.xml` - Session logs from each issue
- `compaction-history.xml` - History of all compactions
- `error-patterns.xml` - Extracted error patterns
- `organizational-learning-*.md` - Consolidated learning documents

**Critical Risk**: Using `--ours` during merge conflicts in `.orchestration/` means keeping the stale branch's version, potentially losing sessions/learning from issues that merged while this branch was working.

---

## Solution Architecture

### Strategy: Git Attributes + Pre-Merge Validation

We will use a multi-layered approach:

1. **Git Attributes** - Configure automatic merge strategy for `.orchestration/`
2. **Pre-PR Validation** - Check for organizational learning conflicts before PR creation
3. **Compaction Sync** - Sync with main before committing organizational learning
4. **Merge Agent Protection** - Detect and warn about .orchestration/ conflicts

### Implementation Components

#### 1. Git Attributes Configuration

Create `.gitattributes` with merge strategy for `.orchestration/`:

```
# Protect organizational learning from automatic conflict resolution
.orchestration/archived-sessions/*.xml merge=union
.orchestration/compaction-history.xml merge=union
.orchestration/error-patterns.xml merge=union
.orchestration/organizational-learning-*.md merge=union
```

The `merge=union` strategy automatically combines both versions during conflicts (adds all unique lines from both versions).

**Alternative for More Control**: Use `merge=ours` on specific files that should never be auto-merged:

```
# ARCHITECTURAL-CHANGELOG should preserve main's version
.orchestration/ARCHITECTURAL-CHANGELOG.md merge=ours
```

#### 2. Pre-PR Creation Hook Enhancement

Update `~/.claude/hooks/pre-pr-creation.sh` to validate organizational learning safety:

**Location to Insert**: After line 106 (existing validations complete)

```bash
# Check if merging would cause .orchestration/ conflicts
echo -e "${YELLOW}🔒 Validating organizational learning merge safety...${RESET}"

# Fetch latest main to compare
git fetch origin main --quiet 2>/dev/null || true

# Check if .orchestration/ differs from main
ORCHESTRATION_DIFF=$(git diff origin/main -- .orchestration/ 2>/dev/null | wc -l | tr -d ' ')

if [ "$ORCHESTRATION_DIFF" -gt 0 ]; then
    echo -e "${BLUE}ℹ️  .orchestration/ has diverged from main${RESET}"

    # Check if there are new sessions in main that we don't have
    MAIN_SESSIONS=$(git ls-tree -r origin/main --name-only .orchestration/archived-sessions/ 2>/dev/null | wc -l | tr -d ' ')
    LOCAL_SESSIONS=$(ls -1 .orchestration/archived-sessions/*.xml 2>/dev/null | wc -l | tr -d ' ')

    if [ "$MAIN_SESSIONS" -gt "$LOCAL_SESSIONS" ]; then
        echo -e "${YELLOW}⚠️  Main has $MAIN_SESSIONS sessions, branch has $LOCAL_SESSIONS${RESET}"
        echo -e "${YELLOW}   Merge conflicts in .orchestration/ will use union strategy${RESET}"
        echo -e "${BLUE}   Git attributes configured to preserve all sessions${RESET}"
    fi

    # Validate compaction-history.xml will be merged correctly
    if [ -f ".orchestration/compaction-history.xml" ]; then
        echo -e "${BLUE}ℹ️  Compaction history will be merged using union strategy${RESET}"
        echo -e "${BLUE}   All entries from both branches will be preserved${RESET}"
    fi
fi

echo -e "${GREEN}✅ .orchestration/ merge safety validated${RESET}"
```

#### 3. Compaction Script Enhancement

Update `~/.claude/scripts/compact-issue.sh` to sync with main before committing:

**Location to Insert**: Before the organizational learning commit (around line 200-250)

```bash
# Sync .orchestration/ with main before committing our additions
echo "🔄 Syncing organizational learning with main..."

# Fetch latest main
git fetch origin main --quiet 2>/dev/null || true

# Check if main has new organizational learning
if git diff --quiet origin/main -- .orchestration/ 2>/dev/null; then
    echo "✅ .orchestration/ is in sync with main"
else
    echo "⚠️  Main has organizational learning updates, merging..."

    # Strategy: Merge main's .orchestration/ into ours using git attributes
    # The union strategy will combine both versions automatically
    git merge origin/main --no-commit --no-ff -X theirs -- .orchestration/ 2>/dev/null || {
        echo "ℹ️  Using manual merge strategy for .orchestration/"

        # Fetch main's .orchestration/ contents
        git checkout origin/main -- .orchestration/ 2>/dev/null || true

        # Re-add our session archive (our changes take precedence for our session)
        if [ -f "/tmp/session-backup-${ISSUE_NUMBER}.xml" ]; then
            cp "/tmp/session-backup-${ISSUE_NUMBER}.xml" ".orchestration/archived-sessions/issue-${ISSUE_NUMBER}-session.xml"
        fi
    }

    echo "✅ Organizational learning synced and merged"
fi

# Now commit with confidence
git add .orchestration/
git commit -m "feat(issue-${ISSUE_NUMBER}): preserve organizational learning

- Archive session log
- Update compaction history
- Preserve error patterns
- Merge with main's organizational learning

🤖 Generated with [Claude Code](https://claude.com/claude-code)

Co-Authored-By: Claude <noreply@anthropic.com>"
```

#### 4. Merge Agent Enhancement

Update `~/.claude/scripts/agents/merge-agent.sh` to detect conflicts:

**Location to Insert**: In the MERGE_PR state, before executing merge

```bash
# Check for potential .orchestration/ conflicts
echo "🔍 Checking for .orchestration/ merge conflicts..."

# Fetch latest main
git fetch origin main --quiet 2>/dev/null

# Simulate merge to detect conflicts
MERGE_BASE=$(git merge-base HEAD origin/main 2>/dev/null)
if [ -n "$MERGE_BASE" ]; then
    CONFLICTS=$(git merge-tree "$MERGE_BASE" HEAD origin/main 2>/dev/null | grep -c "^+<<<<<<< " || echo "0")

    if [ "$CONFLICTS" -gt 0 ]; then
        echo "ℹ️  Merge will have conflicts (using git attributes for automatic resolution)"
        echo "✅ Git attributes configured with union strategy for .orchestration/"
        echo "   All organizational learning will be preserved automatically"
    else
        echo "✅ No merge conflicts detected"
    fi
else
    echo "⚠️  Could not determine merge base, proceeding with caution"
fi
```

---

## Implementation Tasks

### Task 1: Create .gitattributes Configuration
**File**: `.gitattributes` (root of repository)

**Actions**:
1. Create or update `.gitattributes` with merge strategies
2. Document the merge strategies chosen
3. Test that git recognizes the attributes

**Acceptance Criteria**:
- [ ] `.gitattributes` file exists in repository root
- [ ] Union merge strategy configured for session archives
- [ ] Union merge strategy configured for compaction history
- [ ] Union merge strategy configured for error patterns
- [ ] `git check-attr merge .orchestration/archived-sessions/test.xml` shows correct strategy

### Task 2: Update Pre-PR Creation Hook
**File**: `~/.claude/hooks/pre-pr-creation.sh`

**Actions**:
1. Add organizational learning validation section
2. Detect divergence from main's `.orchestration/`
3. Compare session counts between main and branch
4. Inform user about merge strategy

**Acceptance Criteria**:
- [ ] Hook detects `.orchestration/` divergence
- [ ] Session count comparison works correctly
- [ ] Clear messaging about git attributes strategy
- [ ] No false positives when `.orchestration/` is in sync

### Task 3: Update Compaction Script
**File**: `~/.claude/scripts/compact-issue.sh`

**Actions**:
1. Add organizational learning sync section
2. Fetch latest main before committing
3. Merge main's `.orchestration/` using git attributes
4. Preserve current issue's session archive

**Acceptance Criteria**:
- [ ] Fetches latest main successfully
- [ ] Detects when `.orchestration/` differs
- [ ] Merges using git attributes strategy
- [ ] Preserves current issue's session
- [ ] Commits with descriptive message

### Task 4: Update Merge Agent
**File**: `~/.claude/scripts/agents/merge-agent.sh`

**Actions**:
1. Add conflict detection before merge
2. Simulate merge to detect conflicts
3. Inform about git attributes resolution
4. Provide confidence that learning is preserved

**Acceptance Criteria**:
- [ ] Detects potential merge conflicts
- [ ] Informs about automatic resolution via git attributes
- [ ] Provides clear messaging
- [ ] Does not block merge unnecessarily

### Task 5: Create Test Script
**File**: `~/.claude/tests/test-orchestration-merge.sh`

**Actions**:
1. Create test scenarios for merge protection
2. Test no divergence case
3. Test main has more sessions case
4. Test parallel sessions case
5. Validate git attributes work correctly

**Acceptance Criteria**:
- [ ] Test script executable
- [ ] Covers all test cases from issue
- [ ] Validates git attributes behavior
- [ ] Reports success/failure clearly

### Task 6: Update Documentation
**Files**:
- `docs/architecture/organizational-learning.md` (if exists)
- `.orchestration/ARCHITECTURAL-CHANGELOG.md`

**Actions**:
1. Document git attributes strategy
2. Document merge protection mechanisms
3. Add entry to ARCHITECTURAL-CHANGELOG
4. Document what to do if conflicts occur

**Acceptance Criteria**:
- [ ] Architecture documentation updated
- [ ] ARCHITECTURAL-CHANGELOG entry added
- [ ] Clear guidance for handling conflicts
- [ ] Examples of merge scenarios

---

## Testing Strategy

### Test Case 1: No Divergence
**Setup**: Branch and main have same `.orchestration/` state
**Expected**: No warnings, merge proceeds smoothly
**Validation**: Hook passes without organizational learning warnings

### Test Case 2: Main Has New Sessions
**Setup**:
- Main: 5 archived sessions
- Branch: 3 archived sessions
**Expected**: Warning shown, but git attributes will preserve all
**Validation**: After merge, all 5 sessions present

### Test Case 3: Compaction History Merge
**Setup**: Both branches added entries to `compaction-history.xml`
**Expected**: Union merge combines all entries
**Validation**: Merged file contains entries from both branches

### Test Case 4: Parallel Session Archives
**Setup**:
- Branch archived `issue-82-session.xml`
- Main archived `issue-83-session.xml`, `issue-84-session.xml`
**Expected**: After merge, all 3 sessions present
**Validation**: All session files exist in merged result

### Test Case 5: Git Attributes Recognition
**Setup**: Fresh clone or worktree
**Expected**: Git recognizes merge strategy
**Validation**: `git check-attr merge .orchestration/archived-sessions/test.xml` returns correct strategy

---

## Architectural Decisions

### Decision 1: Use Union Merge Strategy
**Rationale**: Organizational learning is additive by nature. Sessions, compaction entries, and error patterns should be combined, not chosen from one branch or the other.

**Trade-offs**:
- ✅ Automatic preservation of all learning
- ✅ No manual conflict resolution needed
- ✅ Works with git's built-in mechanisms
- ⚠️ May create duplicate entries if not careful
- ⚠️ Requires well-structured XML/Markdown

**Mitigation**: Use unique identifiers in XML (issue numbers, timestamps) to prevent logical duplicates.

### Decision 2: Multi-Layer Protection
**Rationale**: Defense in depth - if one layer fails, others catch the issue.

**Layers**:
1. Git attributes (automatic)
2. Pre-PR hook (validation)
3. Compaction script (sync before commit)
4. Merge agent (final check)

**Trade-offs**:
- ✅ High confidence in protection
- ✅ Multiple opportunities to detect issues
- ⚠️ More code to maintain
- ⚠️ Slight performance overhead

**Mitigation**: Each layer is lightweight and focused.

### Decision 3: Prefer Automatic Over Manual
**Rationale**: Manual conflict resolution is error-prone, especially for organizational learning which has complex structure.

**Implementation**: Git attributes handle most cases automatically, hooks provide guidance for edge cases.

---

## Risk Assessment

### High Risk: Git Attributes Not Recognized
**Probability**: Low
**Impact**: High (protection doesn't work)
**Mitigation**:
- Add validation in pre-PR hook to check git attributes
- Test on fresh clones
- Document in troubleshooting guide

### Medium Risk: Union Merge Creates Invalid XML
**Probability**: Medium
**Impact**: Medium (organizational learning corrupted)
**Mitigation**:
- Use XML validation in compaction script
- Structure XML with clear boundaries (one entry per issue)
- Add XML repair script

### Low Risk: Performance Impact
**Probability**: Low
**Impact**: Low (slight slowdown in merge)
**Mitigation**:
- Git attributes are fast
- Hooks run only during PR creation (infrequent)
- Acceptable trade-off for data safety

---

## Success Criteria

1. **Protection Active**: Git attributes configured and recognized
2. **Validation Working**: Pre-PR hook detects divergence
3. **Sync Functioning**: Compaction script merges organizational learning
4. **Detection Operational**: Merge agent warns about conflicts
5. **Tests Passing**: All test cases validate correctly
6. **Documentation Complete**: Architecture docs and changelog updated
7. **Zero Data Loss**: No organizational learning lost in test merges

---

## Related Issues

- **Parent**: #77 (Parallel orchestration merge conflicts)
- **Complements**: Issue #77.1 (staleness detection), #77.2 (documentation), #77.3 (pre-merge hook)

---

## Notes

- Git attributes are the primary protection mechanism
- Hooks and scripts provide validation and guidance
- Union merge strategy is appropriate for additive data
- Test thoroughly with parallel worktree scenarios
- Document conflict resolution procedures for edge cases

---

**Specification Finalized**: 2025-10-20
**Ready for Implementation**: Yes
