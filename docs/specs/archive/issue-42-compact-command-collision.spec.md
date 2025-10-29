# Implementation Specification: /compact command collision with system default

**Issue**: #42
**Created**: 2025-10-02
**Status**: Draft
**Last Sync**: 2025-10-02T03:18:00Z

## Overview

**Problem:** The `/compact` slash command for issue orchestration collides with a system default command in Claude Code, causing confusion and potential conflicts.

**Expected:** Rename the custom orchestration command to `/compact-issue` to avoid collision and maintain consistency with `/compact-issue` (already documented in some places).

**Investigation Findings:**
- Current command: `/compact` (defined in `~/.claude/commands/compact.sh` or similar)
- Collision: System has built-in `/compact` command for different purpose
- Documentation inconsistency: Some docs reference `/compact-issue` while implementation uses `/compact`
- Related files:
  - Command implementation: `~/.claude/commands/`
  - Documentation: `~/.claude/commands/prime_issue_orchestration.md`
  - CLAUDE.md orchestration table

## Acceptance Criteria

- [ ] Command file renamed from `compact.sh` to `compact-issue.sh`
- [ ] All documentation updated to reference `/compact-issue` instead of `/compact`
- [ ] CLAUDE.md orchestration command table updated
- [ ] prime_issue_orchestration.md references updated
- [ ] No remaining references to `/compact` in orchestration context
- [ ] Command invocation works correctly as `/compact-issue`

## Implementation Scope

### In Scope
- [ ] Rename command file: `compact.sh` → `compact-issue.sh`
- [ ] Update `~/.claude/CLAUDE.md` command table
- [ ] Update `~/.claude/commands/prime_issue_orchestration.md` references
- [ ] Search and update any other documentation mentioning `/compact` in orchestration context
- [ ] Verify command invocation after rename

### Out of Scope
- Changing functionality of the command itself
- Updating user's personal documentation or notes
- Creating aliases for backward compatibility

## Technical Requirements

### Files to Modify

1. **Command Implementation**
   ```bash
   # Rename file
   ~/.claude/commands/compact.sh → ~/.claude/commands/compact-issue.sh
   ```

2. **CLAUDE.md**
   - Update orchestration commands table
   - Change `/compact` → `/compact-issue` in command list
   - Verify consistency with other command names

3. **prime_issue_orchestration.md**
   - Update all references in behavioral patterns
   - Update phase automation sections
   - Update manual override command list

4. **Other Documentation**
   - Search for `/compact` mentions in orchestration context
   - Update to `/compact-issue`
   - Preserve any references to system `/compact` command

### Search Strategy

```bash
# Find all references to /compact in documentation
grep -r "/compact" ~/.claude/commands/*.md ~/.claude/CLAUDE.md

# Find references in shell scripts
grep -r "compact.sh" ~/.claude/commands/
grep -r "/compact" ~/.claude/scripts/
```

## Dependencies

### Internal Dependencies
- Command infrastructure expects commands in `~/.claude/commands/`
- Slash command system maps `/command-name` to `command-name.sh`
- No code dependencies on specific command name

### External Dependencies
- None - purely internal rename

## Implementation Plan

### Phase 1: Verification
1. Confirm current command file location
2. Identify all documentation files referencing `/compact`
3. Verify no code dependencies on exact command name

### Phase 2: Rename
1. Rename `compact.sh` to `compact-issue.sh`
2. Test command invocation: `/compact-issue`

### Phase 3: Documentation Updates
1. Update CLAUDE.md command table
2. Update prime_issue_orchestration.md references
3. Update any other found references

### Phase 4: Validation
1. Test `/compact-issue` command invocation
2. Verify no broken references in documentation
3. Confirm `/compact` no longer invokes custom command

## Validation Criteria

### Manual Testing
- [ ] `/compact-issue` command executes successfully
- [ ] `/compact` does not invoke renamed command (uses system default)
- [ ] Documentation reads consistently with new command name

### Documentation Review
- [ ] All orchestration docs reference `/compact-issue`
- [ ] No orphaned references to old `/compact` command
- [ ] Command table in CLAUDE.md accurate

## Risk Assessment

### Low Risk
- **Simple Rename**: File rename with documentation updates, no functional changes
  - *Mitigation*: Test command invocation before committing
- **User Habit Change**: Users accustomed to `/compact` need to use `/compact-issue`
  - *Mitigation*: Clear documentation, straightforward command name

## Documentation Requirements

- [ ] Update CLAUDE.md orchestration commands section
- [ ] Update prime_issue_orchestration.md behavioral patterns
- [ ] Update any command reference documentation
- [ ] Note: CHANGELOG update if applicable

## Definition of Done

- [ ] Command file renamed successfully
- [ ] `/compact-issue` command works correctly
- [ ] All documentation references updated
- [ ] No orphaned `/compact` references in orchestration context
- [ ] Manual testing confirms functionality unchanged
- [ ] No regressions in command invocation system

---

## DEBATE MARKERS

<!-- No debate markers needed - straightforward rename -->

---

## Implementation Notes

<!-- Notes and decisions made during implementation -->

## Divergences from Spec

<!-- Track any deviations from original specification during implementation -->

<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->
