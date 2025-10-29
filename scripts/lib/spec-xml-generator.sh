#!/usr/bin/env bash
# Spec XML Generator - Convert markdown spec to structured XML summary
# Part of structured output implementation for token reduction (Issue #72)

set -euo pipefail

# generate_xml_summary() - Generate compact XML summary from markdown spec
#
# Usage: generate_xml_summary <spec_file>
#
# Arguments:
#   spec_file - Path to markdown spec file
#
# Returns:
#   0 on success, 1 on error
#   XML summary written to stdout (target: 20-30 lines)
#
# Example:
#   generate_xml_summary "docs/specs/issue-72.spec.md"
#
generate_xml_summary() {
    local spec_file="$1"
    
    # Validate input
    if [[ -z "${spec_file:-}" ]]; then
        echo "ERROR: spec_file argument required" >&2
        return 1
    fi
    
    if [[ ! -f "$spec_file" ]]; then
        echo "ERROR: Spec file not found: $spec_file" >&2
        return 1
    fi
    
    # Find session-log.xml to extract current phase
    local session_log=""
    local current_dir="$(dirname "$spec_file")"
    
    # Search upward for .context/session-log.xml
    while [[ "$current_dir" != "/" ]]; do
        if [[ -f "$current_dir/.context/session-log.xml" ]]; then
            session_log="$current_dir/.context/session-log.xml"
            break
        fi
        current_dir="$(dirname "$current_dir")"
    done
    
    # Generate XML using Python for reliable parsing and proper escaping
    python3 - "$spec_file" << 'PYTHON_EOF'
import sys
import re
import xml.etree.ElementTree as ET
from pathlib import Path

def extract_metadata(spec_content):
    """Extract metadata from spec markdown."""
    metadata = {}
    
    # Extract issue number
    issue_match = re.search(r'\*\*Issue\*\*:\s*#?(\d+)', spec_content)
    metadata['issue'] = issue_match.group(1) if issue_match else 'unknown'
    
    # Extract status
    status_match = re.search(r'\*\*Status\*\*:\s*(\w+)', spec_content)
    metadata['status'] = status_match.group(1).lower() if status_match else 'unknown'
    
    # Extract last sync timestamp
    sync_match = re.search(r'\*\*Last Sync\*\*:\s*([^\n]+)', spec_content)
    metadata['last_sync'] = sync_match.group(1).strip() if sync_match else ''
    
    # Extract title (first # heading)
    title_match = re.search(r'^#\s+(?:Implementation Specification:\s*)?(.+)$', spec_content, re.MULTILINE)
    metadata['title'] = title_match.group(1).strip() if title_match else 'Unknown'
    
    return metadata

def extract_debates(spec_content):
    """Extract DEBATE markers from spec."""
    debates = []
    
    # Find DEBATE MARKERS section
    debate_section = re.search(r'##\s*DEBATE\s*MARKERS\s*\n(.*?)(?:\n##\s|---|\Z)', spec_content, re.DOTALL)
    if not debate_section:
        return [], 0, 0
    
    debate_content = debate_section.group(1)
    
    # Find all debate markers (### DEBATE or ### ✅ DEBATE RESOLVED)
    debate_matches = re.finditer(r'###\s*(?:✅\s*)?DEBATE(?:\s+RESOLVED)?:\s*(.+?)$', debate_content, re.MULTILINE)
    
    total = 0
    resolved = 0
    
    for match in debate_matches:
        total += 1
        is_resolved = '✅' in match.group(0) or 'RESOLVED' in match.group(0)
        if is_resolved:
            resolved += 1
        
        debates.append({
            'id': total,
            'title': match.group(1).strip(),
            'status': 'resolved' if is_resolved else 'pending'
        })
    
    return debates, total, resolved

def extract_acceptance_criteria(spec_content):
    """Extract acceptance criteria from spec."""
    criteria = []
    
    # Find Acceptance Criteria section
    criteria_section = re.search(r'##\s*Acceptance\s*Criteria\s*\n(.*?)(?:\n##\s|\Z)', spec_content, re.DOTALL)
    if not criteria_section:
        return [], 0, 0
    
    criteria_content = criteria_section.group(1)
    
    # Find all checkbox items
    checkbox_matches = re.finditer(r'-\s*\[([ xX])\]\s*(.+?)$', criteria_content, re.MULTILINE)
    
    total = 0
    completed = 0
    
    for match in checkbox_matches:
        total += 1
        is_completed = match.group(1).lower() == 'x'
        if is_completed:
            completed += 1
        
        # Only include first 100 chars of each criterion to keep XML compact
        criterion_text = match.group(2).strip()
        if len(criterion_text) > 100:
            criterion_text = criterion_text[:97] + '...'
        
        criteria.append({
            'text': criterion_text,
            'completed': is_completed
        })
    
    return criteria, total, completed

def extract_phase(session_log_path):
    """Extract current phase from session-log.xml."""
    if not session_log_path or not Path(session_log_path).exists():
        return 'unknown'
    
    try:
        tree = ET.parse(session_log_path)
        root = tree.getroot()
        
        # Find phase with status="in_progress"
        for phase in root.findall('.//phase[@status="in_progress"]'):
            return phase.get('name', 'unknown')
        
        # If no in_progress phase, find last completed phase
        completed_phases = root.findall('.//phase[@status="completed"]')
        if completed_phases:
            return completed_phases[-1].get('name', 'unknown')
        
        return 'discussion'  # Default to discussion if nothing found
    except Exception:
        return 'unknown'

def extract_implementation_status(spec_content, session_log_path):
    """Extract implementation task status from session-log.xml."""
    if not session_log_path or not Path(session_log_path).exists():
        return 0, 0
    
    try:
        tree = ET.parse(session_log_path)
        root = tree.getroot()
        
        tasks = root.findall('.//task')
        total = len(tasks)
        completed = len([t for t in tasks if t.get('status') == 'completed'])
        
        return completed, total
    except Exception:
        return 0, 0

def generate_xml(spec_file, session_log_file):
    """Generate compact XML summary."""
    # Read spec file
    with open(spec_file, 'r') as f:
        spec_content = f.read()
    
    # Extract all data
    metadata = extract_metadata(spec_content)
    debates, debate_total, debate_resolved = extract_debates(spec_content)
    criteria, criteria_total, criteria_completed = extract_acceptance_criteria(spec_content)
    phase = extract_phase(session_log_file)
    tasks_completed, tasks_total = extract_implementation_status(spec_content, session_log_file)
    
    # Build XML
    root = ET.Element('spec')
    root.set('issue', metadata['issue'])
    root.set('status', metadata['status'])
    if metadata['last_sync']:
        root.set('last_sync', metadata['last_sync'])
    
    # Title
    title_elem = ET.SubElement(root, 'title')
    title_elem.text = metadata['title']
    
    # Phase
    phase_elem = ET.SubElement(root, 'phase')
    phase_elem.text = phase
    
    # Debates
    debates_elem = ET.SubElement(root, 'debates')
    debates_elem.set('count', str(debate_total))
    debates_elem.set('resolved', str(debate_resolved))
    for debate in debates:
        debate_elem = ET.SubElement(debates_elem, 'debate')
        debate_elem.set('id', str(debate['id']))
        debate_elem.set('status', debate['status'])
        debate_elem.text = debate['title']
    
    # Acceptance criteria
    criteria_elem = ET.SubElement(root, 'acceptance_criteria')
    criteria_elem.set('total', str(criteria_total))
    criteria_elem.set('completed', str(criteria_completed))
    for criterion in criteria:
        crit_elem = ET.SubElement(criteria_elem, 'criterion')
        if criterion['completed']:
            crit_elem.set('status', 'completed')
        crit_elem.text = criterion['text']
    
    # Implementation status
    impl_elem = ET.SubElement(root, 'implementation_status')
    tasks_completed_elem = ET.SubElement(impl_elem, 'tasks_completed')
    tasks_completed_elem.text = str(tasks_completed)
    tasks_total_elem = ET.SubElement(impl_elem, 'tasks_total')
    tasks_total_elem.text = str(tasks_total)
    
    # Generate pretty XML
    ET.indent(root, space='  ')
    tree = ET.ElementTree(root)
    
    # Write to stdout with XML declaration
    import io
    output = io.BytesIO()
    tree.write(output, encoding='UTF-8', xml_declaration=True)
    print(output.getvalue().decode('UTF-8'))

# Main execution
if __name__ == '__main__':
    import os
    
    spec_file = sys.argv[1] if len(sys.argv) > 1 else None
    session_log = os.environ.get('SESSION_LOG', '')
    
    if not spec_file:
        print("ERROR: spec_file argument required", file=sys.stderr)
        sys.exit(1)
    
    if not Path(spec_file).exists():
        print(f"ERROR: Spec file not found: {spec_file}", file=sys.stderr)
        sys.exit(1)
    
    generate_xml(spec_file, session_log if session_log else None)
PYTHON_EOF
}

# If script is executed directly (not sourced), run generate_xml_summary with arguments
if [[ "${BASH_SOURCE[0]:-}" == "${0:-}" ]]; then
    if [[ $# -lt 1 ]]; then
        echo "Usage: $0 <spec_file>" >&2
        exit 1
    fi

    # Find session-log.xml to pass to Python
    _session_log=""
    _current_dir="$(dirname "$1")"

    # Search upward for .context/session-log.xml
    while [[ "$_current_dir" != "/" ]]; do
        if [[ -f "$_current_dir/.context/session-log.xml" ]]; then
            _session_log="$_current_dir/.context/session-log.xml"
            break
        fi
        _current_dir="$(dirname "$_current_dir")"
    done

    # Pass session log path via environment variable
    export SESSION_LOG="$_session_log"
    generate_xml_summary "$1"
fi
