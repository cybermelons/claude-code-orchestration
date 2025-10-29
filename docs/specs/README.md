# Issue Specifications

This directory contains implementation specifications for GitHub issues, managed by the orchestration system.

## File Naming Convention

```
issue-{number}-{slug}.spec.md
```

Examples:
- `issue-42-user-authentication.spec.md`
- `issue-123-implement-dark-mode.spec.md`
- `issue-456-fix-payment-validation.spec.md`

## Specification Lifecycle

1. **Creation**: Generated from GitHub issue via `/spec` command
2. **Discussion**: DEBATE markers resolved, requirements refined
3. **Finalization**: Marked as ready for implementation
4. **Implementation**: Used as reference by orchestrator agents
5. **Validation**: Checked for implementation completeness
6. **Archive**: Preserved in git for historical reference

## Template Structure

Each spec includes:
- Issue overview and acceptance criteria
- Technical requirements (data models, APIs, UI)
- Implementation plan (phased approach)
- Risk assessment and mitigation
- Validation criteria and test requirements
- DEBATE markers for unresolved decisions

## Integration with Orchestration

- Specs are referenced in session-log.xml for state tracking
- Used by task-decomposer agent for breaking down work
- Validated by spec-sync-validator for implementation coverage
- Committed to version control (unlike ephemeral .context/ files)

## DEBATE Resolution

Specs may contain `🤔 DEBATE:` markers for unresolved technical decisions. These must be resolved before implementation begins. Use `grep -n "🤔 DEBATE:" {spec-file}` to find and address open questions.