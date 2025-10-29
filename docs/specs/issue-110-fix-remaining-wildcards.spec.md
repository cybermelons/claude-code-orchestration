# Specification: Fix Remaining Invalid Permission Wildcard Patterns

**Issue**: #110
**Created**: 2025-10-20
**Status**: FINALIZED

## Problem Statement

After PR #108 fixed the space-to-colon wildcard syntax in settings.json (568 conversions), a comprehensive scan revealed **128 additional invalid wildcard patterns** that violate Claude Code IAM rules. These patterns render affected Bash permissions non-functional.

## IAM Wildcard Rules (Reference)

From Claude Code IAM documentation:
- Wildcards can **ONLY** appear at the **END** of patterns
- Syntax must be `:*` (colon-asterisk) for prefix matching
- Wildcards in the **middle** are **NOT supported**
- Pattern format: `Bash(command subcommand:*)`

## Pattern Categories

### Category 1: Fundamentally Broken (17 patterns)
**Characteristics**: Patterns starting with wildcard
**Fix Strategy**: REMOVE - cannot be salvaged
**Rationale**: Wildcards must be at END only

**Examples**:
```
Bash(* | jq)              → REMOVE
Bash(* | jq .)            → REMOVE
Bash(* | yq*)             → REMOVE
Bash(* |:*)               → REMOVE
Bash(* >:*)               → REMOVE
Bash(* >>:*)              → REMOVE
Bash(* 2>&1*)             → REMOVE
Bash(* 2>:*)              → REMOVE
Bash(* <:*)               → REMOVE
Bash(* <<:*)              → REMOVE
Bash(* <<<:*)             → REMOVE
Bash(* &&:*)              → REMOVE
Bash(* ||:*)              → REMOVE
Bash(* ;:*)               → REMOVE
Bash(* &)                 → REMOVE
Bash(* | nc -l*)          → REMOVE (security risk)
Bash(* | netcat -l*)      → REMOVE (security risk)
Bash(* | socat:*)         → REMOVE (security risk)
Bash(* | base64 -d | sh*) → REMOVE (security risk)
Bash(* | base64 -d | bash*) → REMOVE (security risk)
```

### Category 2: Middle Wildcards (60+ patterns)
**Characteristics**: Wildcards appear in middle of command
**Fix Strategy**: Convert to prefix-only OR remove
**Rationale**: IAM doesn't support middle wildcards

**Decision Matrix**:
- **Docker commands**: Convert to prefix patterns
  - `Bash(docker logs * --tail*)` → `Bash(docker logs:*)`
  - `Bash(docker exec * printenv*)` → `Bash(docker exec:*)`

- **Piped commands**: Convert to prefix patterns
  - `Bash(curl * | jq*)` → `Bash(curl:*)` OR `Bash(jq:*)`
  - `Bash(docker logs * | grep*)` → `Bash(docker logs:*)`

- **SSH commands**: Remove (too dangerous)
  - `Bash(ssh * "cd * && *")` → REMOVE

- **Database commands**: Convert to prefix
  - `Bash(psql -h * -U * -d:*)` → `Bash(psql:*)`

**Examples**:
```
Bash(docker logs * --tail*)     → Bash(docker logs:*)
Bash(docker logs * | grep*)     → Bash(docker logs:*)
Bash(docker exec * printenv*)   → Bash(docker exec:*)
Bash(curl * | jq*)              → Bash(curl:*) OR Bash(jq:*)
Bash(ssh * "cd * && *")         → REMOVE
Bash(psql -h * -U * -d:*)       → Bash(psql:*)
```

### Category 3: Suffix Wildcards Missing Colon (50+ patterns)
**Characteristics**: Suffix wildcard using `*` instead of `:*`
**Fix Strategy**: Replace `*)` with `:*)`
**Rationale**: Simple syntax correction

**Examples**:
```
Bash(node *.js*)          → Bash(node *.js:*)
Bash(tail -f *.log*)      → Bash(tail -f *.log:*)
Bash(grep * .env*)        → Bash(grep * .env:*)
Bash(python *.py*)        → Bash(python *.py:*)
Bash(cat *.txt*)          → Bash(cat *.txt:*)
```

### Category 4: Complex Shell Constructs (10+ patterns)
**Characteristics**: Shell loops, conditionals with wildcards
**Fix Strategy**: REMOVE - too permissive
**Rationale**: These patterns grant overly broad permissions

**Examples**:
```
Bash(for * in *; do *; done*)   → REMOVE
Bash(while *; do *; done*)      → REMOVE
Bash(if *; then *; fi*)         → REMOVE
Bash(case * in:*) *;; esac*)    → REMOVE
```

## Implementation Approach

### Phase 1: Analysis
1. Extract all `Bash(...)` patterns from settings.json
2. Categorize each pattern (1-4)
3. Generate transformation plan
4. Create backup of settings.json

### Phase 2: Automated Conversion
Create/enhance script `scripts/fix-remaining-wildcards.sh`:

**Category 1 Detection**:
```bash
# Pattern: starts with Bash(*
if [[ "$pattern" =~ ^Bash\(\*\  ]]; then
  action="REMOVE"
fi
```

**Category 2 Detection**:
```bash
# Pattern: wildcard not at end
if [[ "$pattern" =~ \*[^)]*[^:*] ]]; then
  action="CONVERT_TO_PREFIX"
fi
```

**Category 3 Conversion**:
```bash
# Pattern: ends with *) instead of :*)
sed 's/\*)/:\*)/g'
```

**Category 4 Detection**:
```bash
# Pattern: shell constructs
if [[ "$pattern" =~ (for|while|if|case)\  ]]; then
  action="REMOVE"
fi
```

### Phase 3: Manual Review
Generate review report showing:
- Patterns to be removed (Categories 1, 4)
- Patterns to be converted (Categories 2, 3)
- Security implications

### Phase 4: Apply Changes
1. Run conversion script
2. Validate JSON syntax
3. Compare before/after
4. Test permission matching

### Phase 5: Validation
1. JSON validation: `jq . settings.json`
2. Pattern count verification
3. No invalid wildcards remain
4. Permission system functional

## Acceptance Criteria

1. All 128 invalid patterns addressed
2. Category 1 patterns removed (17 patterns)
3. Category 2 patterns converted to prefix or removed (60+ patterns)
4. Category 3 patterns corrected (50+ patterns)
5. Category 4 patterns removed (10+ patterns)
6. JSON validation passes
7. No wildcards in middle of patterns
8. All suffix wildcards use `:*` syntax
9. Conversion script handles all categories
10. Documentation updated with wildcard rules

## Security Considerations

**High Risk Patterns to Remove**:
- `Bash(* | base64 -d | sh*)` - arbitrary code execution
- `Bash(* | base64 -d | bash*)` - arbitrary code execution
- `Bash(* | nc -l*)` - network listener
- `Bash(* | netcat -l*)` - network listener
- `Bash(* | socat:*)` - network relay
- `Bash(curl * | sh*)` - download and execute
- `Bash(wget * | sh*)` - download and execute
- `Bash(ssh * "cd * && *")` - remote execution

**Rationale**: These patterns could allow arbitrary command execution if the permission system were to interpret them.

## Files Affected

- `/Users/cybermelon/.claude/settings.json` - primary target
- `scripts/fix-remaining-wildcards.sh` - conversion script (create/enhance)
- `docs/specs/issue-110-fix-remaining-wildcards.spec.md` - this spec

## Success Metrics

- **Before**: 128 invalid wildcard patterns
- **After**: 0 invalid wildcard patterns
- **JSON Validity**: Must pass `jq` validation
- **Permission System**: Must function correctly after changes

## Testing Plan

1. **Pre-conversion validation**:
   - Count invalid patterns: expect 128
   - Validate JSON syntax
   - Backup settings.json

2. **Post-conversion validation**:
   - Count invalid patterns: expect 0
   - Validate JSON syntax
   - Compare pattern counts
   - Verify no wildcards in middle
   - Verify all suffix wildcards use `:*`

3. **Functional testing**:
   - Test permission matching with valid patterns
   - Verify no regressions in permission system

## Rollback Plan

If validation fails:
1. Restore from backup: `settings.json.backup`
2. Review conversion script errors
3. Re-run with fixes
4. Validate again

## Open Questions

None - specification is complete and finalized.

## References

- PR #108: Fixed space-to-colon conversions (568 patterns)
- Claude Code IAM docs: https://docs.claude.com/en/docs/claude-code/iam#configuring-permissions
- Issue #110: GitHub issue tracking this work
