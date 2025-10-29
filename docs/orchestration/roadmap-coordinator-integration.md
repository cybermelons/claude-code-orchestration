# Roadmap-Coordinator Integration

## Overview

The `/roadmap` command now supports both interactive (agent-based) and automated (coordinator-based) workflows through the `--execute` flag.

## Architecture

```
┌─────────────┐
│ roadmap.sh  │
└──────┬──────┘
       │
       ├─────────────────────────────────────┐
       │                                     │
       ▼                                     ▼
┌──────────────┐                   ┌─────────────────┐
│ Interactive  │                   │ Automated Mode  │
│ Mode         │                   │ (--execute)     │
│              │                   │                 │
│ Spawn agent  │                   │ 1. Generate     │
│ via Task     │                   │    prompt       │
│ tool         │                   │ 2. Execute via  │
│              │                   │    claude CLI   │
│              │                   │ 3. Parse JSON   │
│              │                   │ 4. Apply via    │
│              │                   │    coordinator  │
└──────────────┘                   └─────────────────┘
```

## Usage

### Interactive Mode (Default)

```bash
/roadmap view              # Spawn agent for roadmap view
/roadmap update            # Spawn agent for roadmap editing
/roadmap sync              # Spawn agent for auto-reconciliation
```

The agent spawns in Claude Code's interactive session and can engage with the user.

### Automated Mode (New)

```bash
/roadmap --execute view    # Automated view via coordinator
/roadmap --execute sync    # Automated sync via coordinator
/roadmap --execute update  # Automated update via coordinator
```

The automated mode:
1. Generates mode-specific prompt templates
2. Invokes `claude -p <prompt>` to execute the prompt
3. Parses JSON proposal from claude output
4. Applies proposal via `orchestrator-coordinator.sh propose`

## Workflow Details

### 1. Prompt Generation

For each mode (view/sync/update), a specific prompt is generated:

- **view**: Load roadmap, scan worktrees, detect drift, return status JSON
- **sync**: Auto-detect issues, reconcile roadmap.md, return update JSON
- **update**: Guide interactive updates, return change JSON

Prompts are saved to `/tmp/roadmap-<mode>-prompt-<timestamp>.txt`

### 2. Claude Execution

```bash
claude -p /tmp/roadmap-view-prompt-1234567890.txt > /tmp/roadmap-output-1234567890.json
```

Output captured to temp file.

### 3. JSON Parsing

Python extracts JSON object from claude output (may have surrounding text):

```python
json_match = re.search(r'\{.*\}', content, re.DOTALL)
proposal = json.loads(json_match.group(0))
```

Parsed proposal saved to `/tmp/roadmap-proposal-<timestamp>.json`

### 4. Coordinator Application

```bash
scripts/orchestrator-coordinator.sh propose /tmp/roadmap-proposal-1234567890.json
```

The coordinator's `propose` operation validates and applies the JSON proposal.

## JSON Proposal Format

All modes return a JSON proposal with this structure:

```json
{
  "type": "roadmap_update",
  "mode": "view|sync|update",
  "changes": [
    {
      "action": "display_status|update_file",
      "file": ".orchestration/roadmap.md",
      "sections_to_update": {
        "Active Work": ["Issue #X: ..."],
        "Completed This Quarter": ["Issue #Y: ..."]
      }
    }
  ]
}
```

## Benefits

### Interactive Mode
- User engagement and clarification
- Complex decision-making
- Exploratory analysis

### Automated Mode
- Scripted workflows
- CI/CD integration
- Scheduled sync operations
- Batch processing

## Error Handling

Each step validates and provides clear error messages:

```
❌ Error executing claude CLI
❌ Failed to parse JSON from output
❌ Proposal application failed
❌ Coordinator script not found
```

Temp files cleaned up on both success and failure.

## Future Enhancements

1. **Dry-run mode**: `--execute --dry-run` to preview changes
2. **Approval workflow**: Interactive confirmation before applying
3. **Parallel execution**: Run multiple modes concurrently
4. **Rollback support**: Checkpoint before applying proposals
5. **Metrics tracking**: Log execution times and success rates

## See Also

- `scripts/orchestrator-coordinator.sh` - Deterministic state machine
- `commands/roadmap.sh` - Command implementation
- `docs/functional-orchestration-architecture.md` - Overall architecture
