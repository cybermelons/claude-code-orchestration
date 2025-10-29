# Issue #126: Retire terminal-worker-implementer Agent

## Problem Statement

The terminal-worker-implementer agent violates the audit trail requirement by bypassing session-log.xml logging during implementation. When implement-agent spawns terminal-worker-implementer via the Task tool, the child agent performs file operations but does not directly log its actions to session-log.xml. This creates gaps in the audit trail that are critical for organizational learning and session reconstruction.

**Root Cause**: The terminal-worker-implementer pattern creates a two-tier implementation model where:
1. implement-agent coordinates at a high level
2. terminal-worker-implementer executes file changes in isolation

This isolation breaks the real-time logging requirement, as terminal-worker-implementer cannot reliably update session-log.xml during implementation.

## Proposed Solution

Remove the terminal-worker-implementer agent entirely and have implement-agent perform file operations directly using Read, Edit, and Write tools. This creates a single-tier implementation model where all actions are logged in real-time to session-log.xml.

**Benefits**:
- Real-time audit trail during implementation
- Simplified architecture (one agent, not two)
- Direct session-log.xml updates
- No coordination overhead between agents
- Clearer responsibility boundaries

## Acceptance Criteria

1. **Archive Terminal Worker Agent**
   - Move `/Users/cybermelon/.claude/agents/terminal-worker-implementer.md` to `/Users/cybermelon/.claude/archived-agents/terminal-worker-implementer.md`
   - Preserve original content for historical reference

2. **Update Implement Agent Behavior**
   - Remove all references to spawning terminal-worker-implementer from `/Users/cybermelon/.claude/agents/implement-agent.md`
   - Update "ALWAYS Behaviors" to include direct file operations
   - Update "NEVER Behaviors" to remove prohibition on direct implementation
   - Update "Coordinate Workers" section to describe direct implementation instead
   - Update tool permissions to include Edit and MultiEdit
   - Add session-log.xml logging responsibilities

3. **Remove Terminal Worker Permissions**
   - Remove `Task(terminal-worker-implementer:*)` permission from `/Users/cybermelon/.claude/settings.json`
   - Keep task-decomposer and spec-sync-validator permissions intact

4. **Update Orchestration Documentation**
   - Remove terminal-worker-implementer references from `/Users/cybermelon/.claude/commands/prime_issue_orchestration.md`
   - Update execute phase automation section to describe direct implementation
   - Update phase agent examples in CLAUDE.md

5. **Search and Update All Documentation**
   - Search for "terminal-worker-implementer" across all documentation
   - Update references to describe new direct implementation model
   - Update any workflow diagrams or architecture docs

6. **Validation**
   - Verify implement-agent can successfully log to session-log.xml during file operations
   - Confirm no broken references to terminal-worker-implementer remain
   - Test that spawning implement-agent works without permission errors

## Implementation Plan

### Phase 1: Archive Agent File
1. Create archived-agents/ directory if it doesn't exist
2. Move terminal-worker-implementer.md to archived-agents/
3. Commit: "archive: move terminal-worker-implementer to archived-agents"

### Phase 2: Update Implement Agent
1. Read implement-agent.md to understand current structure
2. Update frontmatter to add Edit and MultiEdit tools
3. Rewrite "ALWAYS Behaviors" to include direct implementation
4. Rewrite "NEVER Behaviors" to remove implementation prohibition
5. Rewrite "COORDINATE_WORKERS" state to describe direct file operations
6. Add session-log.xml logging protocol
7. Remove all terminal-worker-implementer spawn examples
8. Commit: "refactor: update implement-agent for direct implementation"

### Phase 3: Update Settings Permissions
1. Read settings.json
2. Locate terminal-worker-implementer permission entry
3. Remove the permission line
4. Validate JSON syntax
5. Commit: "config: remove terminal-worker-implementer permission"

### Phase 4: Update Orchestration Docs
1. Read prime_issue_orchestration.md
2. Update execute phase automation section
3. Remove terminal-worker spawn examples
4. Update with direct implementation pattern
5. Commit: "docs: update orchestration for direct implementation"

### Phase 5: Global Documentation Sweep
1. Search codebase for "terminal-worker-implementer"
2. Update CLAUDE.md if it contains references
3. Update any other documentation files found
4. Commit: "docs: remove terminal-worker references from documentation"

### Phase 6: Validation
1. Test spawning implement-agent in a test worktree
2. Verify no permission errors
3. Verify session-log.xml logging works
4. Document any issues found

## Technical Considerations

### Session-Log.xml Logging Pattern

The implement-agent must now include explicit session-log.xml updates after file operations:

```python
# After completing a task step
bash_command = """
python3 -c "
import xml.etree.ElementTree as ET
from datetime import datetime

tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

# Find current phase
phase = root.find('.//phase[@status=\"in_progress\"]')
actions = phase.find('actions')

# Create action entry
action = ET.SubElement(actions, 'action')
action.set('timestamp', datetime.utcnow().isoformat() + 'Z')
action.set('status', 'completed')

type_elem = ET.SubElement(action, 'type')
type_elem.text = 'file_modified'

details_elem = ET.SubElement(action, 'details')
details_elem.text = 'Modified file_path: description'

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
"
"""
```

### Tool Permissions Update

implement-agent frontmatter should include:
```yaml
tools: Read, Write, Edit, MultiEdit, Bash, TodoWrite, Task
```

### State Machine Changes

The COORDINATE_WORKERS state should be renamed to IMPLEMENT_TASKS and should:
- Read target files
- Apply changes using Edit/Write tools
- Log changes to session-log.xml
- Update TodoWrite progress
- Commit changes via git
- Move to next task

## Non-Goals

- This does NOT affect task-decomposer agent (still used for breaking down specs)
- This does NOT affect spec-sync-validator agent (still used for validation)
- This does NOT change the overall phase workflow (discussion → execute → validate → compact → complete)

## Risk Assessment

**Low Risk**: This change simplifies the architecture and removes an abstraction layer. The main risk is ensuring implement-agent properly logs to session-log.xml, which can be validated through testing.

**Rollback Strategy**: If issues arise, restore terminal-worker-implementer.md from archived-agents/ and revert implement-agent changes.

## Success Metrics

- implement-agent can execute file changes directly
- session-log.xml contains real-time implementation logs
- No permission errors when spawning implement-agent
- All acceptance criteria met
- Documentation accurately reflects new architecture

---

**Specification Status**: Finalized
**Created**: 2025-10-22
**Issue**: #126
**Repository**: cybermelons/claude-code-repo
