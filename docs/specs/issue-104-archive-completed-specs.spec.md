# Specification: Archive Completed Issue Specs to Reduce Token Overhead

**Issue:** #104
**Title:** Archive completed issue specs to reduce token overhead
**Status:** In Development
**Created:** 2025-10-20

---

## Problem Statement

Large completed issue spec files are consuming significant token budget when loaded into context unnecessarily. With 31 spec files totaling 13,111 lines (~16,000 tokens), the cognitive overhead for agents is substantial, especially when only active specs are relevant.

### Current State Analysis

**Spec Inventory:**
- Total: 31 spec files
- Total lines: 13,111
- Estimated tokens: ~16,000
- Location: `~/.claude/docs/specs/`
- Mix of: Active issues, closed issues, reference docs

**Top 5 Token Consumers (49% of overhead):**
1. `issue-85-document-roadmap-orchestrate.spec.md`: 2,142 lines
2. `iss-35-audit-command-documentation.spec.md`: 692 lines
3. `issue-15-enhance-migrate-orchestration.spec.md`: 613 lines
4. `issue-46-implement-phase-orchestration.spec.md`: 554 lines
5. `issue-70-reduce-token-usage-in-spec.spec.md`: 544 lines

**Pain Points:**
- No distinction between active and completed specs
- All specs loaded when priming context
- Historical specs rarely needed but always present
- Cognitive overhead for agents navigating spec list
- Slower context loading times

---

## Proposed Solution

### Architecture: Archive-Based Separation

Create a two-tier structure:
- **Active specs**: `docs/specs/` (current issues, reference docs)
- **Archived specs**: `docs/specs/archive/` (closed issues)

### Implementation Strategy

#### Phase 1: Create Archive Structure
```bash
mkdir -p docs/specs/archive/
```

#### Phase 2: Identify Closed Issues
Query GitHub to determine which specs correspond to closed issues:
```bash
gh issue list --state closed --limit 1000 --json number
```

#### Phase 3: Move Completed Specs
Move specs for closed issues to archive while preserving:
- Original filenames (for git history traceability)
- File metadata and timestamps
- Git history (move operation tracked)

**Exclusions (keep in active):**
- Specs for open issues
- Reference/template specs (if any)
- Specs marked as "living documents"

#### Phase 4: Update Tooling
Modify `scripts/spec.sh` to:
- Search active directory first
- Fall back to archive when needed
- Provide clear messaging about archive location

#### Phase 5: Create Archive Index
Generate `docs/specs/archive/README.md` with:
- Index of archived specs
- Issue numbers and titles
- Quick reference for finding old specs
- Instructions for accessing archived content

#### Phase 6: Documentation
Update `ARCHITECTURAL-CHANGELOG.md` with:
- Rationale for archiving strategy
- Guidelines for future archiving
- Archive access patterns

---

## Acceptance Criteria

### Functional Requirements
- [ ] Archive directory created at `docs/specs/archive/`
- [ ] All specs for closed issues moved to archive
- [ ] Specs for open issues remain in `docs/specs/`
- [ ] Archive indexed in `archive/README.md`
- [ ] `scripts/spec.sh` updated to search archive
- [ ] No broken references to moved specs
- [ ] Git history preserved for moved files

### Performance Requirements
- [ ] Token overhead reduced by ~60% (target: ~6,400 remaining tokens)
- [ ] Spec loading time improved
- [ ] Archive access time < 2 seconds

### Quality Requirements
- [ ] All tests passing
- [ ] No broken links or references
- [ ] Clear documentation of archive location
- [ ] Easy discovery mechanism for archived specs

---

## Technical Design

### Directory Structure
```
docs/specs/
├── archive/
│   ├── README.md (index)
│   ├── issue-3-enforcement-final.spec.md
│   ├── issue-4-functional-pipeline.spec.md
│   └── [other closed issue specs]
├── issue-104-archive-completed-specs.spec.md (this spec)
└── [active issue specs only]
```

### spec.sh Modifications

**Current behavior:**
```bash
# Only searches docs/specs/
find docs/specs/ -name "*.spec.md"
```

**Enhanced behavior:**
```bash
# Search active first, then archive
search_spec() {
  local pattern="$1"

  # Try active directory
  result=$(find docs/specs/ -maxdepth 1 -name "*${pattern}*.spec.md")

  # Fall back to archive
  if [[ -z "$result" ]]; then
    result=$(find docs/specs/archive/ -name "*${pattern}*.spec.md")
    [[ -n "$result" ]] && echo "[ARCHIVE] $result" || echo "Not found"
  else
    echo "$result"
  fi
}
```

### Archive README Template

```markdown
# Archived Issue Specifications

This directory contains specifications for **closed issues**. These specs are preserved for historical reference and organizational learning but are no longer actively maintained.

## Quick Index

| Issue # | Title | Lines | Closed Date |
|---------|-------|-------|-------------|
| #3 | Enforcement Final | 245 | 2025-09-15 |
| ... | ... | ... | ... |

## Accessing Archived Specs

Use `scripts/spec.sh` to search across both active and archived specs:
```bash
./scripts/spec.sh search <issue-number>
```

Archived specs will be marked with `[ARCHIVE]` prefix.

## Archiving Guidelines

Specs should be archived when:
- Issue is closed and merged
- No active references in codebase
- Moved to archive via `/compact-issue` workflow

Do NOT archive:
- Specs for open issues
- Reference/template documents
- Specs marked as "living documents"
```

---

## Implementation Plan

### Task Breakdown

1. **Setup Archive Structure** (30 min)
   - Create `docs/specs/archive/` directory
   - Initialize archive README template
   - Commit infrastructure

2. **Identify Closed Issues** (15 min)
   - Run `gh issue list --state closed`
   - Extract issue numbers
   - Cross-reference with spec filenames
   - Generate move list

3. **Move Specs to Archive** (20 min)
   - Use `git mv` for each closed issue spec
   - Verify no broken references
   - Commit moves in batches

4. **Update spec.sh** (30 min)
   - Implement archive search fallback
   - Add `[ARCHIVE]` prefix to output
   - Test search functionality
   - Update help text

5. **Generate Archive Index** (20 min)
   - Scan archived specs
   - Extract metadata (lines, issue #, title)
   - Generate README table
   - Commit index

6. **Update Documentation** (15 min)
   - Add entry to ARCHITECTURAL-CHANGELOG.md
   - Document archiving guidelines
   - Update any references to spec locations

7. **Validation** (20 min)
   - Verify token reduction via audit
   - Test spec.sh search across both locations
   - Confirm no broken references
   - Validate git history preserved

**Total Estimated Time:** 2.5 hours

---

## Testing Strategy

### Test Cases

1. **Archive Creation**
   - Verify directory exists
   - Confirm permissions correct
   - Check git tracking

2. **Spec Movement**
   - All closed issue specs moved
   - All open issue specs remain
   - Git history intact

3. **Search Functionality**
   - Search finds active specs
   - Search finds archived specs
   - Archive specs marked clearly

4. **Reference Integrity**
   - No broken links to moved specs
   - Commands still function
   - Scripts can locate specs

5. **Token Reduction**
   - Run token audit before/after
   - Verify ~60% reduction
   - Confirm context loading faster

### Test Script
```bash
# Validate archive structure
test -d docs/specs/archive/ || echo "FAIL: Archive missing"

# Verify closed issue specs archived
closed_count=$(gh issue list --state closed --json number -q '.[].number' | wc -l)
archived_count=$(ls docs/specs/archive/*.spec.md | wc -l)
echo "Closed: $closed_count, Archived: $archived_count"

# Test spec.sh search
./scripts/spec.sh search 3 | grep -q "issue-3" || echo "FAIL: Search broken"

# Verify no active closed specs
for spec in docs/specs/*.spec.md; do
  issue_num=$(basename "$spec" | grep -oE '[0-9]+')
  status=$(gh issue view "$issue_num" --json state -q '.state' 2>/dev/null)
  [[ "$status" == "CLOSED" ]] && echo "FAIL: Closed spec in active: $spec"
done
```

---

## Risk Assessment

### Risk Level: **LOW**

**Mitigations:**
- Using `git mv` preserves history
- Original filenames maintained
- Reversible operation (can move back)
- No file deletion
- Incremental validation at each step

### Rollback Plan
```bash
# If issues discovered, move specs back:
git mv docs/specs/archive/*.spec.md docs/specs/
git commit -m "Rollback: Restore archived specs to active directory"
```

---

## Success Metrics

### Quantitative
- **Token Reduction:** 60% (target: ~9,600 tokens saved)
- **Specs Archived:** 20-25 specs
- **Active Specs Remaining:** 6-11 specs
- **Search Performance:** < 2 seconds for any spec

### Qualitative
- Clearer distinction between active and historical specs
- Reduced cognitive load for agents
- Improved spec navigation
- Maintained organizational learning

---

## Dependencies

**Required:**
- `gh` CLI (GitHub CLI) installed
- Git repository access
- Write permissions to docs/specs/

**Optional:**
- Token audit script (for validation)
- Spec search analytics

---

## Future Enhancements

1. **Automated Archiving:** Hook into `/compact-issue` to auto-archive on close
2. **Archive Rotation:** Move very old specs to deep archive after X months
3. **Spec Analytics:** Track which archived specs are accessed (measure value)
4. **Search Optimization:** Index specs for faster search
5. **Version Control:** Track spec evolution through archive

---

## Related Issues

- Issue #70: Reduce token usage in spec (similar optimization)
- Issue #85: Document roadmap orchestrate (large spec to archive)
- Issue #97: Fix spec location inconsistency (spec path management)

---

## Organizational Learning

### Pattern: Two-Tier Documentation Architecture
When documentation grows beyond cognitive limits, separate by lifecycle:
- **Active tier:** Current work, frequently referenced
- **Archive tier:** Historical reference, rarely accessed

**Benefits:**
- Reduced cognitive overhead
- Preserved organizational memory
- Improved navigation
- Better performance

**When to apply:**
- Documentation > 10,000 tokens
- Mix of active and historical content
- Search becoming unwieldy
- Context loading slow

### Anti-Pattern: Flat Historical Accumulation
Keeping all historical documents in active workspace creates:
- Cognitive overload
- Slower navigation
- Diluted focus
- Unnecessary context consumption

**Resolution:** Implement lifecycle-based separation with clear archiving criteria.

---

**Status:** Ready for implementation
**Next Step:** Create archive structure and begin moving closed issue specs
**Estimated Completion:** 2.5 hours
