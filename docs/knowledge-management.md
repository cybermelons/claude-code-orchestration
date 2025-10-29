# Knowledge Management for Multi-Agent Systems

**Created**: Issue #94
**Purpose**: Document the hierarchical knowledge management system for LLM agents

---

## Overview

This system manages organizational learning across issues using a three-tier hierarchy optimized for agent context windows.

### The Problem

Without structure, agents face:
- **Token Explosion**: 50K+ tokens to read all organizational learning
- **Missing Patterns**: Critical knowledge buried in issue-specific files
- **Repeated Mistakes**: No centralized index of deprecated patterns
- **Slow Onboarding**: New agents can't quickly learn project patterns

### The Solution

A hierarchical knowledge system with clear scoping:

```
┌─────────────────────────────────────────────┐
│  TACTICAL (Per-Issue)                       │
│  .orchestration/organizational-learning-*.md│
│  Deep dive: Specific patterns from one issue│
│  Scope: Single issue                        │
│  Size: 2-5K tokens per file                 │
└─────────────────────────────────────────────┘
                   ↓ extract
┌─────────────────────────────────────────────┐
│  STRATEGIC (Cross-Issue) ← Issue #94        │
│  .orchestration/ARCHITECTURAL-CHANGELOG.md  │
│  Curated index of breaking changes          │
│  Scope: All issues                          │
│  Size: ~5K tokens total                     │
└─────────────────────────────────────────────┘
                   ↓ distill
┌─────────────────────────────────────────────┐
│  PROJECT TRUTH (Current State)              │
│  CLAUDE.md + /docs/architecture/            │
│  Current configuration and architecture     │
│  Scope: Project-wide, always current        │
│  Size: 10-20K tokens                        │
└─────────────────────────────────────────────┘
```

---

## Tier 1: Tactical Knowledge

### Files
- `.orchestration/organizational-learning-{issue}.md`
- `.orchestration/error-patterns.xml`

### Purpose
Deep dive documentation for specific issues, containing:
- Detailed pattern implementations
- Step-by-step solutions
- Failure modes and recovery
- Code examples and rationale
- Testing strategies

### When to Use
- Understanding specific implementation from past issue
- Debugging similar problem
- Learning detailed pattern mechanics
- Referenced from ARCHITECTURAL-CHANGELOG.md

### Lifecycle
- **Created**: During issue compaction (compact-issue.sh)
- **Updated**: Never (immutable historical record)
- **Retention**: Permanent (archived with issue)

---

## Tier 2: Strategic Knowledge (NEW - Issue #94)

### File
`.orchestration/ARCHITECTURAL-CHANGELOG.md`

### Purpose
Curated index of breaking changes and critical patterns across all issues.

**Key Features**:
- Breaking changes (deprecated → new patterns)
- Critical patterns that must be followed
- Architectural decisions with project-wide impact
- References to detailed files for deeper context

### Structure
```markdown
## [YYYY-MM-DD] Issue #XXX - Brief Title

### Breaking Changes
- **Pattern Migration** (Issue #XXX)
  - ❌ DEPRECATED: `old-pattern`
  - ✅ USE: `new-pattern`
  - **Why**: Rationale
  - **Migration**: Steps
  - **See**: organizational-learning-XXX.md

### Critical Patterns Added
- **Pattern Name** (Issue #XXX)
  - Description
  - When to use
  - **See**: organizational-learning-XXX.md

### Architectural Decisions
- **Decision**: Rationale and context
```

### When to Use
- **ALWAYS READ FIRST** before starting any new issue
- When designing implementation approach
- Before task decomposition
- When reviewing specifications
- Before spawning implementation agents

### Workflow Integration

**During Compaction** (`compact-issue.sh`):
1. Script detects issues with labels: `breaking`, `epic`, `architecture`
2. Prompts user: "Does this introduce breaking changes?"
3. If yes: Extracts issue details and appends to changelog
4. User customizes entry before committing

**By Agents** (spec-agent, implement-agent, etc.):
1. Load ARCHITECTURAL-CHANGELOG.md at start
2. Check for deprecated patterns to avoid
3. Review architectural constraints
4. Reference detailed files only if needed

### Token Efficiency
- **Without Changelog**: Read 20+ files = 50K+ tokens
- **With Changelog**: Read 1 file = 5K tokens
- **Savings**: 90% reduction for pattern discovery

---

## Tier 3: Project Truth

### Files
- `CLAUDE.md` - Current project configuration
- `/docs/architecture/` - Architecture documentation
- `/docs/contributing/` - Contribution guidelines

### Purpose
Always-current truth about project state:
- Active configuration and rules
- Current architecture patterns
- Build/test/deploy procedures
- Contributing guidelines

### When to Use
- Understanding current project setup
- Finding active configuration
- Learning contribution standards
- Referencing current architecture

### Lifecycle
- **Created**: Project initialization
- **Updated**: Continuously as project evolves
- **Retention**: Permanent, kept current

---

## Usage Patterns

### For Agents Starting New Issue

**Step 1: Load Strategic Knowledge**
```bash
# ALWAYS READ FIRST
cat .orchestration/ARCHITECTURAL-CHANGELOG.md
```
- Check for deprecated patterns
- Review relevant architectural constraints
- Note any breaking changes in issue's domain

**Step 2: Load Tactical Knowledge (if needed)**
```bash
# Only if referenced from changelog
cat .orchestration/organizational-learning-{referenced-issue}.md
```

**Step 3: Load Project Truth**
```bash
# Understand current configuration
cat CLAUDE.md
cat docs/architecture/{relevant-doc}.md
```

### For Maintainers During Compaction

**When to Add to ARCHITECTURAL-CHANGELOG.md**:
- ✅ Breaking change (old pattern deprecated)
- ✅ Critical pattern everyone must follow
- ✅ Architectural decision affecting multiple issues
- ✅ Pattern preventing common mistakes

**When NOT to Add**:
- ❌ Issue-specific implementation details
- ❌ Minor refactorings
- ❌ Bug fixes (unless reveal pattern)
- ❌ Documentation updates

**Process**:
1. Run `scripts/compact-issue.sh`
2. Script prompts for architectural significance
3. If yes: Script adds template entry
4. Customize entry with specifics
5. Entry gets committed with organizational learning

### For Humans Reviewing History

**Finding Patterns**:
```bash
# Quick scan of all breaking changes
cat .orchestration/ARCHITECTURAL-CHANGELOG.md

# Deep dive on specific issue
cat .orchestration/organizational-learning-{issue}.md

# Current project state
cat CLAUDE.md
```

---

## Maintenance

### Preventing Bloat
- Keep changelog entries concise (details in org learning files)
- Archive entries older than 6 months to separate file
- Reference detailed files rather than duplicating content

### Quality Standards
- Each entry must answer: What changed? Why? How to migrate?
- Breaking changes must document both old and new patterns
- Critical patterns must explain when to use
- All entries must reference detailed documentation

### Migration Script
```bash
# Mine historical patterns
./scripts/migrate-architectural-changelog.sh

# Reviews all organizational-learning-*.md files
# Identifies potential architectural patterns
# Outputs candidates for manual review
```

---

## Benefits

### For Agents (Issue #94 Goals)
- ✅ **90% token reduction**: 5K vs 50K for pattern discovery
- ✅ **Fast onboarding**: Read one file vs searching 20+
- ✅ **Avoid deprecated patterns**: Centralized index
- ✅ **Context-aware implementation**: Know architectural constraints

### For Humans
- 📊 **Audit trail**: See how architecture evolved
- 🔍 **Pattern discovery**: Find relevant patterns quickly
- 📚 **Documentation**: Serves as architectural history
- 🤝 **Onboarding**: New contributors see evolution

### For Project
- 🎯 **Consistency**: Patterns applied uniformly
- 🚫 **Regression prevention**: Deprecated patterns blocked
- 📈 **Knowledge accumulation**: Learning compounds over time
- ⚡ **Velocity**: Less time relearning, more time building

---

## Related

- **Issue #94**: Specification and implementation
- **12-Factor Agents**: Factor #3 - Own Your Context Window
- **Compaction System**: Organizational learning extraction
- **Session Logs**: State tracking during issue orchestration

---

**Last Updated**: 2025-10-20
**Status**: Active
**Version**: 1.0
