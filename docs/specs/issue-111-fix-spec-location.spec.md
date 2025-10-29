# Implementation Specification: Fix Spec Location Enforcement

**Issue**: #111
**Created**: 2025-10-20
**Status**: Draft - Awaiting Finalization
**Last Sync**: 2025-10-20T00:00:00Z

## Overview

Enforce correct spec file location (`docs/specs/issue-{N}-{slug}.spec.md`) by preventing agents from bypassing script-based spec creation and directly using Write tool to create specs in `.orchestration/`.

## Problem

Agents continue to create specification files in `.orchestration/spec.md` instead of the correct `docs/specs/issue-{N}-{slug}.spec.md` location, despite Issue #97 implementing validation and documentation.

### Evidence

**Active Violations**:
- Main repository has `.orchestration/spec.md` (should not exist)
- Issue #106 worktree has `.orchestration/spec.md` instead of `docs/specs/issue-106-*.spec.md`
- Session logs reference wrong path: `.orchestration/spec.md`

**Root Cause**:
Agents are bypassing `spec.sh` script and creating spec files directly with Write tool:
```python
Write(
    file_path=".orchestration/spec.md",  # WRONG
    content="..."
)
```

Instead of delegating to script:
```bash
Bash(command="~/.claude/scripts/spec.sh")  # CORRECT
```

### Impact

- **Version control loss**: Specs in `.orchestration/` aren't tracked in worktree commits
- **No documentation history**: Specs don't merge to main with PRs
- **Validation bypassed**: Script validation never runs
- **Regression**: Recent issues (106, 104) using old incorrect pattern
- **User expectation violated**: User requested specs in docs for history preservation

## Solution

Strengthen enforcement at multiple layers to prevent direct spec file creation:

### 1. Agent Definition Updates

**Update `agents/spec-agent.md`** to explicitly prohibit direct file creation:
- Add WARNING block before spec creation instructions
- Emphasize script delegation is mandatory
- Include anti-pattern examples showing what NOT to do

### 2. Command Documentation Updates

**Update `/spec` command documentation** in `commands/spec.md`:
- Add section on why script delegation is required
- Show correct vs incorrect patterns clearly
- Reference validation enforcement

### 3. Runtime Validation Enhancement

**Strengthen validation in `scripts/spec.sh`**:
- Add check for existing `.orchestration/spec.md` at start
- If found, offer migration to correct location
- Fail fast with clear error message

**Add validation to `scripts/spec-create-agent.sh`**:
- Verify spec created at expected path
- Check no spec exists in `.orchestration/`
- Log validation results

### 4. Session Log Template Update

**Update session-log.xml template** to make path more obvious:
- Include comment showing correct pattern
- Add validation checkpoint for spec location

### 5. Documentation Updates

**Update `docs/orchestration/issue-orchestration-architecture.md`**:
- Add section on spec location enforcement
- Document the validation workflow
- Explain why scripts are required

## Acceptance Criteria

### AC1: No Direct Spec Creation Allowed
- [ ] `agents/spec-agent.md` updated with explicit prohibition
- [ ] WARNING block added before spec creation section
- [ ] Anti-pattern examples included (showing what NOT to do)
- [ ] Script delegation emphasized as mandatory

**Verification**: Read agent definition and confirm prohibition is clear and prominent.

### AC2: Script Validation Enhanced
- [ ] `scripts/spec.sh` checks for `.orchestration/spec.md` at start
- [ ] If found, offers migration to correct location
- [ ] Fails with clear error if spec in wrong location
- [ ] `scripts/spec-create-agent.sh` validates spec location after creation

**Verification**:
- Run script with existing `.orchestration/spec.md` - should detect and offer migration
- Create spec via script - should create in `docs/specs/` only

### AC3: Command Documentation Updated
- [ ] `commands/spec.md` has section on script delegation requirement
- [ ] Shows correct vs incorrect patterns
- [ ] References validation enforcement
- [ ] Links to spec location documentation

**Verification**: Read command docs and confirm script delegation is clearly explained.

### AC4: Session Log Template Enhanced
- [ ] Template includes comment showing correct spec path pattern
- [ ] Validation checkpoint added for spec location verification

**Verification**: New session logs have clear path expectations.

### AC5: Cleanup Existing Violations
- [ ] Delete `.orchestration/spec.md` from main repo
- [ ] Move active worktree specs to correct location
- [ ] Update session logs to reference correct paths

**Verification**:
```bash
# No specs in .orchestration/
find . -path "*/.orchestration/spec.md" -o -path "*/.orchestration/SPEC.md"
# Expected: No results

# All specs in docs/specs/
find worktrees -name "issue-*.spec.md" | grep -v "docs/specs"
# Expected: No results (all should be under docs/specs/)
```

### AC6: Documentation Complete
- [ ] Issue orchestration docs explain spec location enforcement
- [ ] Validation workflow documented
- [ ] Troubleshooting guide includes spec location issues

**Verification**: Docs clearly explain why and how spec location is enforced.

## Implementation Scope

### In Scope
- Agent definition updates (spec-agent.md)
- Script validation enhancement (spec.sh, spec-create-agent.sh)
- Command documentation updates (spec.md)
- Session log template updates
- Architecture documentation updates
- Cleanup of existing violations

### Out of Scope
- Creating new validation hooks (future enhancement)
- Automated file write blocking (future enhancement)
- Retroactive fixing of archived specs
- Changes to other phase agents (unless they reference spec creation)

## Technical Architecture

### Validation Flow

```
User requests spec creation
       ↓
Agent receives request
       ↓
[CHECK] Does agent definition allow direct Write?
       ↓ NO - must use script
Bash(command="~/.claude/scripts/spec.sh")
       ↓
[SCRIPT VALIDATION #1] Check for .orchestration/spec.md
       ↓ If exists → offer migration
       ↓ If not exists → continue
[COMPUTE] Spec path: docs/specs/issue-{N}-{slug}.spec.md
       ↓
[CREATE] Write spec file
       ↓
[SCRIPT VALIDATION #2] Verify spec at expected path
       ↓
[SCRIPT VALIDATION #3] Verify NO spec in .orchestration/
       ↓
[UPDATE] session-log.xml with correct path
       ↓
SUCCESS
```

### Migration Workflow (for existing violations)

```bash
# For active worktrees with specs in wrong location
cd worktrees/issue-{N}

# 1. Check current location
if [ -f ".orchestration/spec.md" ]; then
    # 2. Compute correct location
    ISSUE_NUM=$(basename $(pwd) | grep -o '^issue-[0-9]*' | cut -d- -f2)
    ISSUE_SLUG=$(basename $(pwd) | sed 's/^issue-[0-9]*-//')
    CORRECT_PATH="docs/specs/issue-${ISSUE_NUM}-${ISSUE_SLUG}.spec.md"

    # 3. Create directory if needed
    mkdir -p docs/specs

    # 4. Move spec
    mv .orchestration/spec.md "$CORRECT_PATH"

    # 5. Update session-log.xml
    sed -i.bak "s|.orchestration/spec.md|$CORRECT_PATH|g" .context/session-log.xml

    echo "Migrated spec to $CORRECT_PATH"
fi
```

## Testing Strategy

### Test 1: Direct Creation Blocked (Documentation Test)
```bash
# Verify agent definition prohibits direct creation
grep -A 5 "NEVER.*Write.*spec" agents/spec-agent.md
# Expected: Find clear prohibition

# Verify examples of anti-patterns
grep -A 3 "❌" agents/spec-agent.md | grep -i spec
# Expected: Find anti-pattern examples
```

### Test 2: Script Validation
```bash
# Create test worktree
git worktree add -b test-spec-validation worktrees/test-spec-validation main
cd worktrees/test-spec-validation

# Simulate wrong location
mkdir -p .orchestration
echo "test" > .orchestration/spec.md

# Run spec script - should detect and warn
bash ~/.claude/scripts/spec.sh
# Expected: Error or migration offer

# Cleanup
cd ../..
git worktree remove worktrees/test-spec-validation --force
git branch -D test-spec-validation
```

### Test 3: Correct Creation
```bash
# Create test worktree
git worktree add -b test-spec-correct worktrees/issue-999-test main
cd worktrees/issue-999-test

# Run spec script
bash ~/.claude/scripts/spec.sh

# Verify location
ls docs/specs/issue-999-*.spec.md
# Expected: File exists

ls .orchestration/spec.md 2>/dev/null
# Expected: File NOT exists (no such file)

# Cleanup
cd ../..
git worktree remove worktrees/issue-999-test --force
git branch -D test-spec-correct
```

### Test 4: Migration Workflow
```bash
# For each active worktree with wrong spec location
# Run migration and verify
# (Manual test during implementation)
```

## Security Considerations

- No security impact - pure path enforcement
- Prevents accidental data loss (specs in untracked locations)

## Performance Considerations

- Minimal performance impact (additional validation checks)
- Migration is one-time operation
- Validation adds <100ms to spec creation

## Rollback Plan

If enforcement causes issues:
1. Revert agent definition changes
2. Revert script validation additions
3. Keep migrated specs in correct location (no rollback needed for migration)
4. Investigate and adjust enforcement strategy

## Success Metrics

After deployment:
- Zero specs created in `.orchestration/` directory
- All new specs in `docs/specs/issue-{N}-{slug}.spec.md` pattern
- No agent bypasses script delegation
- Session logs always reference correct paths

## Related Issues

- #97 - Fix spec location inconsistency (original fix, but enforcement insufficient)
- #94 - Architectural changelog (first issue to deviate to `.orchestration/SPEC.md`)
- #106 - Current active issue with spec in wrong location

## Implementation Notes

**Enforcement Strategy**:
- Documentation-first: Make it crystal clear in agent definitions
- Validation-second: Scripts catch violations
- Future: Consider pre-write hooks for automated blocking

**Communication**:
- Agents must understand WHY script delegation is required
- Documentation must show correct patterns prominently
- Anti-patterns should be obvious and well-marked

**Migration Philosophy**:
- Fix active violations immediately
- Don't retroactively fix archived specs (not worth effort)
- Focus on preventing future violations

## Debate Markers

None - specification is straightforward enforcement of existing pattern.
