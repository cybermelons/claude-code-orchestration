#!/bin/bash
# Worktree safety utilities
# Ensures git worktree operations are executed from safe locations

# Check if current directory is inside a worktree
# Returns: 0 (true) if in worktree, 1 (false) if in main repo
is_inside_worktree() {
    # Worktrees have .git as a FILE, main repo has .git as a DIRECTORY
    if [ -f .git ]; then
        return 0  # True, we're in a worktree
    else
        return 1  # False, not in a worktree
    fi
}

# Get the main repository directory
# Prints: Absolute path to main repository
get_main_repo() {
    local main_repo_git main_repo

    # Get git common directory (main .git location)
    main_repo_git=$(git rev-parse --git-common-dir 2>/dev/null)

    if [ -z "$main_repo_git" ]; then
        echo "ERROR: Not in a git repository" >&2
        return 1
    fi

    # Navigate to directory containing main .git
    main_repo=$(cd "$(dirname "$main_repo_git")" && pwd)

    echo "$main_repo"
}

# Ensure we're in main repository, cd if necessary
# Returns: 0 on success, 1 on failure
ensure_in_main_repo() {
    local main_repo

    # If already in main repo, nothing to do
    if [ -d .git ] && [ ! -f .git ]; then
        return 0
    fi

    # Get main repo path
    main_repo=$(get_main_repo)

    if [ -z "$main_repo" ]; then
        echo "❌ ERROR: Could not determine main repository location" >&2
        return 1
    fi

    # Navigate to main repo
    cd "$main_repo" || {
        echo "❌ ERROR: Failed to navigate to main repo at $main_repo" >&2
        return 1
    }

    # Verify we're now in main repo
    if [ ! -d .git ]; then
        echo "❌ ERROR: Not in main repository after cd (no .git directory found)" >&2
        echo "Current location: $(pwd)" >&2
        return 1
    fi

    echo "✅ Navigated to main repository: $(pwd)" >&2
    return 0
}

# Block worktree removal if in unsafe location
# Returns: 0 if safe, 1 if unsafe
block_unsafe_worktree_removal() {
    if is_inside_worktree; then
        cat >&2 <<EOF
❌ BLOCKED: Attempting to remove worktree from within a worktree

Current directory: $(pwd)
This would cause bash session failure and "No such file or directory" errors.

Solution: cd to main repository first, or use cleanup-agent which handles this automatically.

EOF
        return 1
    fi

    return 0
}
