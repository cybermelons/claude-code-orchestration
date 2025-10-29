#!/usr/bin/env python3

"""
computeOrchestratorState() - Parse session-log.xml to rebuild orchestrator state
compute_project_state() - Parse active-orchestrations.xml for project-level view

Usage:
  python3 compute-state.py [session-log.xml path]         # Issue-level (default)
  python3 compute-state.py --level=project                # Project-level
  python3 compute-state.py --level=issue [session-log]    # Issue-level (explicit)

12-Factor Compliance:
  - Factor 5: Unify State - Computes state from XML (never improvised)
  - Factor 11: Results Focus - Returns structured state for decision-making
"""

import xml.etree.ElementTree as ET
import sys
import json
import os
import argparse
from datetime import datetime, timezone

def validate_working_directory():
    """Validate that we're in a worktree directory."""
    cwd = os.getcwd()
    if 'worktrees/issue-' not in cwd:
        return {
            'valid': False,
            'current_directory': cwd,
            'expected_pattern': '*/worktrees/issue-*',
            'warning': '⚠️  Not in worktree directory! All orchestration work must happen in worktrees.'
        }
    return {
        'valid': True,
        'current_directory': cwd,
        'worktree_path': extract_worktree_path(cwd)
    }

def extract_worktree_path(cwd):
    """Extract worktree path from current working directory."""
    if 'worktrees/issue-' in cwd:
        # Extract from first occurrence of 'worktrees/' onwards
        idx = cwd.find('worktrees/')
        if idx != -1:
            # Get everything from 'worktrees/' to end or next component
            return cwd[idx:]
    return None

def parse_orchestrator_actions(action_log_path):
    """Parse .context/orchestrator-actions.xml and compute action metrics."""
    if not os.path.exists(action_log_path):
        return {
            'total_actions': 0,
            'unauthorized_actions': 0,
            'actions_by_phase': {},
            'actions_by_tool': {},
            'recent_violations': []
        }

    try:
        tree = ET.parse(action_log_path)
        root = tree.getroot()

        actions = root.findall('action')
        total_actions = len(actions)
        unauthorized_actions = 0
        actions_by_phase = {}
        actions_by_tool = {}
        recent_violations = []

        for action in actions:
            # Count unauthorized actions
            authorized = action.find('authorized')
            if authorized is not None and authorized.text == 'false':
                unauthorized_actions += 1
                # Collect recent violations (last 5)
                if len(recent_violations) < 5:
                    tool_elem = action.find('tool')
                    desc_elem = action.find('description')
                    agent_elem = action.find('agent')
                    recent_violations.append({
                        'timestamp': action.get('ts', ''),
                        'phase': action.get('phase', 'unknown'),
                        'tool': tool_elem.text if tool_elem is not None else 'unknown',
                        'description': desc_elem.text if desc_elem is not None else '',
                        'agent': agent_elem.text if agent_elem is not None else ''
                    })

            # Group by phase
            phase = action.get('phase', 'unknown')
            actions_by_phase[phase] = actions_by_phase.get(phase, 0) + 1

            # Group by tool
            tool_elem = action.find('tool')
            if tool_elem is not None:
                tool = tool_elem.text
                actions_by_tool[tool] = actions_by_tool.get(tool, 0) + 1

        return {
            'total_actions': total_actions,
            'unauthorized_actions': unauthorized_actions,
            'actions_by_phase': actions_by_phase,
            'actions_by_tool': actions_by_tool,
            'recent_violations': recent_violations
        }

    except ET.ParseError:
        return {
            'total_actions': 0,
            'unauthorized_actions': 0,
            'actions_by_phase': {},
            'actions_by_tool': {},
            'recent_violations': [],
            'error': 'Failed to parse orchestrator-actions.xml'
        }

def load_phase_compliance(current_phase):
    """Load phase-agents.json configuration and compute compliance status."""
    config_path = os.path.expanduser('~/.claude/config/phase-agents.json')

    if not os.path.exists(config_path):
        return {
            'current_phase': current_phase,
            'allowed_agents': [],
            'strict_mode': False,
            'violations': [],
            'config_missing': True
        }

    try:
        with open(config_path, 'r') as f:
            config = json.load(f)

        # Get validation settings
        validation = config.get('validation', {})
        strict_mode = validation.get('strict_mode', True)

        # Get allowed agents for current phase
        phases = config.get('phases', {})
        phase_config = phases.get(current_phase, {})
        allowed_agents = phase_config.get('allowed_agents', [])
        phase_description = phase_config.get('description', '')

        return {
            'current_phase': current_phase,
            'allowed_agents': allowed_agents,
            'phase_description': phase_description,
            'strict_mode': strict_mode,
            'violations': []  # Violations come from orchestrator_actions recent_violations
        }

    except (json.JSONDecodeError, IOError):
        return {
            'current_phase': current_phase,
            'allowed_agents': [],
            'strict_mode': False,
            'violations': [],
            'error': 'Failed to load phase-agents.json'
        }

def compute_orchestrator_state(session_log_path='.context/session-log.xml'):
    """
    Stateless reducer: state = f(session-log.xml)
    Returns orchestrator state as JSON
    """
    # Validate working directory first
    working_dir_validation = validate_working_directory()

    try:
        tree = ET.parse(session_log_path)
        root = tree.getroot()

        # Extract basic session info
        issue_number = int(root.get('issue', '0'))
        worktree_path = root.get('worktree', '')
        session_start = root.get('start', '')

        # Find current phase
        current_phase = 'discussion'  # default
        phases = root.find('phases')
        if phases is not None:
            for phase in phases.findall('phase'):
                if phase.get('status') == 'in_progress':
                    current_phase = phase.get('name', 'discussion')
                    break

        # Extract spec status
        spec_status = 'none'
        # Default to docs/specs pattern instead of .context/spec.md
        spec_path = f'docs/specs/issue-{issue_number}-{worktree_path.split("-", 2)[-1] if worktree_path else "unknown"}.spec.md'
        spec_elem = root.find('spec')
        if spec_elem is not None:
            spec_status = spec_elem.get('status', 'none')
            # Use path from session-log if available, otherwise use computed default
            spec_path = spec_elem.get('path', spec_path)

        # Parse task queue
        task_queue = []
        tasks = root.find('tasks')
        if tasks is not None:
            for task in tasks.findall('task'):
                task_data = {
                    'id': task.get('id', ''),
                    'status': task.get('status', 'pending'),
                    'agent': task.get('agent', ''),
                    'files': task.get('files', '').split(',') if task.get('files') else [],
                    'commit': task.get('commit', None),
                    'description': '',
                    'assigned_at': None,
                    'completed_at': None
                }

                # Extract assignment description and timestamp
                assign_elem = task.find('assign')
                if assign_elem is not None:
                    task_data['description'] = assign_elem.text or ''
                    task_data['assigned_at'] = assign_elem.get('ts', '')

                # Extract completion timestamp
                complete_elem = task.find('complete')
                if complete_elem is not None:
                    task_data['completed_at'] = complete_elem.get('ts', '')

                task_queue.append(task_data)

        # Parse file locks
        file_locks = {}
        locks = root.find('locks')
        if locks is not None:
            for file_elem in locks.findall('file'):
                path = file_elem.get('path', '')
                if path:
                    file_locks[path] = {
                        'agent': file_elem.get('agent', ''),
                        'since': file_elem.get('since', ''),
                        'task_id': file_elem.get('task_id', '')
                    }

        # Calculate completion metrics
        completed_tasks = [t for t in task_queue if t['status'] == 'completed']
        pending_tasks = [t for t in task_queue if t['status'] != 'completed']

        last_activity = None
        if task_queue:
            # Find most recent activity timestamp
            all_timestamps = []
            for task in task_queue:
                if task['assigned_at']:
                    all_timestamps.append(task['assigned_at'])
                if task['completed_at']:
                    all_timestamps.append(task['completed_at'])
            if all_timestamps:
                last_activity = max(all_timestamps)

        # Parse orchestrator actions and phase compliance
        action_log_path = os.path.join(os.path.dirname(session_log_path), 'orchestrator-actions.xml')
        orchestrator_actions = parse_orchestrator_actions(action_log_path)
        phase_compliance = load_phase_compliance(current_phase)

        # Add violations from orchestrator actions to phase compliance
        phase_compliance['violations'] = orchestrator_actions.get('recent_violations', [])

        # Build final state object
        state = {
            'issue_number': issue_number,
            'worktree_path': worktree_path,
            'session_start': session_start,
            'working_directory': working_dir_validation,
            'current_phase': current_phase,
            'spec_status': spec_status,
            'spec_path': spec_path,
            'task_queue': task_queue,
            'file_locks': file_locks,
            'completion_metrics': {
                'tasks_completed': len(completed_tasks),
                'tasks_pending': len(pending_tasks),
                'total_tasks': len(task_queue),
                'last_activity': last_activity
            },
            'orchestrator_actions': orchestrator_actions,
            'phase_compliance': phase_compliance,
            'computed_at': datetime.now(timezone.utc).isoformat().replace('+00:00', 'Z')
        }

        return state

    except ET.ParseError as e:
        return {
            'error': f'XML parse error: {e}',
            'working_directory': working_dir_validation
        }
    except FileNotFoundError:
        return {
            'error': f'Session log not found: {session_log_path}',
            'working_directory': working_dir_validation
        }
    except Exception as e:
        return {
            'error': f'Unexpected error: {e}',
            'working_directory': working_dir_validation
        }

def compute_project_state(state_file_path='.orchestration/active-orchestrations.xml'):
    """
    Compute project-level orchestration state from active-orchestrations.xml

    12-Factor Compliance:
      - Factor 5: Unify State - Single source of truth (active-orchestrations.xml)
      - Factor 11: Results Focus - Structured state for strategic decisions

    Returns dict with:
      - level: "project"
      - active_orchestrations: List of active issue-orchestrators
      - queued_issues: List of issues waiting for capacity
      - completed_recent: Recent completions from history
      - capacity: Current/max concurrent orchestrations
      - metrics: Performance metrics
      - errors: Recent error patterns
    """
    try:
        if not os.path.exists(state_file_path):
            return {
                'error': f'State file not found: {state_file_path}',
                'level': 'project',
                'suggestion': 'Initialize hierarchical orchestration first'
            }

        tree = ET.parse(state_file_path)
        root = tree.getroot()

        # Extract metadata
        metadata = root.find('metadata')
        limits = {}
        metrics_data = {}

        if metadata is not None:
            limits_elem = metadata.find('limits')
            if limits_elem is not None:
                limits = {
                    'max_concurrent': int(limits_elem.find('max_concurrent').text or 3),
                    'max_memory_mb': int(limits_elem.find('max_memory_mb').text or 2048),
                    'max_disk_gb': int(limits_elem.find('max_disk_gb').text or 10),
                    'max_cpu_percent': int(limits_elem.find('max_cpu_percent').text or 80)
                }

            metrics_elem = metadata.find('metrics')
            if metrics_elem is not None:
                metrics_data = {
                    'total_spawned': int(metrics_elem.find('total_spawned').text or 0),
                    'total_completed': int(metrics_elem.find('total_completed').text or 0),
                    'total_failed': int(metrics_elem.find('total_failed').text or 0),
                    'average_cycle_time_minutes': int(metrics_elem.find('average_cycle_time_minutes').text or 0)
                }

        # Extract active orchestrations
        active_orchestrations = []
        orchestrations_elem = root.find('orchestrations')
        if orchestrations_elem is not None:
            for orch in orchestrations_elem.findall('orchestration'):
                metadata_elem = orch.find('metadata')
                progress_elem = orch.find('progress')
                resources_elem = orch.find('resources')

                orch_data = {
                    'issue': int(orch.get('issue')),
                    'status': orch.get('status'),
                    'phase': orch.get('phase'),
                    'priority': orch.get('priority'),
                    'started': orch.get('started'),
                    'last_activity': orch.get('last_activity'),
                    'worktree': orch.get('worktree')
                }

                if metadata_elem is not None:
                    title_elem = metadata_elem.find('title')
                    orch_data['title'] = title_elem.text if title_elem is not None else 'Unknown'

                if progress_elem is not None:
                    orch_data['progress'] = {
                        'tasks_total': int(progress_elem.find('tasks_total').text or 0),
                        'tasks_completed': int(progress_elem.find('tasks_completed').text or 0),
                        'percent_complete': int(progress_elem.find('percent_complete').text or 0),
                        'current_task': progress_elem.find('current_task').text or 'Unknown'
                    }

                if resources_elem is not None:
                    orch_data['resources'] = {
                        'memory_mb': int(resources_elem.find('memory_mb').text or 0),
                        'disk_gb': int(resources_elem.find('disk_gb').text or 0),
                        'cpu_percent': int(resources_elem.find('cpu_percent').text or 0)
                    }

                active_orchestrations.append(orch_data)

        # Extract queued issues
        queued_issues = []
        queue_elem = root.find('queue')
        if queue_elem is not None:
            for issue in queue_elem.findall('issue'):
                title_elem = issue.find('title')
                queued_issues.append({
                    'number': int(issue.get('number')),
                    'priority': issue.get('priority'),
                    'title': title_elem.text if title_elem is not None else 'Unknown',
                    'queued_at': issue.get('queued_at'),
                    'estimated_effort_hours': int(issue.get('estimated_effort_hours', 0))
                })

        # Extract recent completions
        completed_recent = []
        history_elem = root.find('history')
        if history_elem is not None:
            for orch in history_elem.findall('orchestration')[:5]:  # Last 5
                title_elem = orch.find('title')
                completed_recent.append({
                    'issue': int(orch.get('issue')),
                    'title': title_elem.text if title_elem is not None else 'Unknown',
                    'started': orch.get('started'),
                    'completed': orch.get('completed'),
                    'cycle_time_minutes': int(orch.get('cycle_time_minutes', 0)),
                    'outcome': orch.find('outcome').text if orch.find('outcome') is not None else 'unknown'
                })

        # Extract recent errors
        recent_errors = []
        errors_elem = root.find('errors')
        if errors_elem is not None:
            for error in list(errors_elem.findall('error'))[-5:]:  # Last 5
                type_elem = error.find('type')
                message_elem = error.find('message')
                pattern_elem = error.find('pattern')
                recent_errors.append({
                    'timestamp': error.get('timestamp'),
                    'issue': int(error.get('issue')),
                    'phase': error.get('phase'),
                    'severity': error.get('severity'),
                    'type': type_elem.text if type_elem is not None else 'unknown',
                    'message': message_elem.text if message_elem is not None else '',
                    'pattern': pattern_elem.text if pattern_elem is not None else ''
                })

        # Compute capacity
        capacity = {
            'current': len(active_orchestrations),
            'max': limits.get('max_concurrent', 3),
            'available': limits.get('max_concurrent', 3) - len(active_orchestrations),
            'queued': len(queued_issues)
        }

        return {
            'level': 'project',
            'active_orchestrations': active_orchestrations,
            'queued_issues': queued_issues,
            'completed_recent': completed_recent,
            'capacity': capacity,
            'limits': limits,
            'metrics': metrics_data,
            'recent_errors': recent_errors,
            'computed_at': datetime.now(timezone.utc).isoformat().replace('+00:00', 'Z')
        }

    except ET.ParseError as e:
        return {
            'error': f'XML parse error: {e}',
            'level': 'project'
        }
    except Exception as e:
        return {
            'error': f'Unexpected error: {e}',
            'level': 'project'
        }

def main():
    # Parse arguments
    parser = argparse.ArgumentParser(
        description='Compute orchestration state from XML files',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  # Issue-level state (default)
  %(prog)s
  %(prog)s .context/session-log.xml

  # Project-level state
  %(prog)s --level=project
  %(prog)s --level=project .orchestration/active-orchestrations.xml

  # Explicit level specification
  %(prog)s --level=issue .context/session-log.xml
        """
    )

    parser.add_argument(
        '--level',
        choices=['issue', 'project'],
        default='issue',
        help='State level to compute (default: issue)'
    )

    parser.add_argument(
        'file',
        nargs='?',
        help='XML file path (default depends on level)'
    )

    args = parser.parse_args()

    # Determine file path based on level
    if args.level == 'project':
        file_path = args.file or '.orchestration/active-orchestrations.xml'
        state = compute_project_state(file_path)
    else:  # issue level
        file_path = args.file or '.context/session-log.xml'
        state = compute_orchestrator_state(file_path)

    # Output JSON
    print(json.dumps(state, indent=2))

    # Return appropriate exit code
    if 'error' in state:
        sys.exit(1)
    else:
        sys.exit(0)

if __name__ == '__main__':
    main()