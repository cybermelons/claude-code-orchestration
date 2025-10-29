#!/usr/bin/env python3
"""
Orchestrator Library - Pure Functions for State Management

Provides stateless reducers for XML state transitions in hierarchical orchestration.
Used by orchestrator-manager.sh to perform state mutations.
"""

import sys
import xml.etree.ElementTree as ET
from datetime import datetime


def spawn_orchestration(state_file, issue, priority, title, worktree, timestamp):
    """Add new orchestration to active-orchestrations.xml"""
    try:
        tree = ET.parse(state_file)
        root = tree.getroot()
    except ET.ParseError as e:
        print(f"❌ Error parsing state file: {e}", file=sys.stderr)
        sys.exit(1)
    except FileNotFoundError:
        print(f"❌ State file not found: {state_file}", file=sys.stderr)
        sys.exit(1)

    # Add new orchestration
    orchestrations = root.find('orchestrations')
    if orchestrations is None:
        orchestrations = ET.SubElement(root, 'orchestrations')

    orch = ET.SubElement(orchestrations, 'orchestration')
    orch.set('issue', str(issue))
    orch.set('status', 'active')
    orch.set('phase', 'discussion')
    orch.set('started', timestamp)
    orch.set('last_activity', timestamp)
    orch.set('worktree', worktree)
    orch.set('priority', priority)

    # Add metadata
    metadata = ET.SubElement(orch, 'metadata')
    ET.SubElement(metadata, 'title').text = title
    ET.SubElement(metadata, 'labels').text = ''
    ET.SubElement(metadata, 'assigned_at').text = timestamp

    # Add initial progress
    progress = ET.SubElement(orch, 'progress')
    ET.SubElement(progress, 'tasks_total').text = '0'
    ET.SubElement(progress, 'tasks_completed').text = '0'
    ET.SubElement(progress, 'tasks_pending').text = '0'
    ET.SubElement(progress, 'current_task').text = 'Initializing'
    ET.SubElement(progress, 'percent_complete').text = '0'

    # Add resource tracking
    resources = ET.SubElement(orch, 'resources')
    ET.SubElement(resources, 'memory_mb').text = '0'
    ET.SubElement(resources, 'disk_gb').text = '0'
    ET.SubElement(resources, 'cpu_percent').text = '0'

    # Update metadata
    metadata_root = root.find('metadata')
    if metadata_root is not None:
        last_updated = metadata_root.find('last_updated')
        if last_updated is not None:
            last_updated.text = timestamp

        # Increment total_spawned counter
        metrics = metadata_root.find('metrics')
        if metrics is not None:
            total_spawned = metrics.find('total_spawned')
            if total_spawned is not None:
                count = int(total_spawned.text or 0)
                total_spawned.text = str(count + 1)

    tree.write(state_file, xml_declaration=True, encoding='UTF-8')
    print(f"✅ Spawned orchestration for issue #{issue}")


def update_progress(state_file, issue, phase, tasks_completed, tasks_total, current_task, timestamp):
    """Update orchestration progress"""
    try:
        tree = ET.parse(state_file)
        root = tree.getroot()
    except ET.ParseError as e:
        print(f"❌ Error parsing state file: {e}", file=sys.stderr)
        sys.exit(1)
    except FileNotFoundError:
        print(f"❌ State file not found: {state_file}", file=sys.stderr)
        sys.exit(1)

    orchestrations = root.find('orchestrations')
    if orchestrations is None:
        print(f"❌ No orchestrations found in state file", file=sys.stderr)
        sys.exit(1)

    # Find orchestration
    orch = None
    for o in orchestrations.findall('orchestration'):
        if o.get('issue') == str(issue):
            orch = o
            break

    if orch is None:
        print(f"❌ No orchestration found for issue #{issue}", file=sys.stderr)
        sys.exit(1)

    # Update phase
    orch.set('phase', phase)
    orch.set('last_activity', timestamp)

    # Update progress
    progress = orch.find('progress')
    if progress is not None:
        # Update or create tasks_completed
        tc = progress.find('tasks_completed')
        if tc is None:
            tc = ET.SubElement(progress, 'tasks_completed')
        tc.text = str(tasks_completed)

        # Update or create tasks_total
        tt = progress.find('tasks_total')
        if tt is None:
            tt = ET.SubElement(progress, 'tasks_total')
        tt.text = str(tasks_total)

        # Update or create current_task
        ct = progress.find('current_task')
        if ct is None:
            ct = ET.SubElement(progress, 'current_task')
        ct.text = current_task

        # Calculate and update percent complete
        if tasks_total > 0:
            percent = int((tasks_completed / tasks_total) * 100)
            pc = progress.find('percent_complete')
            if pc is None:
                pc = ET.SubElement(progress, 'percent_complete')
            pc.text = str(percent)

    # Update metadata timestamp
    metadata_root = root.find('metadata')
    if metadata_root is not None:
        last_updated = metadata_root.find('last_updated')
        if last_updated is not None:
            last_updated.text = timestamp

    tree.write(state_file, xml_declaration=True, encoding='UTF-8')
    print(f"✅ Updated progress for issue #{issue}")


def complete_orchestration(state_file, issue, pr_number, cycle_time_minutes, outcome, timestamp):
    """Move orchestration from active to history"""
    try:
        tree = ET.parse(state_file)
        root = tree.getroot()
    except ET.ParseError as e:
        print(f"❌ Error parsing state file: {e}", file=sys.stderr)
        sys.exit(1)
    except FileNotFoundError:
        print(f"❌ State file not found: {state_file}", file=sys.stderr)
        sys.exit(1)

    orchestrations = root.find('orchestrations')
    if orchestrations is None:
        print(f"❌ No orchestrations found", file=sys.stderr)
        sys.exit(1)

    # Find and remove from active
    orch = None
    for o in orchestrations.findall('orchestration'):
        if o.get('issue') == str(issue):
            orch = o
            orchestrations.remove(o)
            break

    if orch is None:
        print(f"❌ No active orchestration for issue #{issue}", file=sys.stderr)
        sys.exit(1)

    # Get title from metadata
    title_elem = orch.find('.//title')
    title = title_elem.text if title_elem is not None else "Unknown issue"

    # Add to history
    history = root.find('history')
    if history is None:
        history = ET.SubElement(root, 'history')

    history_orch = ET.SubElement(history, 'orchestration')
    history_orch.set('issue', str(issue))
    history_orch.set('status', 'completed')
    history_orch.set('started', orch.get('started'))
    history_orch.set('completed', timestamp)
    history_orch.set('cycle_time_minutes', str(cycle_time_minutes))
    if pr_number:
        history_orch.set('pr_number', str(pr_number))

    ET.SubElement(history_orch, 'title').text = title
    ET.SubElement(history_orch, 'outcome').text = outcome

    # Update metrics
    metadata_root = root.find('metadata')
    if metadata_root is not None:
        last_updated = metadata_root.find('last_updated')
        if last_updated is not None:
            last_updated.text = timestamp

        metrics = metadata_root.find('metrics')
        if metrics is not None:
            total_completed = metrics.find('total_completed')
            if total_completed is not None:
                count = int(total_completed.text or 0)
                total_completed.text = str(count + 1)

    tree.write(state_file, xml_declaration=True, encoding='UTF-8')
    print(f"✅ Moved issue #{issue} to history (cycle time: {cycle_time_minutes} min)")


def get_active_count(state_file):
    """Get number of active orchestrations"""
    tree = ET.parse(state_file)
    root = tree.getroot()
    orchestrations = root.find('orchestrations')
    if orchestrations is not None:
        print(len(orchestrations.findall('orchestration')))
    else:
        print(0)


def get_max_concurrent(state_file):
    """Get max_concurrent limit"""
    tree = ET.parse(state_file)
    root = tree.getroot()
    metadata = root.find('metadata')
    if metadata is not None:
        limits = metadata.find('limits')
        if limits is not None:
            max_concurrent = limits.find('max_concurrent')
            if max_concurrent is not None:
                print(max_concurrent.text)
                return
    print(3)  # Default


def get_active_issues_list(state_file):
    """Get list of active issue numbers"""
    tree = ET.parse(state_file)
    root = tree.getroot()
    orchestrations = root.find('orchestrations')
    if orchestrations is not None:
        issues = [o.get('issue') for o in orchestrations.findall('orchestration')]
        print(' '.join(issues))
    else:
        print('')


def print_status_report(state_file):
    """Print human-readable status report"""
    tree = ET.parse(state_file)
    root = tree.getroot()

    # Get metadata
    metadata = root.find('metadata')
    max_concurrent = 3
    total_spawned = 0
    total_completed = 0
    total_failed = 0
    avg_cycle_time = 0

    if metadata is not None:
        limits = metadata.find('limits')
        if limits is not None:
            mc = limits.find('max_concurrent')
            if mc is not None:
                max_concurrent = int(mc.text)

        metrics = metadata.find('metrics')
        if metrics is not None:
            ts = metrics.find('total_spawned')
            if ts is not None:
                total_spawned = int(ts.text or 0)
            tc = metrics.find('total_completed')
            if tc is not None:
                total_completed = int(tc.text or 0)
            tf = metrics.find('total_failed')
            if tf is not None:
                total_failed = int(tf.text or 0)
            act = metrics.find('average_cycle_time_minutes')
            if act is not None:
                avg_cycle_time = int(act.text or 0)

    # Get active orchestrations
    orchestrations = root.find('orchestrations')
    active_list = []
    if orchestrations is not None:
        for orch in orchestrations.findall('orchestration'):
            issue = orch.get('issue')
            title_elem = orch.find('.//title')
            title = title_elem.text if title_elem is not None else "Unknown"
            priority = orch.get('priority', 'medium')
            phase = orch.get('phase', 'unknown')

            progress = orch.find('progress')
            percent = 0
            if progress is not None:
                pc = progress.find('percent_complete')
                if pc is not None:
                    percent = int(pc.text or 0)

            active_list.append({
                'issue': issue,
                'title': title,
                'priority': priority,
                'phase': phase,
                'percent': percent
            })

    active_count = len(active_list)

    # Print report
    print("📊 Orchestration Status")
    print()
    print(f"Capacity: {max_concurrent} concurrent orchestrations")
    print(f"Lifetime: {total_spawned} spawned, {total_completed} completed, {total_failed} failed")
    print(f"Average cycle time: {avg_cycle_time} minutes")
    print()
    print(f"Currently active: {active_count}")
    print()

    if active_list:
        print("Active Orchestrations:")
        for orch in active_list:
            print(f"  #{orch['issue']} [{orch['priority']}] {orch['title']}")
            print(f"      Phase: {orch['phase']} ({orch['percent']}% complete)")


def get_roadmap_status(state_file):
    """Get roadmap status for display"""
    tree = ET.parse(state_file)
    root = tree.getroot()

    # Get active issues
    orchestrations = root.find('orchestrations')
    active_issues = []
    if orchestrations is not None:
        for orch in orchestrations.findall('orchestration'):
            metadata = orch.find('metadata')
            title_elem = metadata.find('title') if metadata is not None else None
            active_issues.append({
                'number': orch.get('issue'),
                'title': title_elem.text if title_elem is not None else 'Unknown',
                'phase': orch.get('phase')
            })

    # Get completed issues
    history = root.find('history')
    completed_issues = []
    if history is not None:
        for orch in history.findall('orchestration')[:5]:  # Last 5
            title_elem = orch.find('title')
            completed_issues.append({
                'number': orch.get('issue'),
                'title': title_elem.text if title_elem is not None else 'Unknown',
                'completed': orch.get('completed')
            })

    print("Active Work:")
    for issue in active_issues:
        print(f"  - Issue #{issue['number']}: {issue['title']} [{issue['phase']}]")

    print("\nRecently Completed:")
    for issue in completed_issues:
        print(f"  - Issue #{issue['number']}: {issue['title']} (Completed {issue['completed']})")


def main():
    """CLI interface for orchestrator library"""
    if len(sys.argv) < 2:
        print("Usage: orchestrator_lib.py <command> [args...]", file=sys.stderr)
        sys.exit(1)

    command = sys.argv[1]

    if command == 'spawn':
        spawn_orchestration(sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5], sys.argv[6], sys.argv[7])
    elif command == 'update':
        update_progress(sys.argv[2], sys.argv[3], sys.argv[4], int(sys.argv[5]), int(sys.argv[6]), sys.argv[7], sys.argv[8])
    elif command == 'complete':
        complete_orchestration(sys.argv[2], sys.argv[3], sys.argv[4] if sys.argv[4] != '' else None, int(sys.argv[5]), sys.argv[6], sys.argv[7])
    elif command == 'active_count':
        get_active_count(sys.argv[2])
    elif command == 'max_concurrent':
        get_max_concurrent(sys.argv[2])
    elif command == 'active_issues':
        get_active_issues_list(sys.argv[2])
    elif command == 'status':
        print_status_report(sys.argv[2])
    elif command == 'roadmap_status':
        get_roadmap_status(sys.argv[2])
    else:
        print(f"Unknown command: {command}", file=sys.stderr)
        sys.exit(1)


if __name__ == '__main__':
    main()
