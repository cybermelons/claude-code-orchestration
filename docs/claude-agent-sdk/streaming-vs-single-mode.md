# Claude Agent SDK: Streaming vs Single Mode

## Streaming Input Mode (Recommended)

A persistent, interactive session with full agent capabilities that enables rich, interactive experiences.

### Key Benefits
1. **Image uploads**
2. **Queued messages**
3. **Tool integration**
4. **Lifecycle hooks**
5. **Real-time feedback**
6. **Persistent conversation context**

### Implementation Example (TypeScript)
```typescript
async function* generateMessages() {
  yield {
    type: "user" as const,
    message: {
      role: "user" as const,
      content: "Analyze this codebase for security issues"
    }
  };
}

for await (const message of query({
  prompt: generateMessages(),
  options: {
    maxTurns: 10,
    allowedTools: ["Read", "Grep"]
  }
})) {
  // Process streaming responses
}
```

## Single Message Input

Simpler, more limited mode best for:
- **One-shot responses**
- **Stateless environments** (e.g., lambda functions)

### Limitations of Single Message Input
- No image attachments
- No dynamic message queueing
- No real-time interruption
- No hook integration
- Limited multi-turn conversations

### Implementation Example (TypeScript)
```typescript
for await (const message of query({
  prompt: "Explain the authentication flow",
  options: {
    maxTurns: 1,
    allowedTools: ["Read", "Grep"]
  }
})) {
  // Simple one-shot query
}
```

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/streaming-vs-single-mode
- Retrieved: 2025-09-30