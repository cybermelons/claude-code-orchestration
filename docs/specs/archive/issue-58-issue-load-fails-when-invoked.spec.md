# Implementation Specification: /issue-load fails when invoked via SlashCommand - prime_issue_orchestration.md confusion

**Issue**: #58
**Created**: 2025-10-03
**Status**: Draft
**Last Sync**: 2025-10-03T16:06:00Z

## Overview

**Problem**: When user runs `/issue-load 64` via SlashCommand tool, it causes API error 400 with tool_use/tool_result mismatch.

**Root Cause**:
- `/issue-load` is a bash script at `~/.claude/commands/issue-load.sh`
- Separate file exists: `~/.claude/commands/prime_issue_orchestration.md`
- When SlashCommand tool invokes `/issue-load`, it also tries to load context from `prime_issue_orchestration.md`
- The markdown file contains tool usage instructions that create nested tool execution
- This breaks the tool use/result pairing: tool invoked without corresponding result

**Expected Behavior**:
- `/issue-load` should cleanly execute without tool use/result mismatches
- `prime_issue_orchestration.md` should be loaded as context documentation by `issue-load.sh`
- No nested slash command invocations during issue loading

**Workaround**: Direct bash invocation works: `~/.claude/commands/issue-load.sh 64`

## Acceptance Criteria

- [ ] `/issue-load 64` executes via SlashCommand without API 400 errors
- [ ] No tool_use/tool_result mismatches occur during execution
- [ ] `prime_issue_orchestration.md` content is successfully loaded into context
- [ ] Issue orchestration workflow completes successfully from SlashCommand
- [ ] Documentation clarifies the relationship between issue-load.sh and prime_issue_orchestration.md

## Implementation Scope

### In Scope
- [ ] Update `issue-load.sh` to explicitly read `prime_issue_orchestration.md` at the end
- [ ] Ensure `prime_issue_orchestration.md` is documentation, not an executable slash command
- [ ] Add comment in `prime_issue_orchestration.md` clarifying it's context-only, loaded by `issue-load.sh`
- [ ] Test `/issue-load` via SlashCommand tool with various issue numbers
- [ ] Update documentation to explain the two-step loading process

### Out of Scope
- Refactoring the entire slash command system
- Changes to other slash commands beyond `/issue-load`
- Modifications to Claude Code's SlashCommand tool behavior

## Technical Requirements

### File Changes

**~/.claude/commands/issue-load.sh**:
- Add explicit `cat prime_issue_orchestration.md` at script end
- Ensure output is properly formatted for Claude to consume
- Maintain existing worktree setup functionality

**~/.claude/commands/prime_issue_orchestration.md**:
- Add header comment explaining this is context documentation
- Clarify it's loaded by `issue-load.sh`, not executed as slash command
- Remove any instructions that could trigger nested tool execution
- Keep all behavioral orchestration instructions intact

### SlashCommand Integration

The SlashCommand tool follows this pattern:
1. Looks for `~/.claude/commands/{command-name}.sh` (bash script)
2. Also looks for `~/.claude/commands/{command-name}.md` (context file)
3. If both exist, loads the .md as context AND executes the .sh script

**Issue**: The .md file contains instructions that cause Claude to invoke tools, creating nested execution.

**Solution**: Make the .md file purely instructional (context-only), with actual tool invocations handled by Claude AFTER the script completes, not during.

## Implementation Plan

### Phase 1: Understand Current Behavior
1. Read `~/.claude/commands/issue-load.sh` to understand current implementation
2. Read `~/.claude/commands/prime_issue_orchestration.md` to identify problematic patterns
3. Identify specific sections causing nested tool execution

### Phase 2: Fix issue-load.sh
1. Add explicit read of `prime_issue_orchestration.md` at script end
2. Format output to clearly delineate between script output and context priming
3. Add activation signal for Claude to become active orchestrator

### Phase 3: Update prime_issue_orchestration.md
1. Add header clarifying this is context documentation loaded by issue-load.sh
2. Review content for any patterns that trigger immediate tool execution
3. Ensure instructions are behavioral (what Claude should do) not imperative (do it now)

### Phase 4: Testing & Validation
1. Test `/issue-load 58` via SlashCommand tool
2. Verify no API 400 errors occur
3. Confirm orchestration context is properly loaded
4. Test with multiple issue numbers to ensure consistency

## Validation Criteria

### Unit Testing
- [ ] Bash script executes without errors
- [ ] Markdown file is properly formatted and readable
- [ ] No sed errors or template substitution issues

### Integration Testing
- [ ] `/issue-load {number}` works via SlashCommand tool
- [ ] No tool_use/tool_result mismatches in API
- [ ] Worktree is created successfully
- [ ] Session-log.xml is initialized correctly
- [ ] Claude receives orchestration context properly

### User Acceptance Testing
- [ ] User can run `/issue-load 64` from any directory
- [ ] Orchestration workflow proceeds without manual intervention
- [ ] Error messages are clear if something fails
- [ ] Documentation explains the mechanism clearly

## Risk Assessment

### High Risk
- **Breaking existing workflows**: Modifying core orchestration loading could break all issue workflows
  - *Mitigation*: Test extensively with multiple issues, maintain backward compatibility

### Medium Risk
- **SlashCommand tool interpretation changes**: Claude Code updates could change how .md files are loaded
  - *Mitigation*: Document assumptions, add version compatibility notes

### Low Risk
- **Template substitution in spec.sh**: Related sed errors in spec generation
  - *Mitigation*: Fix if time permits, but not blocking for this issue

## Documentation Requirements

- [ ] Add comments to issue-load.sh explaining prime_issue_orchestration.md loading
- [ ] Update prime_issue_orchestration.md header with context-only clarification
- [ ] Document the two-file pattern in issue orchestration architecture docs
- [ ] Add troubleshooting section for SlashCommand invocation errors

## Definition of Done

- [ ] `/issue-load` works via SlashCommand without API errors
- [ ] No tool_use/tool_result mismatches
- [ ] Orchestration context loaded successfully
- [ ] Tests pass with multiple issue numbers
- [ ] Documentation updated
- [ ] No regressions in existing issue workflows

---

## DEBATE MARKERS

### 🤔 DEBATE: How to prevent nested tool execution in markdown context files

**Question**: What's the best way to ensure `prime_issue_orchestration.md` provides behavioral instructions without triggering immediate tool execution?

**Options**:
- A) **Declarative language**: Phrase all instructions as "You should..." rather than "Do this now..."
- B) **Explicit activation signal**: Add clear marker in issue-load.sh output like "🔄 Activating Claude as orchestrator..."
- C) **Separate context section**: Move tool invocation patterns to a separate section labeled "After Activation"

**Decision**: Combine A + B - Use declarative language throughout + explicit activation signal from script

### 🤔 DEBATE: Should prime_issue_orchestration.md be renamed?

**Question**: Does the name `prime_issue_orchestration.md` cause confusion with the `/prime_issue_orchestration` slash command?

**Options**:
- A) **Keep current name**: It's accurate - this file "primes" orchestration context
- B) **Rename to issue-orchestration-context.md**: Makes it clearer it's context, not executable
- C) **Rename to issue-load-context.md**: Directly ties it to issue-load.sh

**Decision**: **A - Keep current name** but add header comment clarifying it's context documentation loaded by issue-load.sh

---

## Implementation Notes

**Current Issue-Load Flow**:
1. User runs `/issue-load 58`
2. SlashCommand tool finds both `issue-load.sh` and `prime_issue_orchestration.md`
3. Loads `prime_issue_orchestration.md` as context (causing tool invocations)
4. Executes `issue-load.sh` (which also outputs orchestration instructions)
5. Tool use/result mismatch because context loading triggered tools

**Fixed Flow**:
1. User runs `/issue-load 58`
2. SlashCommand tool finds `issue-load.sh` and `prime_issue_orchestration.md`
3. Loads `prime_issue_orchestration.md` as **behavioral context** (no immediate tools)
4. Executes `issue-load.sh` (sets up worktree, outputs activation signal)
5. Claude reads activation signal and **then** begins orchestration using behavioral context
6. No tool mismatch - all tools invoked AFTER script completes

## Divergences from Spec

None. Implementation followed spec exactly.

## Test Results

### SlashCommand Invocation Test
**Date**: 2025-10-03
**Test**: Invoked `/issue-load 58` via SlashCommand tool
**Result**: ✅ SUCCESS

**Observations**:
- No API 400 errors occurred
- No tool_use/tool_result mismatches
- Script executed normally and loaded orchestration context
- Context header successfully prevented nested tool execution
- prime_issue_orchestration.md loaded as behavioral instructions, not executable commands

**Validation**:
- [x] `/issue-load 58` works via SlashCommand without API errors
- [x] No tool_use/tool_result mismatches
- [x] Orchestration context properly loaded
- [x] Documentation clarifies context-only nature of prime_issue_orchestration.md

---

*This specification serves as the contract between discussion and implementation phases.*
*All DEBATE markers must be resolved before implementation begins.*
*Any divergences discovered during implementation should be documented in the Divergences section.*
