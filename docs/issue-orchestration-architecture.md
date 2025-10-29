# Issue Orchestration Architecture

## Complete Workflow Diagram

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                            ISSUE ORCHESTRATION WORKFLOW                         │
└─────────────────────────────────────────────────────────────────────────────────┘

User Input                    Orchestrator                    Phase Agents
    │                              │                               │
    │  /issue 60                   │                               │
    ├──────────────────────────────>                               │
    │                              │                               │
    │                    ┌─────────────────────┐                   │
    │                    │  Load Context &     │                   │
    │                    │  Assess State       │                   │
    │                    └─────────────────────┘                   │
    │                              │                               │
    │                              ▼                               │
    │                    ╔═══════════════════╗                     │
    │                    ║  DISCUSSION PHASE ║                     │
    │                    ╚═══════════════════╝                     │
    │                              │                               │
    │                              ├─────── Task ──────────>  ┌─────────────┐
    │                              │        spec-agent        │ spec-agent  │
    │                              │                          │   - Create   │
    │                              │                          │   - Review   │
    │                              │                          │   - Finalize │
    │                              │ <──── "spec finalized" ───└─────────────┘
    │                              │                               │
    │                              ▼                               │
    │                    ╔═══════════════════╗                     │
    │                    ║   EXECUTE PHASE   ║                     │
    │                    ╚═══════════════════╝                     │
    │                              │                               │
    │                              ├─────── Task ──────────>  ┌──────────────────┐
    │                              │     implement-agent       │ implement-agent  │
    │                              │                          │   - Decompose    │
    │                              │                          │   - Code         │
    │                              │                          │   - Test         │
    │                              │ <─ "implementation done" ─└──────────────────┘
    │                              │                               │
    │                              ▼                               │
    │                    ╔═══════════════════╗                     │
    │                    ║   COMPACT PHASE   ║ ← MANDATORY!        │
    │                    ╚═══════════════════╝                     │
    │                              │                               │
    │                              ├─────── Task ──────────>  ┌─────────────────┐
    │                              │      compact-agent        │ compact-agent   │
    │                              │                          │ - Extract learn │
    │                              │                          │ - Archive sess  │
    │                              │                          │ - Commit .orch  │
    │                              │ <─── "compaction done" ───└─────────────────┘
    │                              │                               │
    │  "merge"                      ▼                               │
    ├────────────>       ╔═══════════════════╗                     │
    │                    ║  COMPLETE PHASE   ║                     │
    │                    ╚═══════════════════╝                     │
    │                              │                               │
    │                              ├─────── Task ──────────>  ┌─────────────────┐
    │                              │       merge-agent         │ merge-agent     │
    │                              │                          │ - Check compact │
    │                              │                          │ - Create PR     │
    │                              │                          │ - Merge         │
    │                              │ <───── "PR merged" ───────└─────────────────┘
    │                              │                               │
    │  "cleanup"                   ▼                               │
    ├────────────>       ╔═══════════════════╗                     │
    │                    ║  CLEANUP PHASE    ║                     │
    │                    ╚═══════════════════╝                     │
    │                              │                               │
    │                              ├─────── Task ──────────>  ┌─────────────────┐
    │                              │      cleanup-agent        │ cleanup-agent   │
    │                              │                          │ - Verify compact│
    │                              │                          │ - Remove tree   │
    │                              │                          │ - Delete branch │
    │                              │ <─── "cleanup complete" ──└─────────────────┘
    │                              │                               │
    │                              ▼                               │
    │                    ┌─────────────────────┐                   │
    │ <───────────────── │   Issue Complete!   │                   │
    │                    └─────────────────────┘                   │
```

## Key Safety Features

```
┌──────────────────────────────────────────────────────────────────┐
│                     COMPACTION ENFORCEMENT                       │
├──────────────────────────────────────────────────────────────────┤
│                                                                  │
│  merge-agent                          cleanup-agent             │
│      │                                      │                   │
│      ▼                                      ▼                   │
│  ┌────────────────┐                  ┌────────────────┐        │
│  │ Check:         │                  │ Check:         │        │
│  │ pre-pr-creation│                  │ compaction-    │        │
│  │ .sh hook       │                  │ history.xml    │        │
│  └───────┬────────┘                  └───────┬────────┘        │
│          │                                    │                 │
│          ▼                                    ▼                 │
│    ┌──────────┐                        ┌──────────┐            │
│    │ Compact? │                        │ Compact? │            │
│    └────┬─────┘                        └────┬─────┘            │
│         │                                    │                  │
│    NO ──┼── YES                         NO ──┼── YES           │
│         │    │                               │    │             │
│         ▼    ▼                               ▼    ▼             │
│    ┌────────┐┌────────┐                ┌────────┐┌──────────┐  │
│    │ REFUSE ││ MERGE  │                │ REFUSE ││ CLEANUP  │  │
│    │        ││   PR   │                │        ││ WORKTREE │  │
│    └────────┘└────────┘                └────────┘└──────────┘  │
│                                                                  │
│  Result: Compaction CANNOT be skipped                           │
└──────────────────────────────────────────────────────────────────┘
```

## Command Interpretation Layer

```
┌─────────────────────────────────────────────────────────────────┐
│                    USER INPUT INTERPRETATION                     │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  User Says           CLAUDE.md            Action                │
│     │                    │                   │                  │
│     ▼                    ▼                   ▼                  │
│                                                                  │
│  "merge" ──────> Lookup Table ──────> Spawn merge-agent         │
│                                                                  │
│  "cleanup" ────> Lookup Table ──────> Spawn cleanup-agent       │
│                                                                  │
│  "close" ──────> Lookup Table ──────> Run /close command        │
│                                                                  │
│  "compact" ────> Lookup Table ──────> Spawn compact-agent       │
│                                                                  │
│  Result: Natural language → Deterministic workflow              │
└─────────────────────────────────────────────────────────────────┘
```

## Data Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                    ORGANIZATIONAL LEARNING FLOW                  │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  .context/                      compact-agent                   │
│  session-log.xml ──────────────────┐                            │
│  ├── manual-errors                  │                            │
│  ├── phases                         ▼                            │
│  └── tasks                 ┌─────────────────┐                  │
│                            │ Extract Patterns│                  │
│                            │ Archive Session │                  │
│                            └────────┬────────┘                  │
│                                     │                            │
│                 ┌───────────────────┼───────────────────┐       │
│                 ▼                   ▼                   ▼       │
│  .orchestration/       .orchestration/      .orchestration/     │
│  error-patterns.xml    compaction-          archived-sessions/  │
│  ├── manual patterns   history.xml          issue-60-session.xml│
│  ├── auto patterns                                               │
│  └── spec divergences                                            │
│                                                                  │
│  Result: Manual + Automatic learning preserved BEFORE cleanup   │
└─────────────────────────────────────────────────────────────────┘
```

## Why This Architecture Works

1. **Single Responsibility**: Each agent does ONE thing
2. **Mandatory Compaction**: Can't merge or cleanup without it
3. **Clear Handoffs**: Orchestrator just spawns agents
4. **Deterministic**: No ambiguity in command interpretation
5. **Fail-Safe**: Hooks and agents enforce workflow order
6. **Continuous Learning**: Manual + automatic error pattern capture preserves knowledge

## Manual Error Pattern Integration

The architecture now includes comprehensive manual error pattern capture:

### Capture Methods
- **Command-line logging**: Direct pattern capture during implementation
- **Phase transition checkpoints**: Automatic prompts at workflow boundaries
- **Pre-compaction review**: Final learning capture before archiving
- **Automatic validation**: Spec divergence detection during validation

### Integration Points
```
Phase Transitions → Manual Review Checkpoint → Pattern Capture
        ↓                       ↓                      ↓
   start-phase           checkpoint-errors      session-log.xml
                                ↓                      ↓
                         Interactive Prompts   <manual-errors>
                                                       ↓
                                               Compaction Process
                                                       ↓
                                          .orchestration/error-patterns.xml
```

### Learning Preservation
- Patterns captured in session-log.xml during active development
- Extracted and preserved during compaction process
- Available for analysis across multiple issues
- Searchable by keywords and context

See [Manual Error Patterns Guide](manual-error-patterns-guide.md) for detailed usage instructions.