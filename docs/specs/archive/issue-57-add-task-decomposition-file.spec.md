# Implementation Specification: Add task decomposition file output to /decompose command

**Issue**: #57
**Created**: 2025-10-03
**Status**: Finalized
**Last Sync**: 2025-10-03T22:15:00Z

## Overview

The `/decompose` command currently outputs tasks only to the terminal and doesn't create a persistent artifact that can be referenced throughout the issue lifecycle.

When running `/decompose`, the command should:
1. Generate the task decomposition as it currently does
2. Write the decomposition to a structured file (e.g., `.context/tasks.md` or `.context/decomposition.json`)
3. Allow tasks to be tracked, updated, and validated against this canonical source

This enhancement would help:
- Track implementation progress against original plan
- Identify missing tasks during validation
- Provide clear reference for what needs to be implemented
- Enable automated validation of task completion

## Acceptance Criteria

- [ ] `/decompose` command creates a persistent task file in `.context/` directory
- [ ] Task file is structured and machine-readable
- [ ] Task file includes phases, task IDs, titles, and status tracking
- [ ] `session-log.xml` is updated to reference the task file path
- [ ] Task file is included in worktree but gitignored
- [ ] `/validate` command can read and compare against task file
- [ ] Task status can be updated as implementation progresses
- [ ] Documentation updated to describe task file format and usage

## Implementation Scope

### In Scope
- [ ] Modify `/decompose` command to write task decomposition to file
- [ ] Add task file reference to `session-log.xml`
- [ ] Create structured task file format (markdown or JSON)
- [ ] Update `.gitignore` to exclude task files from version control
- [ ] Document task file format and integration points

### Out of Scope
- Automated task status updates from git commits (future enhancement)
- Real-time TodoWrite tool synchronization (future enhancement)
- Task dependency tracking (future enhancement)
- Multi-agent task assignment automation (future enhancement)

## Technical Requirements

### File Format Decision

**Decision**: **XML Format** (`.context/tasks.xml`)

**Rationale**: Consistency with existing orchestration system. The issue orchestration system already uses XML for `session-log.xml`, providing:
- Consistency with established patterns (session-log.xml)
- Machine-parseable with standard XML tools (xmllint, Python ElementTree)
- Human-readable structure for review and debugging
- Natural fit with existing orchestration infrastructure
- Allows for rich metadata and nested structure
- Can be validated with XML schemas if needed

This decision maintains architectural consistency while providing both machine parseability and human readability.

### Data Model

```xml
<!-- Task decomposition XML structure (.context/tasks.xml) -->
<?xml version="1.0" encoding="UTF-8"?>
<tasks issue="57" title="Add task decomposition file" created="2025-10-03T21:56:25Z">

  <phase name="Phase 1: Design & Specification">
    <task id="T001">
      <title>Resolve DEBATE marker: Choose task file format</title>
      <description>Decide between Markdown, JSON, or XML format for task file</description>
      <files></files>
      <dependencies></dependencies>
    </task>

    <task id="T002">
      <title>Define complete data schema</title>
      <description>Define XML schema for task decomposition file</description>
      <files></files>
      <dependencies>T001</dependencies>
    </task>
  </phase>

  <phase name="Phase 2: Core Implementation">
    <task id="T003">
      <title>Modify /decompose command to generate task file</title>
      <files>.claude/commands/decompose.sh</files>
      <dependencies>T002</dependencies>
    </task>
  </phase>
</tasks>
```

**Task Status Tracking**:
- Task definitions in tasks.xml are **immutable** (the plan)
- Completion status derived from git commit history (the reality)
- Commit message format: `"feat: implement T001 - task description"`
- Status determined by: `git log --all --grep="T001"` (if found = complete, else = pending)
- No need for status, assigned_agent, started_at, completed_at fields in XML

### Integration Points

#### 1. `/decompose` Command
- Generate task decomposition from spec
- Write to `.context/tasks.xml` (immutable task definitions)
- Update `session-log.xml` with minimal task file reference:
  ```xml
  <tasks path=".context/tasks.xml" />
  ```

#### 2. `session-log.xml` Enhancement
```xml
<!-- Minimal approach: Only reference the task file path -->
<tasks path=".context/tasks.xml" />
```

**Task Completion Tracking via Git**:
- Task definitions stored in `.context/tasks.xml`
- Task completion tracked via git commit messages referencing task IDs
- Example commit: `"feat: implement T001 - setup supabase client"`
- Resumption logic: Parse `git log` to identify completed tasks by matching task IDs
- compute-state.py: Check git history against tasks.xml to determine completion status

#### 3. `/validate` Command
- Read task file (`.context/tasks.xml`)
- Parse git commit history to identify completed tasks (via task ID references)
- Compare planned tasks vs git commits
- Report on task completion percentage
- Identify missing or extra tasks
- Example validation:
  - Task T001 in tasks.xml → Search `git log --all --grep="T001"` → Complete if found
  - All commits → Check if any work done outside defined tasks

#### 4. `/compact-issue` Command
- Include task completion metrics in learning extraction
- Report on task breakdown accuracy
- Note any tasks added/removed during implementation

#### 5. `compute-state.py` (Session Resumption)
- Read `.context/tasks.xml` for task definitions
- Parse `git log --all --oneline` for commits in current branch
- Extract task IDs from commit messages (regex: `T\d+`)
- Build completion map: `{task_id: completed_bool}`
- Display task progress on dashboard or resumption prompt
- Example:
  ```
  Task Progress (from git history):
  [✓] T001 - Setup supabase client
  [✓] T002 - Implement auth service
  [ ] T003 - Add validation middleware
  ```

### File Location
- Primary location: `.context/tasks.xml`
- Included in worktree, excluded from git via `.gitignore`
- Referenced in `session-log.xml` for state reconstruction

## Dependencies

### Internal Dependencies
- [ ] `/decompose` command implementation (`.claude/commands/decompose.sh` or similar)
- [ ] `session-log.xml` structure and parsing
- [ ] `.context/` directory convention
- [ ] Spec-driven workflow integration

### External Dependencies
- [ ] Python `xml.etree.ElementTree` for XML parsing and generation
- [ ] Python for XML updates to session-log.xml
- [ ] `xmllint` (optional) for XML validation

## Implementation Plan

### Phase 1: Design & Specification
1. Resolve DEBATE marker: Choose task file format
2. Define complete data schema
3. Design integration with session-log.xml
4. Document file format specification

### Phase 2: Core Implementation
1. Modify `/decompose` command to generate task file
2. Implement task file writer (XML format)
3. Update `session-log.xml` with task file reference
4. Add `.context/tasks.xml` to `.gitignore`

### Phase 3: Integration & Tooling
1. Implement git-based task completion detection in `compute-state.py`
2. Integrate task file reading into `/validate` command with git history comparison
3. Add task metrics to `/compact-issue` command
4. Create task file parser utilities (Python XML parsing)
5. Document commit message convention for task ID references

### Phase 4: Documentation & Testing
1. Document task file format in README or docs
2. Add examples of task file usage
3. Test task file generation with existing issues
4. Validate task file integration with validation workflow

## Validation Criteria

### Unit Testing
- [ ] Task file writer creates valid XML format
- [ ] Task file parser can read generated files correctly
- [ ] Session-log.xml updates include task file reference
- [ ] `.gitignore` properly excludes `.context/tasks.xml`

### Integration Testing
- [ ] `/decompose` command generates task file successfully
- [ ] Task file persists across agent sessions
- [ ] `/validate` command can read and process task file
- [ ] Task status updates reflect correctly in file

### User Acceptance Testing
- [ ] User can run `/decompose` and see task file created
- [ ] User can manually review task file and understand structure
- [ ] User can update task status (manually or via tooling)
- [ ] Task file provides value during implementation and validation phases

## Risk Assessment

### High Risk
- **Format Choice Regret**: Choosing the wrong format could make future enhancements difficult
  - *Mitigation*: Carefully evaluate both formats against future use cases; consider extensibility; start with simpler format (markdown) and migrate to JSON if needed

### Medium Risk
- **Session-log.xml Complexity**: Adding task tracking may complicate session state management
  - *Mitigation*: Keep task file reference lightweight in session-log.xml; use separate file for detailed task state

- **Synchronization Issues**: Task file could get out of sync with actual implementation
  - *Mitigation*: Make task file the source of truth; add validation checks; document update procedures

### Low Risk
- **Performance**: Large task lists could impact file I/O performance
  - *Mitigation*: Task files are typically small (<100 tasks); optimize parsing if needed

## Documentation Requirements

- [ ] Update `/decompose` command documentation
- [ ] Document task file format specification
- [ ] Add usage examples for task tracking workflow
- [ ] Update issue orchestration workflow documentation
- [ ] Document integration with `/validate` and `/compact-issue`

## Definition of Done

- [ ] All acceptance criteria implemented
- [ ] Task file format chosen and documented
- [ ] `/decompose` command creates persistent task file
- [ ] `session-log.xml` updated with task file reference
- [ ] `.gitignore` excludes task files
- [ ] Integration with `/validate` command complete
- [ ] Documentation updated with examples
- [ ] Manual testing with real issue demonstrates value
- [ ] No regressions in existing `/decompose` functionality

---

## DEBATE MARKERS

### DEBATE: Task File Format (RESOLVED)
**Question**: Should we use Markdown or JSON for the task decomposition file?

**Decision**: **XML Format** (`.context/tasks.xml`)

**Rationale**: Consistency with existing orchestration system. The issue orchestration system already uses XML for `session-log.xml`, providing consistency with established patterns, machine parseability with standard XML tools (xmllint, Python ElementTree), human-readable structure for review, and natural fit with existing orchestration infrastructure.

### DEBATE: Session-log.xml Integration Depth (RESOLVED)
**Question**: How much task state should be tracked in session-log.xml vs the task file?

**Decision**: **Option A (Minimal)** with git-based completion tracking

**Rationale**:
- **session-log.xml**: Only stores `<tasks path=".context/tasks.xml" />` reference
- **tasks.xml**: Contains all task definitions with IDs (the canonical plan)
- **Git commits**: Track task completion via commit messages referencing task IDs (e.g., "feat: implement T001 - supabase client setup")
- **Resumption logic**: Parse git history to match completed task IDs against tasks.xml
- **Benefits**:
  - Git history provides immutable audit trail
  - No state duplication or synchronization issues
  - Session resumption can reconstruct progress from git log
  - Tasks remain the plan, commits are the reality
  - compute-state.py can check git history for completion status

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
