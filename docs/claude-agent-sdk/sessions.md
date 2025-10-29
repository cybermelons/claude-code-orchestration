# Claude Agent SDK: Sessions

## Session Management Overview

Sessions in the Claude Agent SDK allow developers to maintain conversation context across multiple interactions.

## Key Aspects

### 1. Session Creation
- When starting a new query, the SDK automatically creates a session
- A unique session ID is returned in the initial system message
- Developers can capture and save this ID for future use

### 2. Session Resumption
- Sessions can be resumed using the saved session ID
- The SDK automatically loads previous conversation history and context
- Resuming allows continuing exactly where the previous interaction left off

### 3. Session Forking
- Developers can create alternative conversation branches
- Two primary resumption modes:
  a) **Continue original session** (default)
  b) **Fork into a new session** with a different ID

## Example Use Cases for Forking

- **Exploring different approaches** from the same starting point
- **Creating multiple conversation branches**
- **Testing changes** without modifying original session
- **Maintaining separate conversation paths** for experiments

## Code Example (TypeScript)

```typescript
// Capture session ID
let sessionId: string | undefined

const response = query({
  prompt: "Help me build a web application",
  options: { model: "claude-sonnet-4-5" }
})

// Resume or fork session later
const resumedResponse = query({
  prompt: "Continue implementation",
  options: {
    resume: sessionId,
    forkSession: true  // Creates new session branch
  }
})
```

The SDK provides flexible session management to support complex conversational workflows.

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/sessions
- Retrieved: 2025-09-30