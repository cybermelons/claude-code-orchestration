---
title: /ghic
description: Create GitHub issues in cybermelons/claude-code-repo
author: Claude
version: 1.0
category: github
dependencies: gh
---

# /ghic - GitHub Issue Claude Code Repo

Quick issue creation for `cybermelons/claude-code-repo` repository.

## Usage

```
/ghic "Issue description"
# or with investigation
/ghic "Issue description" --investigate
```

## Philosophy

Issues should be:
- **Concise**: Clear problem statement and expected outcome
- **Actionable**: Specific enough for implementation
- **Contextual**: Include relevant environment details when needed

## Standard Behavior

1. **Parse Description**: Extract key problem and expected behavior
2. **Generate Issue**: Create well-formatted GitHub issue with:
   - Clear title
   - Problem description
   - Expected behavior
   - Basic reproduction steps if applicable
3. **Submit**: Use `gh issue create -R cybermelons/claude-code-repo` to submit

## Investigation Mode (`--investigate`)

1. **Research Phase**: Before creating issue, investigate:
   - Search codebase for related patterns
   - Check recent commits and PRs
   - Review existing issues for duplicates
   - Analyze architecture for root causes
2. **Enhanced Issue**: Include investigation findings:
   - Potential root causes
   - Related files/components
   - Suggested approach
   - Risk assessment

## Implementation

When user invokes `/ghic`:

1. **Parse Command**:
   - Extract description from quotes
   - Check for `--investigate` flag
   - Validate description is provided

2. **Standard Mode**:
   ```bash
   # Create basic issue in claude-code-repo
   gh issue create -R cybermelons/claude-code-repo \
     --title "Generated Title" \
     --body "Issue Description

   **Problem:** [description]
   **Expected:** [expected behavior]
   **Environment:** [if relevant]"
   ```

3. **Investigation Mode**:
   ```bash
   # Research phase
   gh issue list -R cybermelons/claude-code-repo --state all --search "[keywords]" --limit 10
   git log --oneline --grep="[keywords]" --since="1 month ago"
   grep -r "[pattern]" --include="*.ts" --include="*.sh" --include="*.md" | head -10

   # Then create enhanced issue
   gh issue create -R cybermelons/claude-code-repo \
     --title "Enhanced Title" \
     --body "Detailed investigation results..."
   ```

## Example Output

### Standard Issue
```markdown
Title: "/issue-load fails on fresh clone"
Body:
**Problem:** Script fails to initialize .context directory on existing worktrees
**Expected:** Should gracefully handle missing .context and initialize it
**Environment:** Fresh clone, existing worktree-11
```

### Investigated Issue
```markdown
Title: "/issue-load initialization bug - missing .context handling"
Body:
**Problem:** Script fails to initialize .context directory on existing worktrees

**Investigation Findings:**
- Root cause: Script assumes .context exists in `issue-load.sh:156`
- Missing directory check before parsing session-log.xml
- Files affected: `~/.claude/commands/issue-load.sh`
- Similar pattern in `~/.claude/scripts/session-helpers.sh`

**Suggested Approach:**
- Add `.context` directory existence check
- Create directory structure if missing
- Initialize empty session-log.xml template
- Add error handling for edge cases

**Risk Assessment:** Low - defensive coding, no breaking changes
```

## Best Practices

- Always include clear problem statement
- Add reproduction steps when possible
- Reference specific files/components when investigating
- Use appropriate GitHub labels (bug, enhancement, etc.)
- Cross-reference related issues when found
- Include command/script names for tooling issues
