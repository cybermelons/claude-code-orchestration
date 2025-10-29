# Claude Agent SDK: Todo Tracking

## Todo Lifecycle

Todos progress through four key stages:
1. **Created as "pending"** when tasks are first identified
2. **Activated to "in_progress"** when work begins
3. **Completed successfully**
4. **Removed** when all tasks in a group are finished

## When Todos Are Used

The SDK automatically creates todos for:
- **Complex multi-step tasks** requiring 3+ distinct actions
- **User-provided task lists** with multiple items
- **Non-trivial operations** benefiting from progress tracking
- **Explicit user requests** for task organization

## Key Tracking Features

- **Real-time progress monitoring**
- **Automatic status updates**
- **Granular task state management**

## Example Code Snippet (TypeScript)

```typescript
class TodoTracker {
  private todos: any[] = [];

  displayProgress() {
    const completed = this.todos.filter(t => t.status === "completed").length;
    const total = this.todos.length;

    console.log(`Progress: ${completed}/${total} completed`);
  }
}
```

The SDK enables developers to create structured, transparent task management workflows with minimal overhead.

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/todo-tracking
- Retrieved: 2025-09-30