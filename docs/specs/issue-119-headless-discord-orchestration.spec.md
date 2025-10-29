# Specification: Headless Discord Bot Orchestration

**Issue**: #119
**Status**: Draft
**Created**: 2025-10-23
**Updated**: 2025-10-23 (Revised: Real Claude Code capabilities)

## Problem Statement

Current issue orchestration requires terminal access and interactive approval prompts. This prevents:
- Remote control when user is away from development machine
- Autonomous operation during long-running tasks
- Mobile/lightweight access to orchestration system
- Integration with chat platforms for team collaboration

Users need the ability to control Claude's issue orchestration through Discord, with the bot acting as the interface layer (replacing the terminal) for all interactions.

## Goals

1. Enable headless Claude execution without interactive prompts
2. Discord bot acts as liaison between user and Claude
3. Preserve existing permission and approval security model
4. Support full orchestration lifecycle remotely
5. Maintain audit trail and state persistence

## Architecture

### System Components

```
┌─────────────────────────────────────────────────────────────┐
│                         Human User                          │
└────────────────────────┬────────────────────────────────────┘
                         │ Reactions & Messages
                         ↓
┌─────────────────────────────────────────────────────────────┐
│                      Discord Platform                       │
└────────────────────────┬────────────────────────────────────┘
                         │ Events & API
                         ↓
┌─────────────────────────────────────────────────────────────┐
│                       Discord Bot                           │
│  - Reaction listener                                        │
│  - Claude spawner (--print mode)                            │
│  - Output parser (detect questions)                         │
│  - Session manager (--continue)                             │
│  - State reader (session-log.xml)                           │
└────────────────────────┬────────────────────────────────────┘
                         │ Spawns: claude --print --continue
                         ↓
┌─────────────────────────────────────────────────────────────┐
│                   Claude Code (Headless)                    │
│  - Runs with --print flag (non-interactive)                 │
│  - Uses issue-orchestrator agent                            │
│  - Reads session-log.xml (existing state)                   │
│  - Asks approval questions in output text                   │
│  - Returns JSON with session_id                             │
└────────────────────────┬────────────────────────────────────┘
                         │ Reads/Writes
                         ↓
┌─────────────────────────────────────────────────────────────┐
│                      State Files                            │
│  - session-log.xml: Phase tracking, task history            │
│  - .orchestration/: Organizational learning                 │
│  - worktrees/issue-N/: Isolated workspace                   │
└─────────────────────────────────────────────────────────────┘
```

### Core Execution Model: Conversational Headless Sessions

**Key Principle**: Claude Code runs in headless mode (`--print`) using existing issue-orchestrator approval gates. Bot manages the conversation by spawning Claude, parsing output for questions, and resuming with user responses.

```
┌─────────────────────────────────────────────────────────────┐
│ User Action (Discord Reaction: 🎯 Start issue #119)        │
└────────────────────┬────────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────────┐
│ Bot spawns Claude:                                          │
│   claude --print "/issue-load 119" \                        │
│         --output-format json \                              │
│         --continue                                          │
└────────────────────┬────────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────────┐
│ Claude (issue-orchestrator) runs:                          │
│  - Reads session-log.xml for current state                  │
│  - Executes discussion phase (creates spec)                 │
│  - Hits approval gate: "Spec finalized. Proceed to          │
│    implementation? (y/n)"                                   │
│  - Returns output + session_id                              │
└────────────────────┬────────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────────┐
│ Bot parses output:                                          │
│  - Detects question: "Proceed to implementation?"          │
│  - Reads session-log.xml (phase: discussion complete)       │
│  - Extracts session_id for resume                           │
└────────────────────┬────────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────────┐
│ Bot posts to Discord:                                       │
│  "📝 Spec finalized! What next?"                            │
│  ✅ Approve & implement | ✏️ Edit spec | ⏸️ Pause          │
└────────────────────┬────────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────────┐
│ User reacts: ✅                                             │
└────────────────────┬────────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────────┐
│ Bot resumes Claude with answer:                             │
│   claude --print "y" \                                      │
│         --output-format json \                              │
│         --continue                                          │
│  (Uses same session, Claude continues conversation)         │
└────────────────────┬────────────────────────────────────────┘
                     ↓
         [Loop continues until issue complete]
```

### Example Flows

**Flow 1: Smooth Execution (No Blocks)**
```
User: *reacts 🎯 Start*
Bot: Spawning Claude...

Claude: Creates spec → implements → tests → commits
        All operations auto-approved, no blocks
        Exits code 0

Bot: "✅ Implementation complete! Next:"
     [🚀 Push & Create PR] [🔄 Run More Tests] [✏️ Review Code]
```

**Flow 2: Multiple Blocks in One Phase**
```
User: *reacts 🎯 Start*
Bot: Spawning Claude...

Claude: Creates spec → needs approval to finalize
        Writes: user-prompt.json {"action": "approve_spec", ...}
        Exits code 2

Bot: "📝 Spec created! Next:"
     [✅ Approve Spec] [✏️ Edit Spec] [❌ Cancel]

User: *reacts ✅*
Bot: Spawning Claude...

Claude: Finalizes spec → starts implementation → needs approval to install pkg
        Writes: user-prompt.json {"action": "approve_command", ...}
        Exits code 2

Bot: "⚠️ Approval needed: `npm install new-package`. Next:"
     [✅ Approve] [❌ Deny] [💬 Discuss]

User: *reacts ✅*
Bot: Spawning Claude...

Claude: Installs pkg → implements → all done
        Exits code 0

Bot: "✅ Implementation complete! Next:"
     [🚀 Push Branch] [🔄 Test More]
```

**Flow 3: Autonomous Multi-Phase**
```
User: *reacts 🎯 Start*
Bot: Spawning Claude...

Claude: Spec → implement → validate → compact all in one run
        All auto-approved operations
        Exits code 0 after completing compact phase

Bot: "🎉 Ready for PR! Next:"
     [📝 Create PR] [✏️ Review Changes]
```

**Flow 4: User Stops Mid-Execution**
```
User: *reacts 🎯 Start*
Bot: "🔄 Running... React 🛑 to stop"
     [Shows 🛑 reaction]

Claude: Working on implementation...
        (Running for 5 minutes)

User: *reacts 🛑 (realizes wrong approach)*
Bot: "⏹️ Stopping issue #119..."
     *kills Claude process*
Bot: "🛑 Stopped by user. State saved."
     "React 🎯 to resume later."

[Later, after user fixes something...]

User: *reacts 🎯*
Bot: "🔄 Resuming issue #119..."
     *spawns Claude with --continue*

Claude: Reads session-log.xml, sees last completed task
        Continues from where it left off
```

## Claude Code Configuration (No Code Changes Needed!)

**Key Insight**: Claude Code already supports headless operation via `--print` flag. The Discord bot uses existing issue orchestration approval gates - no new Claude Code features required!

### 1. Headless Mode (Already Exists)

**Flag**: `--print` (or `-p`)

**Behavior**:
- Non-interactive execution - no TTY required
- Returns output to stdout then exits
- Suitable for daemon/bot spawning
- Supports multi-turn conversations via `--continue`

**Example**:
```bash
claude --print "/issue-load 119" --output-format json
# Returns JSON with output and session_id
```

### 2. Session Continuity (Already Exists)

**Flags**: `--continue` or `--resume SESSION_ID`

**Purpose**: Resume conversation from previous execution

- `--continue`: Resume most recent session
- `--resume SESSION_ID`: Resume specific session
- Maintains conversation context across spawns
- Bot uses `--continue` to keep same conversation thread

**Example**:
```bash
# First spawn
claude --print "/issue-load 119" --output-format json
# Returns: {"session_id": "abc123", ...}

# User answers question, bot continues conversation
claude --print "y" --output-format json --continue
# Continues same session, Claude remembers context
```

### 3. Issue Orchestrator Approval Gates (Already Built-In!)

**How it works**: The issue-orchestrator agent has built-in approval gates at critical points:

**Approval Gates** (from `agents/issue-orchestrator.md`):
1. **Before PR Creation**: "Ready to create PR for issue #X. Proceed? (y/n)"
2. **Before PR Merge**: "Ready to merge PR #X with --merge --delete-branch. Proceed? (y/n)"
3. **On Error/Blocking**: Presents options based on situation

**Bot's Role**:
- Parse Claude's output text for questions
- Detect patterns like "(y/n)", "Proceed?", etc.
- Present Discord reactions based on detected question
- Resume conversation with user's answer

**Example Output from Claude**:
```
Spec finalized successfully!

Ready to proceed to implementation phase? (y/n)
```

Bot detects this pattern and presents:
```
📝 Spec finalized!
✅ Yes, implement | ❌ No, wait
```

### 4. Permission Configuration (Already Exists!)

**Option 1: Pre-Approve Operations** (Recommended for Discord bot)

Configure `settings.json` with allow list for autonomous execution:

```json
{
  "permissions": {
    "allow": [
      "Read(**)",
      "Grep(**)",
      "Glob(**)",
      "Write(worktrees/**)",
      "Edit(worktrees/**)",
      "MultiEdit(worktrees/**)",
      "Bash(git status)",
      "Bash(git add:*)",
      "Bash(git commit:*)",
      "Bash(npm test)",
      "SlashCommand(/issue-load:*)",
      "SlashCommand(/spec:*)",
      "Task(issue-orchestrator:*)",
      "Task(implement-agent:*)",
      "Task(spec-agent:*)"
    ]
  }
}
```

**Option 2: Bypass Permissions** (For trusted environments only)

Use `bypassPermissions` mode to skip all prompts:

```bash
claude --print "/issue-load 119" \
  --permission-mode bypassPermissions \
  --output-format json \
  --continue
```

**Option 3: Accept Edits Mode**

Auto-approve file edits but still prompt for bash commands:

```json
{
  "defaultPermissionMode": "acceptEdits",
  "permissions": {
    "allow": [
      "Bash(git add:*)",
      "Bash(git commit:*)",
      "SlashCommand(/issue-load:*)"
    ]
  }
}
```

### 5. State Persistence (Already Built-In!)

**session-log.xml** already provides state persistence:
- Phase tracking with timestamps
- Task assignments and completions
- Commit hashes for each task
- Spec path and finalization status
- Hooks automatically log all Task tool uses

**Bot reads session-log.xml to**:
- Display current phase emoji (💬→⚡→✅→📦→🎉)
- Show progress ("3/5 tasks complete")
- Resume from correct point after errors

## Discord Bot Reference Architecture

### Bot Components

#### 1. Reaction Listener

**Responsibilities**:
- Monitor messages for reaction events
- Map reactions to commands
- Validate user permissions (who can control)
- Handle stop signal (🛑) by cancelling running Claude task

**Reaction Mappings**:
```python
COMMAND_EMOJIS = {
    '🎯': 'start',        # Start/resume issue
    '📝': 'edit_spec',    # Edit specification
    '✅': 'approve',      # Approve current action
    '❌': 'deny',         # Deny current action
    '⏸️': 'pause',        # Pause execution (wait for next input)
    '🛑': 'stop',         # Stop execution immediately (kill process)
    '🔀': 'compact',      # Run compaction
    '🚀': 'merge',        # Merge PR
}

PHASE_EMOJIS = {
    'discussion': '💬',
    'execute': '⚡',
    'validate': '✅',
    'compact': '📦',
    'complete': '🎉',
    'error': '❌',
    'paused': '⏸️',
    'stopped': '🛑',
}
```

**Stop Signal Handling**:
```python
# Track running tasks per issue
running_tasks = {}  # {issue_num: asyncio.Task}

@bot.event
async def on_reaction_add(reaction, user):
    if user.bot:
        return

    # Check if this is a stop signal
    if str(reaction.emoji) == "🛑":
        # Find issue number from message
        issue_num = extract_issue_from_message(reaction.message)

        if issue_num in running_tasks:
            # Cancel the running task
            running_tasks[issue_num].cancel()
            await reaction.message.channel.send(
                f"⏹️ Stopping issue #{issue_num}..."
            )
```

#### 2. Claude Spawner/Monitor

**Responsibilities**:
- Spawn Claude with appropriate flags
- Monitor process exit codes
- Handle stdout/stderr capture
- Restart on exit code 2 (needs approval)

**Pseudocode**:
```python
class ClaudeManager:
    def spawn(self, issue_num: int, resume: bool = False):
        cmd = ['claude', 'code', '--non-interactive', '--headless']
        if resume:
            cmd.append('--resume')
        cmd.append(f'/issue-load {issue_num}')

        self.process = subprocess.Popen(
            cmd,
            cwd=f'worktrees/issue-{issue_num}',
            stdout=PIPE,
            stderr=PIPE
        )

        return self.process

    def wait_and_check(self):
        exit_code = self.process.wait()

        if exit_code == 0:
            return 'success'
        elif exit_code == 1:
            return 'error'
        elif exit_code == 2:
            return 'needs_approval'
```

#### 3. Output Parser (Question Detector)

**Responsibilities**:
- Parse Claude's text output for approval questions
- Detect patterns like "(y/n)", "Proceed?", etc.
- Generate Discord reactions based on detected question type
- Track what question was asked for resume

**Question Patterns**:
```python
QUESTION_PATTERNS = [
    (r'Proceed to (\w+) phase\?.*\(y/n\)', 'phase_transition'),
    (r'Ready to create PR.*\(y/n\)', 'create_pr'),
    (r'Ready to merge PR.*\(y/n\)', 'merge_pr'),
    (r'Spec finalized.*Proceed.*\(y/n\)', 'approve_spec'),
]
```

**Pseudocode**:
```python
def parse_output_for_question(output_text: str):
    """
    Parse Claude's output to detect approval questions.
    Returns question_type and context.
    """
    for pattern, question_type in QUESTION_PATTERNS:
        match = re.search(pattern, output_text, re.IGNORECASE)
        if match:
            return {
                'type': question_type,
                'text': match.group(0),
                'context': match.groups() if match.groups() else []
            }

    return None  # No question detected

async def handle_question(question, channel):
    """Present question to user via Discord reactions"""

    # Map question types to reactions
    if question['type'] == 'phase_transition':
        msg = await channel.send(
            f"✅ {question['text']}\n"
            f"✅ Yes, proceed | ❌ No, wait"
        )
        await msg.add_reaction("✅")
        await msg.add_reaction("❌")

    elif question['type'] == 'create_pr':
        msg = await channel.send(
            f"📝 {question['text']}\n"
            f"✅ Create PR | 👀 Review first | ❌ Cancel"
        )
        await msg.add_reaction("✅")
        await msg.add_reaction("👀")
        await msg.add_reaction("❌")

    # Wait for user reaction
    reaction, user = await bot.wait_for('reaction_add', ...)

    # Convert reaction to text answer
    if str(reaction.emoji) == "✅":
        return "y"
    elif str(reaction.emoji) == "❌":
        return "n"
    else:
        return None  # Pause
```

#### 4. State Poller

**Responsibilities**:
- Poll session-log.xml while Claude runs
- Detect phase changes
- Update Discord message reactions

**Pseudocode**:
```python
async def monitor_session(issue_num: int, message_id: int):
    session_path = f'worktrees/issue-{issue_num}/.context/session-log.xml'
    last_phase = None

    while claude_manager.is_running():
        await asyncio.sleep(5)

        # Parse session-log.xml
        tree = ET.parse(session_path)
        current_phase = tree.find('.//metadata/current-phase').text

        # Update reactions if phase changed
        if current_phase != last_phase:
            await update_message_reactions(
                message_id,
                PHASE_EMOJIS[current_phase]
            )
            last_phase = current_phase
```

#### 5. Main Orchestration Loop

**Actual Implementation**:
```python
async def orchestrate_issue(issue_num: int, channel):
    """
    Main loop: spawn Claude → parse output → handle questions → repeat
    """
    status_msg = await channel.send(
        f"🤖 **Issue #{issue_num}**: Starting orchestration...\n"
        f"Status: 🔄 Running\n"
        f"React 🛑 to stop"
    )
    await status_msg.add_reaction("🛑")

    session_active = True
    claude_process = None

    while session_active:
        # Spawn Claude in headless mode (non-blocking)
        claude_process = subprocess.Popen(
            ['claude', '--print', f'/issue-load {issue_num}',
             '--output-format', 'json',
             '--continue'],
            cwd=f'worktrees/issue-{issue_num}',
            stdout=PIPE,
            stderr=PIPE,
            text=True
        )

        # Wait for either process completion OR stop signal
        try:
            stdout, stderr = await asyncio.wait_for(
                asyncio.create_task(
                    asyncio.to_thread(claude_process.communicate)
                ),
                timeout=None  # Wait indefinitely, stop via reaction
            )
            result_code = claude_process.returncode
        except asyncio.CancelledError:
            # User reacted with 🛑 - kill Claude process
            claude_process.terminate()
            try:
                claude_process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                claude_process.kill()

            await status_msg.edit(content="🛑 Stopped by user")
            await channel.send(
                "Orchestration stopped. State saved.\n"
                "React 🎯 to resume later."
            )
            break

        # Parse JSON response
        response = json.loads(result.stdout)
        output_text = response.get('output', '')
        session_id = response.get('session_id')

        # Update status from session-log.xml
        session = read_session_log(issue_num)
        current_phase = session['current-phase']
        await update_status_emoji(status_msg, current_phase)

        # Check if Claude asked a question
        question = parse_output_for_question(output_text)

        if question:
            # Claude is asking for approval
            answer = await handle_question(question, channel)

            if answer:
                # User responded - resume with answer
                result = subprocess.run(
                    ['claude', '--print', answer,
                     '--output-format', 'json',
                     '--continue'],
                    cwd=f'worktrees/issue-{issue_num}',
                    capture_output=True,
                    text=True
                )
                # Loop continues
            else:
                # User chose to pause
                await channel.send("⏸️ Paused")
                break

        elif result.returncode != 0:
            # Error occurred
            await channel.send(
                f"❌ Error: {result.stderr}\n"
                f"React 🔄 to retry, ❌ to abort"
            )
            # Handle error recovery...
            break

        elif current_phase == 'complete':
            # Issue fully complete!
            await channel.send("🎉 Issue complete!")
            break

        else:
            # Claude finished without question - might be done
            # Read session to see if there's more work
            if session.get('blocking_actions'):
                # Still work to do, loop continues
                continue
            else:
                # All done
                await channel.send("✅ All phases complete!")
                break
```

## Interface Contracts

### 1. session-log.xml Schema

**Bot reads these fields**:
```xml
<issue-session>
  <metadata>
    <issue-number>119</issue-number>
    <current-phase>execute</current-phase>
    <worktree>/path/to/worktree</worktree>
  </metadata>
  <phases>
    <phase name="discussion" status="completed"/>
    <phase name="execute" status="in_progress"/>
  </phases>
</issue-session>
```

**Required guarantees**:
- `current-phase` always accurate
- `status` values: `pending`, `in_progress`, `completed`, `error`
- Atomic updates (no partial writes)

### 2. Claude Code JSON Output Format

**When using `--output-format json`, Claude returns**:
```json
{
  "type": "result",
  "output": "Text output including any questions Claude asks",
  "session_id": "abc123def",
  "is_error": false,
  "total_cost_usd": 0.003,
  "duration_ms": 1234,
  "turn_count": 5
}
```

**Bot uses**:
- `output`: Parse for question patterns
- `session_id`: Track conversation (optional, `--continue` uses most recent)
- `is_error`: Detect failures

### 3. Question Pattern Detection

**Bot must parse `output` text for patterns like**:

```
Pattern: "Ready to proceed to implementation phase? (y/n)"
→ Question type: phase_transition
→ Present reactions: ✅ Yes | ❌ No

Pattern: "Ready to create PR for issue #119. Proceed? (y/n)"
→ Question type: create_pr
→ Present reactions: ✅ Create PR | 👀 Review | ❌ Cancel

Pattern: "Ready to merge PR #123. Proceed? (y/n)"
→ Question type: merge_pr
→ Present reactions: ✅ Merge | ⏸️ Wait
```

**Implementation**:
```python
import re

QUESTION_PATTERNS = [
    (r'Ready to proceed to (\w+) phase\?.*\(y/n\)', 'phase_transition'),
    (r'Ready to create PR.*Proceed\?.*\(y/n\)', 'create_pr'),
    (r'Ready to merge PR.*Proceed\?.*\(y/n\)', 'merge_pr'),
]

def detect_question(output_text):
    for pattern, qtype in QUESTION_PATTERNS:
        match = re.search(pattern, output_text, re.IGNORECASE)
        if match:
            return {'type': qtype, 'text': match.group(0)}
    return None
```

### 4. Claude Code Command-Line Flags (Actual)

```
--print/-p             Run in headless mode, output to stdout
--output-format        json | text | stream-json
--continue/-c          Resume most recent conversation
--resume SESSION_ID    Resume specific session
--permission-mode      bypassPermissions | acceptEdits | plan
--max-turns N          Limit autonomous turns in headless mode
--allowedTools         Pre-approve specific tools
--disallowedTools      Block specific tools
```

## Implementation Plan

**Key Insight**: No Claude Code changes needed! Everything already exists.

### Phase 1: Discord Bot Core (Python + discord.py)

**Components to build**:
1. **Claude spawner** - subprocess wrapper for `claude --print`
2. **Output parser** - regex patterns for question detection
3. **Session manager** - track conversation state
4. **Reaction handler** - Discord reactions → text answers
5. **State reader** - parse session-log.xml for phase/progress

**Estimated time**: 1-2 days

### Phase 2: Permission Configuration

**Setup `settings.json` for autonomous execution**:
1. Add allow list for orchestration operations
2. Configure `bypassPermissions` or `acceptEdits` mode
3. Test with single issue end-to-end

**Estimated time**: 1-2 hours

### Phase 3: Question Pattern Library

**Build regex patterns for all approval gates**:
1. Phase transitions
2. PR creation/merge
3. Error recovery
4. Custom prompts from orchestrator

**Estimated time**: 2-3 hours

### Phase 4: Discord UX Polish

**User experience enhancements**:
1. Status embeds with phase emojis
2. Progress bars from session-log.xml
3. Error messages with context
4. Pause/resume controls

**Estimated time**: 1-2 days

### Phase 5: Testing & Deployment

**Integration testing**:
1. Test with real GitHub issues
2. Verify permission handling
3. Test error recovery
4. Load testing (multiple issues)
5. Deploy to cloud/VPS

**Estimated time**: 1-2 days

**Total estimated time**: 4-7 days for full implementation

## Acceptance Criteria

### Discord Bot Functionality
- [ ] Bot can spawn Claude with `--print --continue --output-format json`
- [ ] Bot parses JSON output and extracts text content
- [ ] Bot detects question patterns in Claude's output
- [ ] Bot presents Discord reactions based on question type
- [ ] Bot converts user reactions to text answers (y/n/etc)
- [ ] Bot resumes conversation with user's answer
- [ ] Bot handles full issue lifecycle (discussion → complete)

### State Management
- [ ] Bot reads session-log.xml for current phase
- [ ] Bot displays phase emoji in status messages (💬→⚡→✅→📦→🎉)
- [ ] Bot shows progress from session-log.xml ("3/5 tasks complete")
- [ ] State persists correctly across Claude spawns

### Permission Handling
- [ ] `settings.json` configured with allow list for orchestration
- [ ] Claude runs autonomously without blocking on permissions
- [ ] OR permission-mode configured (bypassPermissions/acceptEdits)
- [ ] Critical operations (PR merge) still require approval

### Error Handling
- [ ] Bot detects errors from Claude (returncode != 0)
- [ ] Bot presents error recovery options
- [ ] Bot can retry failed operations
- [ ] Session state preserved after errors

### User Experience
- [ ] User can start issue orchestration via Discord reaction
- [ ] User sees real-time status updates
- [ ] User can approve/deny actions via reactions
- [ ] User can pause orchestration (wait at next question)
- [ ] User can stop orchestration immediately (kill Claude process)
- [ ] User can resume stopped orchestration later (state preserved)
- [ ] Bot works from mobile (no terminal needed)
- [ ] Stop button (🛑) always visible on status message

### Documentation
- [ ] Bot setup guide (install, configure, run)
- [ ] Question pattern documentation
- [ ] Permission configuration examples
- [ ] Troubleshooting guide

## Key Design Decisions

### 1. Text Output Parsing vs Structured Prompts

**Decision**: Parse Claude's text output for questions using regex patterns
**Rationale**:
- No Claude Code changes needed - works with existing output
- issue-orchestrator already asks questions in consistent format
- Bot can evolve question handling independently of Claude
- Simpler than inventing new structured prompt system

**Trade-off**: Regex patterns need maintenance if question formats change

### 2. Session Continuity via --continue

**Decision**: Use `--continue` flag to maintain conversation state
**Rationale**:
- Claude Code already supports multi-turn conversations
- No need to track session IDs manually
- Conversation history preserved automatically
- Simpler bot implementation

**Alternative considered**: Track session IDs explicitly - rejected as unnecessary complexity

### 3. Permission Pre-Approval vs Runtime Approval

**Decision**: Pre-approve operations via `settings.json` allow list
**Rationale**:
- Faster execution - no blocking on permissions
- More reliable - no chance of permission prompt blocking headless mode
- User still approves workflow decisions (PR merge) via Discord
- Can use `bypassPermissions` mode for fully trusted environments

**Trade-off**: Permissions configured once, not per-invocation

### 4. Pause vs Stop

**Two ways to interrupt execution**:

**⏸️ Pause** (Graceful):
- Claude finishes current operation
- Waits for next user input/approval
- Process exits normally
- State saved in session-log.xml
- Resume continues conversation naturally

**Use when**: You want Claude to finish what it's doing

**🛑 Stop** (Immediate):
- Kill Claude process immediately
- Whatever Claude was doing is interrupted
- State may be mid-operation
- Resume requires `--continue` to recover
- Conversation picks up where it left off

**Use when**: You need to stop NOW (wrong approach, emergency, etc.)

**State Preservation**:
Both pause and stop preserve state in session-log.xml because:
- Hooks log all Task tool uses automatically
- Phase transitions update XML immediately
- Git commits preserve code changes
- Claude's `--continue` maintains conversation context

**Trade-off**: Stop might leave partial work (e.g., file half-edited), but issue orchestrator is resilient to this because each task is atomic.

## Implementation Trade-offs

### Chosen: Conversational Model
- Bot spawns Claude repeatedly with user answers
- Each spawn is a conversation turn
- Simple to implement
- Works with existing Claude Code

**vs Rejected: Long-Running Process**
- Keep Claude process running, pipe stdin/stdout
- More complex (handle blocking, buffering)
- Fragile (what if Claude crashes?)
- No clear benefit over conversation model

### Chosen: Regex Pattern Matching
- Bot detects questions via regex patterns
- Fast and simple
- Easy to extend with new patterns

**vs Rejected: AI-based Question Detection**
- Use another LLM to detect questions
- Expensive and slower
- Overkill for structured orchestrator output

## Open Questions

1. **Timeout behavior**: If user doesn't respond for N hours, should bot auto-pause or auto-deny?
2. **Parallel issues**: Can single bot instance orchestrate multiple issues simultaneously? (Probably yes - spawn per issue)
3. **Error recovery**: Should bot attempt automatic retry on transient errors, or always ask user?
4. **Approval audit**: Should all approvals be logged to persistent storage for compliance?
5. **Multi-user**: If two users try to control same issue, how to handle conflicts?

## Future Enhancements

- **Approval history**: Archive all approvals for audit
- **Smart auto-approval**: ML model to predict safe operations
- **Multi-platform**: Slack, Telegram, web UI support
- **Approval delegation**: Allow team members to approve
- **Detailed progress**: Stream Claude's thoughts to Discord
- **Interactive debugging**: Pause execution, inspect state, resume

## References

- Existing orchestration: `docs/architecture/issue-orchestration.md`
- Permission system: `docs/claude-code-reference/permissions-reference.md`
- Session state: `templates/session-log.xml`
- Phase agents: `agents/issue-orchestrator.md`
