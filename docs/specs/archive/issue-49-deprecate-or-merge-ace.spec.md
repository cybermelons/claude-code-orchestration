# Implementation Specification: Deprecate or merge ace_* commands into main workflow

**Issue**: #49
**Created**: 2025-10-03
**Status**: Draft
**Last Sync**: 2025-10-03T03:59:54Z

## Overview

**Problem:** The ace_* commands (ace_init, ace_research, ace_plan, ace_implement) exist separately from the main issue orchestration workflow, creating parallel command structures that may confuse users.

**Expected:** Either:
1. Merge ace_* functionality into existing /issue, /spec, /decompose, /validate workflow
2. Deprecate ace_* commands if they're redundant
3. Clearly separate concerns if both are needed

**Investigation Needed:**
- Compare functionality of ace_* vs main workflow commands
- Identify unique features in ace_* worth preserving
- Check usage patterns in recent issues
- Determine if ACE orchestration adds value over current workflow

**Potential Approaches:**
- Merge ACE enhancements into existing commands as flags (e.g., /spec --ace)
- Keep ACE as experimental/advanced mode
- Sunset ACE if redundant with main workflow
- Document clear use cases for when to use each

## Acceptance Criteria

### Investigation Complete
- [x] Compare ACE vs main workflow functionality
- [x] Identify unique ACE features worth preserving
- [x] Check ACE usage patterns (92 references found in specs)
- [x] Analyze ACE architecture and merge conflicts

### Decision Made
- [x] Clear recommendation documented (deprecate vs merge vs coexist)
- [x] Migration path defined if deprecating
- [x] Integration approach defined if merging
- [x] Documentation updated to reflect decision

### Implementation Complete
- [ ] ACE commands removed/merged as decided
- [ ] All references updated in codebase
- [ ] Scripts removed/migrated as needed
- [ ] Documentation reflects new state
- [ ] No broken command references remain

## Implementation Scope

### In Scope
- [ ] Analysis and decision documentation
- [ ] Command removal or integration (based on decision)
- [ ] Script cleanup (ace-*.sh files)
- [ ] Documentation updates (CLAUDE.md, architecture docs)
- [ ] Reference cleanup (92+ spec references)

### Out of Scope
- Rewriting existing issues that used ACE workflow (historical)
- Performance improvements to either workflow
- New features beyond deprecation/merge decision

## Analysis: ACE vs Main Workflow

### ACE Workflow Commands
**Commands**: `/ace_init`, `/ace_research`, `/ace_plan`, `/ace_implement`

**Features**:
- Three-phase workflow: Research → Plan → Implement
- Parallel subagent coordination for research
- Human review checkpoints at approach selection and phase approval
- Surgical worker tasks (3-5 steps each)
- Plan-driven implementation with validation gates
- Artifacts: `docs/context/research/`, `docs/context/plans/`
- Complex deviation handling and phase recovery

**Architecture**: `docs/architecture/ace-workflow.md` (has merge conflicts)

### Main Workflow Commands
**Commands**: `/issue-load`, `/spec`, `/decompose`, `/validate`

**Features**:
- Issue-driven workflow: Issue → Spec → Tasks → Validation
- Spec-driven with DEBATE markers for discussion
- Task decomposition via task-decomposer agent
- Validation via spec-sync-validator agent
- Simpler, more direct workflow
- Artifacts: `docs/specs/`, `.context/session-log.xml`
- Phase enforcement with agent whitelists

**Architecture**: `docs/architecture/issue-orchestration.md`

### Usage Evidence
- **92 ACE references** found in spec files across worktrees
- Recent cleanup work (#48): Removed session-log.md from ACE workflow
- ACE architecture doc has unresolved merge conflicts
- No research/plan artifact directories exist (never used in practice)
- ACE scripts exist: `ace-init.sh`, `ace-plan.sh`, `ace-implement.sh`

## Dependencies

### Commands to Review/Update
- `/ace_init` - commands/ace_init.md
- `/ace_research` - commands/ace_research.md
- `/ace_plan` - commands/ace_plan.md
- `/ace_implement` - commands/ace_implement.md

### Scripts to Review/Update
- `scripts/ace-init.sh`
- `scripts/ace-plan.sh`
- `scripts/ace-implement.sh`

### Documentation to Update
- `CLAUDE.md` - Remove ACE commands section
- `docs/architecture/ace-workflow.md` - Deprecate or resolve merge conflicts
- All spec files referencing ACE (92+ files)

## Implementation Plan

### Phase 1: Decision & Documentation (PENDING DEBATE RESOLUTION)
1. Resolve DEBATE markers below to choose approach
2. Document decision rationale
3. Create migration plan if deprecating

### Phase 2: Command & Script Cleanup
1. Remove or update command files (commands/ace_*.md)
2. Remove or update scripts (scripts/ace-*.sh)
3. Update CLAUDE.md to remove ACE section
4. Resolve merge conflicts in ace-workflow.md (or remove file)

### Phase 3: Reference Cleanup (If Deprecating)
1. Update specs referencing ACE workflow
2. Add deprecation notices to historical references
3. Ensure no broken command invocations remain

## Validation Criteria

### File Cleanup Validation
- [ ] All ACE command files removed/updated
- [ ] All ACE scripts removed/updated
- [ ] CLAUDE.md updated
- [ ] ace-workflow.md resolved or removed

### Reference Validation
- [ ] No broken command references (`/ace_*`)
- [ ] Spec files updated or marked deprecated
- [ ] Documentation reflects new state

### Functional Validation
- [ ] Main workflow still functional
- [ ] No regressions in issue orchestration
- [ ] All slash commands work correctly

## Risk Assessment

### High Risk
- **Breaking Historical References**: 92+ spec files reference ACE workflow
  - *Mitigation*: Leave historical references intact with deprecation note, only update CLAUDE.md and command files

### Medium Risk
- **Merge Conflicts**: ace-workflow.md has unresolved merge conflicts
  - *Mitigation*: Decide to either resolve or delete file based on deprecation decision

### Low Risk
- **Command Removal**: Users may still try to invoke `/ace_*` commands
  - *Mitigation*: Add deprecation notices pointing to main workflow alternatives

## Documentation Requirements

- [ ] Update CLAUDE.md to remove ACE commands section
- [ ] Add deprecation notice to ACE command files (if keeping historical)
- [ ] Update or remove ace-workflow.md
- [ ] Document migration path for users relying on ACE workflow

## Definition of Done

- [ ] DEBATE markers resolved with clear decision
- [ ] ACE commands removed or deprecated as decided
- [ ] ACE scripts removed or updated
- [ ] CLAUDE.md updated
- [ ] ace-workflow.md resolved or removed
- [ ] Documentation reflects decision
- [ ] No broken command invocations
- [ ] Main workflow remains functional

---

## DEBATE MARKERS

### 🤔 DEBATE: Primary Decision - Deprecate vs Merge vs Coexist
**Question**: What should we do with ACE commands?

**Option A: Full Deprecation (RECOMMENDED)**
- **Rationale**:
  - ACE directories never created (no research/plan artifacts exist)
  - Main workflow proven and actively used
  - 92 references but mainly in docs, not actual usage
  - Merge conflicts in ace-workflow.md suggest abandonment
  - Recent cleanup (#48) removed session-log.md from ACE
- **Migration**: Users use `/spec` instead of `/ace_research`, `/decompose` for `/ace_plan`
- **Effort**: Low - remove command files, scripts, update CLAUDE.md

**Option B: Merge into Main Workflow**
- **Rationale**:
  - Preserve ACE's parallel subagent research pattern
  - Preserve surgical worker task concept (3-5 steps)
  - Preserve human review checkpoints
- **Migration**: Enhance `/spec` with research phase, `/decompose` with surgical tasks
- **Effort**: High - requires architectural changes and testing

**Option C: Coexist with Clear Separation**
- **Rationale**:
  - ACE for complex, multi-phase features
  - Main workflow for simple issue → spec → implement
- **Migration**: Document when to use each
- **Effort**: Medium - resolve conflicts, add documentation

**Decision**: **Option A - Full Deprecation** (Approved 2025-10-03)

**Rationale**: Evidence shows ACE was never actually used in practice (no artifact directories), has merge conflicts, and main workflow is proven sufficient.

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