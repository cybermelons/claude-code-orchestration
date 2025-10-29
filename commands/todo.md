# /todo - Add Task to Todo List

## Purpose
Quickly add a new task to the current todo list without interrupting the current conversation flow.

## Usage
```
/todo <task description>
```

## Examples
```
/todo Fix the header alignment issue
/todo Research authentication patterns for the API
/todo Update documentation after implementing feature
```

## Behavior
1. **Add Task**: Creates a new pending task with the provided description
2. **Auto-format**: Automatically generates appropriate activeForm based on content
3. **Continue Flow**: Returns control to current conversation without disruption
4. **Status**: All new tasks start as "pending"

## Implementation
Uses TodoWrite tool to append the new task to the existing todo list while preserving all current tasks and their statuses.