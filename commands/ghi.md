# /ghi - GitHub Issue Creation

Create concise GitHub issues based on description, with optional investigation.

## Usage

```
/ghi "Issue description"
# or with investigation
/ghi "Issue description" --investigate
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
3. **Submit**: Use `gh issue create` to submit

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

When user invokes `/ghi`:

1. **Parse Command**:
   - Extract description from quotes
   - Check for `--investigate` flag
   - Validate description is provided

2. **Standard Mode**:
   ```bash
   # Create basic issue
   gh issue create --title "Generated Title" --body "Issue Description
   
   **Problem:** [description]
   **Expected:** [expected behavior]
   **Environment:** [if relevant]"
   ```

3. **Investigation Mode**:
   ```bash
   # Research phase
   gh issue list --state all --search "[keywords]" --limit 10
   git log --oneline --grep="[keywords]" --since="1 month ago"  
   grep -r "[pattern]" src/ --include="*.ts" --include="*.tsx" | head -10
   
   # Then create enhanced issue
   gh issue create --title "Enhanced Title" --body "Detailed investigation results..."
   ```

## Example Output

### Standard Issue
```markdown
Title: "Login form validation not working on mobile"
Body: 
**Problem:** Form validation messages don't appear on mobile devices
**Expected:** Validation messages should be visible and accessible  
**Environment:** iOS Safari, Android Chrome
```

### Investigated Issue  
```markdown
Title: "Login form validation accessibility issue - mobile viewport"
Body:
**Problem:** Form validation messages don't appear on mobile devices

**Investigation Findings:**
- Found CSS media query hiding error messages <768px
- Root cause: `error-message` class has `display: none` in mobile styles
- Files affected: `src/styles/forms.css:234`
- Similar pattern in `src/components/LoginForm.tsx:45`

**Suggested Approach:**
- Replace `display: none` with `sr-only` class for accessibility
- Test with screen readers
- Update mobile-first CSS approach

**Risk Assessment:** Low - isolated CSS change, no breaking functionality
```

## Best Practices

- Always include clear problem statement
- Add reproduction steps when possible
- Reference specific files/components when investigating
- Use appropriate GitHub labels (bug, enhancement, etc.)
- Cross-reference related issues when found
- Include environment details for UI/browser issues