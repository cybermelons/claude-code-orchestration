# Implementation Specification: Audit Command Documentation for Tutorial-Style Narration Patterns

**Issue**: #35
**Created**: 2025-10-01
**Status**: Draft
**Last Sync**: 2025-10-01

## Overview

This specification addresses a critical behavioral defect where command documentation written in tutorial style causes Claude to narrate implementation steps instead of executing them directly. This issue was first discovered in `compact-issue.md` (Issue #31) and investigation revealed multiple other commands exhibiting the same pattern.

## 12-Factor Agents Analysis

### Factor 1: Natural Language to Tool Calls
**Current Problem**: Tutorial-style documentation causes LLM to interpret markdown as "explain this" rather than "execute this now"

**Root Cause**: When documentation contains extensive code examples with explanatory text, Claude's natural language parser treats it as instructional content rather than imperative commands. The LLM sees patterns like:
- "Here's how to build it"
- Python/bash function definitions
- Step-by-step implementation instructions

This triggers **explanation mode** instead of **execution mode**.

### Factor 10: Small, Focused Agents
**Current Problem**: Large command files (915+ lines) try to do too much in one context

**12-Factor Principle**: Most successful agents are 3-10 steps, not 50+ steps. When a command file has 36 code blocks and 915 lines, it's trying to be both:
1. A reference manual
2. An executable command
3. A behavioral guide

This violates the principle of focused, micro-agent design.

### Factor 2: Own Your Prompts
**Current Problem**: Implicit behavior expectations buried in lengthy documentation

**12-Factor Principle**: Explicit behavior instructions at the top of command files would prevent narration mode. Working commands like `issue-load.md` (77 lines) have clear, direct instructions: "Execute this script. Do not narrate."

## Problem Statement

### Symptom
When users invoke commands like `/prime_issue_orchestration`, Claude responds with tutorial-style narration:
- "Here's what we need to do..."
- "Let me explain the process..."
- Collapsed code blocks with no execution
- No real-time output

Instead of direct execution:
- Running bash scripts immediately
- Showing real-time command output
- Clear completion signals
- Immediate progression to next phase

### Scope
**High-Risk Commands** (require immediate remediation):
- `prime_issue_orchestration.md` (915 lines, 36 code blocks) - HIGHEST RISK
- `ace_implement.md` (373 lines, 30 code blocks)
- `ace_plan.md` (332 lines, 18 code blocks)
- `ace_init.md` (255 lines, 24 code blocks)

**Medium-Risk Commands** (require review):
- `agent-guide.md` (598 lines, 53 code blocks) - May be intentionally reference material

**Low-Risk Commands** (acceptable tutorial style):
- `discuss.md`, `implement.md`, `prime.md` - Conceptual guides, not executable commands

### Impact
- Users experience hanging commands with no visible progress
- Orchestration workflows stall waiting for human intervention
- Confusion about whether commands executed or just explained
- Lost productivity from manual command re-execution

## Root Cause Analysis

### Pattern Comparison

**❌ Tutorial-Style Pattern (Broken)**:
```markdown
# Command Title

## Overview
This command does XYZ...

## How It Works
The system uses these components...

## Implementation Steps
1. First, you need to...
2. Then, create...
3. Finally, execute...

## Example Code
```bash
# Here's how to do it
some_command --flag
```

## Architecture
[36 code blocks with explanations]
```

**✅ Actionable Pattern (Working)**:
```markdown
# Command Title

Execute this bash script directly. Do not narrate.

## Usage
```bash
~/.claude/commands/script.sh {args}
```

## Behavior
When this script completes, Claude should:
1. [Specific action]
2. [Specific action]
3. [Specific action]

[Minimal explanation, maximum clarity]
```

### Key Differences

| Tutorial Style | Actionable Style |
|----------------|------------------|
| 915 lines | ~100 lines |
| 36 code blocks | 3-5 code blocks |
| "Here's how to build it" | "Execute this now" |
| Implementation details | Behavior expectations |
| No backing script | Direct script execution |
| Implicit instructions | Explicit instructions |

### 12-Factor Diagnosis

**Factor 10 Violation**: `prime_issue_orchestration.md` tries to be a 50+ step monolithic agent instead of a focused 3-10 step micro-agent.

**Factor 2 Violation**: Prompts are outsourced to lengthy documentation instead of owned explicitly at the top of the file.

**Factor 1 Violation**: Natural language patterns trigger wrong mode (explanation vs execution).

## Proposed Solution

### Architecture: Two-File Pattern

Following the successful `compact-issue` fix (PR #34), adopt a clear separation:

```
commands/
├── command-name.md          # Behavioral instructions (ALWAYS <150 lines)
└── scripts/
    └── command-name.sh      # Actual implementation logic
```

**Markdown File Responsibilities**:
1. Explicit behavior instructions (top 20 lines)
2. Script execution command
3. Expected Claude actions after completion
4. Minimal context (no implementation tutorials)

**Script File Responsibilities**:
1. All actual implementation logic
2. All state management
3. All error handling
4. Clear output signals

### Behavioral Header Template

Every executable command MUST start with this pattern:

```markdown
---
title: /command-name
description: One-line description of what this does
author: Claude
version: 1.0
category: orchestration
---

# Command Name

**EXECUTION MODE**: Direct bash execution. Do not narrate. Do not explain.

## Usage
```bash
~/.claude/commands/command-name.sh {args}
```

## Expected Behavior
After script completes, Claude should:
1. [Specific action]
2. [Specific action]
3. [Specific action]

## Completion Signal
Script outputs: `[SPECIFIC SIGNAL]`
Claude response: [SPECIFIC BEHAVIOR]

[Remaining documentation limited to essentials]
```

### Implementation Strategy

#### Phase 1: High-Priority Commands (Immediate)

**1. prime_issue_orchestration.md** (915 lines → ~100 lines)

**Current Structure**:
- 915 lines of behavioral patterns
- 36 code blocks with implementation details
- Extensive architecture documentation

**Refactored Structure**:
```markdown
# Prime Issue Orchestration (100 lines)
**EXECUTION MODE**: Loads behavioral context for issue orchestration.

## Usage
This command loads orchestration patterns into Claude's context.
No bash script execution required - this IS the behavioral context.

## Behavioral Instructions
[Concise orchestrator identity - 30 lines]
[Phase protocol summary - 30 lines]
[Critical reminders - 20 lines]

## See Also
- `/issue-load` - Initialize worktree and begin orchestration
- `docs/architecture/issue-orchestration.md` - Full architecture details
```

**Moved Content**:
- Architecture details → `docs/architecture/issue-orchestration.md`
- Pseudocode examples → `docs/examples/orchestration-patterns.md`
- Alignment layers theory → `docs/concepts/12-factor-alignment.md`

**2. ace_implement.md** (373 lines → ~120 lines)

**Extract to**:
- Core execution logic → `~/.claude/scripts/ace-implement.sh`
- Behavioral instructions remain in `.md` (reduced to essentials)
- Architecture → `docs/architecture/ace-workflow.md`

**3. ace_plan.md** (332 lines → ~100 lines)

**Extract to**:
- Planning logic → `~/.claude/scripts/ace-plan.sh`
- Reference material → `docs/architecture/ace-workflow.md`

**4. ace_init.md** (255 lines → ~80 lines)

**Extract to**:
- Initialization logic → `~/.claude/scripts/ace-init.sh`
- Behavioral instructions remain (reduced)

#### Phase 2: Medium-Priority Review

**agent-guide.md** (598 lines, 53 code blocks)

🤔 **DEBATE**: Is this an executable command or reference documentation?

**Options**:
- **A**: Keep as reference doc, rename to `docs/reference/agent-guide.md`
- **B**: Refactor to executable command with backing script
- **C**: Split into multiple focused docs by topic

**Recommendation**: Option A - This appears to be reference material, not an executable command. Move to `docs/reference/` directory and remove from command loading path.

#### Phase 3: Documentation Guidelines

Create `docs/contributing/command-documentation-standards.md`:

**Rules**:
1. Executable commands: ALWAYS <150 lines
2. First 20 lines: Explicit behavior instructions
3. Backing script for logic >20 lines
4. "Do not narrate" instruction at top
5. Clear completion signals
6. Reference material goes in `docs/`

**Testing Protocol**:
For each command after refactoring:
1. Invoke command in issue worktree
2. Verify Claude executes (doesn't narrate)
3. Check real-time output visibility
4. Confirm clear completion message
5. Validate next action clarity

## Acceptance Criteria

### High-Priority Commands

- [ ] `prime_issue_orchestration.md` reduced to <150 lines
- [ ] Core behavioral patterns preserved and concise
- [ ] Architecture details moved to `docs/architecture/`
- [ ] Command loads successfully with new structure
- [ ] No narration mode triggered (execution only)

- [ ] `ace_implement.md` has backing script at `~/.claude/scripts/ace-implement.sh`
- [ ] Markdown file <150 lines with clear behavior instructions
- [ ] Script executes directly when command invoked
- [ ] Real-time output visible during execution
- [ ] Clear completion signal present

- [ ] `ace_plan.md` has backing script at `~/.claude/scripts/ace-plan.sh`
- [ ] Markdown file <150 lines with clear behavior instructions
- [ ] Script executes directly when command invoked

- [ ] `ace_init.md` has backing script at `~/.claude/scripts/ace-init.sh`
- [ ] Markdown file <100 lines with clear behavior instructions
- [ ] Script executes directly when command invoked

### Documentation Standards

- [ ] Created `docs/contributing/command-documentation-standards.md`
- [ ] Template for new commands established
- [ ] Migration guide for existing commands written
- [ ] Examples of good vs bad patterns documented

### Testing Validation

- [ ] Each refactored command tested in issue worktree
- [ ] No narration mode observed (direct execution only)
- [ ] Real-time output confirmed visible
- [ ] Completion signals working correctly
- [ ] Match behavior pattern of `issue-load.md` (working baseline)

## Implementation Scope

### In Scope

**Phase 1: Immediate Remediation**
- Refactor 4 high-priority commands to two-file pattern
- Extract behavioral instructions to concise markdown
- Move implementation to backing scripts
- Move architecture to docs directory
- Add explicit "Do not narrate" instructions

**Phase 2: Documentation Standards**
- Create command documentation standards guide
- Establish testing protocol for command behavior
- Document good vs bad patterns with examples
- Create template for future commands

**Phase 3: Validation**
- Test all refactored commands in real workflow
- Verify execution mode (no narration)
- Confirm completion signals working
- Validate organizational learning

### Out of Scope

- Refactoring low-priority conceptual commands (`discuss.md`, `implement.md`)
- Changes to script implementation logic (only organizational changes)
- Modifications to Claude Code's command parsing
- Changes to hook system (separate concern)

### Deferred to Follow-Up Issues

- `agent-guide.md` classification and potential move to docs (needs stakeholder decision)
- Automated testing framework for command behavior validation
- Dynamic command documentation generation
- Command versioning strategy

## Technical Requirements

### File Structure Standards

```
~/.claude/
├── commands/
│   ├── command-name.md              # <150 lines, behavior only
│   └── compact-issue.sh             # Direct script wrapper (10 lines)
├── scripts/
│   ├── command-name.sh              # Implementation logic (any length)
│   ├── ace-implement.sh             # NEW
│   ├── ace-plan.sh                  # NEW
│   └── ace-init.sh                  # NEW
└── docs/
    ├── architecture/
    │   ├── issue-orchestration.md   # MOVED from commands/
    │   └── ace-workflow.md          # MOVED from commands/
    ├── concepts/
    │   └── 12-factor-alignment.md   # MOVED from commands/
    ├── examples/
    │   └── orchestration-patterns.md # MOVED from commands/
    └── contributing/
        └── command-documentation-standards.md  # NEW
```

### Behavioral Header Template

```markdown
---
title: /command-name
description: One-line description
version: 1.0
category: orchestration
---

# Command Name

**EXECUTION MODE**: [Direct script execution | Context loading | Behavioral priming]

**DO NOT NARRATE. DO NOT EXPLAIN. EXECUTE DIRECTLY.**

## Usage
```bash
~/.claude/scripts/command-name.sh {args}
```

## Expected Behavior
After script completes:
1. [Specific action]
2. [Specific action]
3. [Specific action]

## Completion Signal
Script outputs: `✅ [SIGNAL]`
Claude should: [BEHAVIOR]

[Remaining essential context only]
```

### Script Output Requirements

All scripts MUST:
1. Output clear start signal: `🔄 Starting [operation]...`
2. Show progress incrementally (not collapsed)
3. Output completion signal: `✅ [Operation] complete`
4. Return non-zero exit code on failure
5. Provide next action guidance

### Testing Validation Checklist

For each refactored command:

```bash
# 1. Invoke command in issue worktree
cd ~/.claude/worktrees/issue-35-audit-command-documentation
/command-name

# 2. Observe Claude behavior
# Expected: Immediate execution, no narration
# Actual: [RECORD BEHAVIOR]

# 3. Check output visibility
# Expected: Real-time progress, not collapsed
# Actual: [RECORD OUTPUT]

# 4. Verify completion
# Expected: Clear completion signal with next steps
# Actual: [RECORD SIGNAL]

# 5. Validate next action
# Expected: Claude proceeds to next workflow step
# Actual: [RECORD BEHAVIOR]
```

## Implementation Plan

### Phase 1: High-Priority Commands (Week 1)

#### Day 1: prime_issue_orchestration.md
1. Create `docs/architecture/issue-orchestration.md`
2. Move detailed architecture content (lines 55-916)
3. Reduce `prime_issue_orchestration.md` to <150 lines
4. Add explicit behavioral header
5. Test in issue worktree context
6. Validate no narration mode triggered

#### Day 2: ace_implement.md
1. Create `~/.claude/scripts/ace-implement.sh`
2. Extract execution logic to script
3. Reduce `ace_implement.md` to <150 lines
4. Add behavioral header with "DO NOT NARRATE"
5. Test phase execution workflow
6. Validate real-time output visibility

#### Day 3: ace_plan.md
1. Create `~/.claude/scripts/ace-plan.sh`
2. Extract planning logic to script
3. Reduce `ace_plan.md` to <120 lines
4. Add behavioral header
5. Test planning workflow
6. Validate completion signals

#### Day 4: ace_init.md
1. Create `~/.claude/scripts/ace-init.sh`
2. Extract initialization logic to script
3. Reduce `ace_init.md` to <100 lines
4. Add behavioral header
5. Test initialization workflow
6. Validate next action clarity

### Phase 2: Documentation Standards (Week 1, Day 5)

1. Create `docs/contributing/command-documentation-standards.md`
2. Document two-file pattern with examples
3. Create good vs bad pattern comparisons
4. Write testing protocol guide
5. Establish template for new commands
6. Document 12-factor alignment principles

### Phase 3: Validation & Testing (Week 2)

1. Run full orchestration workflow with refactored commands
2. Create validation report for each command
3. Document any behavioral issues discovered
4. Iterate on behavioral headers if needed
5. Update CHANGELOG.md with changes
6. Create organizational learning extraction

### Phase 4: Medium-Priority Review (Week 2)

1. Assess `agent-guide.md` purpose and audience
2. Determine if executable command or reference doc
3. If reference: Move to `docs/reference/agent-guide.md`
4. If command: Refactor following two-file pattern
5. Update command loading to exclude reference docs

## Dependencies

### Internal Dependencies
- Existing command infrastructure (unchanged)
- Hook system (unchanged)
- Session logging (unchanged)
- Script execution paths (new scripts only)

### External Dependencies
- None - pure organizational refactoring

### Blocking Dependencies
- None - can proceed immediately

## Risk Assessment

**Low Risk** - Organizational changes only:
- No logic changes to working code
- Scripts preserve existing behavior
- Markdown files simplified for clarity
- Can rollback by reverting file moves
- Testing validates behavior preservation

**Potential Issues**:
1. **Command loading path changes**: If Claude Code caches command locations
   - Mitigation: Test command loading after file moves

2. **Context window assumptions**: If other code hardcodes paths
   - Mitigation: Grep for hardcoded paths before moving

3. **Behavioral regressions**: Simplified instructions miss critical context
   - Mitigation: Comprehensive testing protocol with real workflows

4. **User confusion**: Commands work differently after refactor
   - Mitigation: CHANGELOG.md documentation, gradual rollout

## Validation Criteria

### Functional Validation

**Command Execution**:
- [ ] `/prime_issue_orchestration` loads context without narration
- [ ] `/ace_implement` executes directly with real-time output
- [ ] `/ace_plan` executes directly with real-time output
- [ ] `/ace_init` executes directly with real-time output
- [ ] All scripts return appropriate exit codes

**Behavioral Validation**:
- [ ] No tutorial-style narration observed
- [ ] Real-time output visible (not collapsed)
- [ ] Clear completion signals present
- [ ] Next action guidance provided
- [ ] Matches `issue-load.md` behavior pattern

**Integration Validation**:
- [ ] Full orchestration workflow works end-to-end
- [ ] Phase transitions working correctly
- [ ] Hook system integration unchanged
- [ ] Session logging functioning
- [ ] State computation working

### Documentation Validation

- [ ] Command documentation standards guide complete
- [ ] Template validated with new command creation
- [ ] Examples demonstrate good patterns clearly
- [ ] Migration guide helps with future refactoring
- [ ] Architecture docs preserve essential context

### Regression Testing

- [ ] Existing working commands still function (`issue-load`, `compact-issue`)
- [ ] Hook system still triggers correctly
- [ ] Session log still captures events
- [ ] State computation still accurate
- [ ] No breaking changes to workflows

## Definition of Done

- [ ] All 4 high-priority commands refactored to two-file pattern
- [ ] All commands <150 lines in markdown files
- [ ] All commands have backing scripts or explicit context-only designation
- [ ] Behavioral headers present with "DO NOT NARRATE" instructions
- [ ] Architecture docs moved to appropriate locations
- [ ] Documentation standards guide created
- [ ] Testing protocol documented and validated
- [ ] All acceptance criteria met
- [ ] No behavioral regressions detected
- [ ] CHANGELOG.md updated with changes
- [ ] Organizational learning extracted

## DEBATE MARKERS

### ✅ RESOLVED: agent-guide.md Classification

**Decision**: Move to `docs/reference/agent-guide.md` (Option A)

**Rationale**:
- Original intent was to load guide into context for agent development
- Better pattern: 12-factor agent specialist should fetch reference when needed
- Keeps reference material out of command execution path
- Agent can autonomously access docs/reference/ during design work

**Implementation**:
1. Move `commands/agent-guide.md` → `docs/reference/agent-guide.md`
2. Remove `/agent-guide` command registration
3. Update 12-factor agent specialist to reference this doc when designing agents
4. Add entry to reference documentation index

---

### ✅ RESOLVED: Behavioral Header Strictness

**Decision**: Remove "DO NOT NARRATE" instructions - treat as Claude Code bug

**Rationale**:
- "DO NOT NARRATE" wastes context tokens
- This appears to be a Claude Code behavioral issue (GitHub issue exists)
- Better fix: Structural changes (line count reduction, script extraction)
- Command length reduction (915 → <150 lines) addresses root cause
- Explicit script execution patterns (like `issue-load.sh`) naturally prevent narration

**Implementation**:
1. Do NOT add behavioral headers to commands
2. Focus on structural patterns: short commands + backing scripts
3. Use `issue-load.md` pattern as reference (77 lines, direct script call)
4. Let command structure dictate behavior, not explicit instructions

---

### ✅ RESOLVED: Migration Priority

**Decision**: Refactor all commands >100 lines immediately (Option A)

**Rationale**:
- Comprehensive fix prevents future issues
- Clear line count threshold (>100 lines = refactor)
- Testing burden acceptable for organizational documentation
- All affected files are commands, not runtime code

**Scope**:
- **Immediate**: All commands >100 lines
  - `prime_issue_orchestration.md` (915 → <150 lines)
  - `agent-guide.md` (598 → move to docs/reference/)
  - `ace_implement.md` (373 → <120 lines)
  - `ace_plan.md` (332 → <100 lines)
  - `ace_init.md` (255 → <80 lines)

- **Timeline**: Single implementation phase
- **Risk**: Low (organizational changes only, no runtime code)

---

## Implementation Notes

(To be populated during implementation)

## Divergences from Spec

(To be populated if implementation reality differs from specification)

---

<!--
This specification follows 12-factor agent principles:
- Factor 1: Natural language patterns must trigger execution, not explanation
- Factor 2: Own your prompts - explicit behavior instructions at top of files
- Factor 10: Small, focused commands - keep markdown <150 lines

All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->
