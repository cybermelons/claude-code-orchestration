#!/bin/bash
# Spec State Synchronization Library
# Utilities for managing spec metadata in session-log.xml

# Get current spec status from session-log.xml
get_spec_status() {
    python3 -c "
import xml.etree.ElementTree as ET
try:
    tree = ET.parse('.context/session-log.xml')
    root = tree.getroot()
    spec = root.find('spec')
    if spec is not None:
        print(spec.get('status', 'unknown'))
    else:
        print('not-tracked')
except:
    print('unknown')
"
}

# Get last sync timestamp from session-log.xml
get_last_sync() {
    python3 -c "
import xml.etree.ElementTree as ET
try:
    tree = ET.parse('.context/session-log.xml')
    root = tree.getroot()
    spec = root.find('spec')
    if spec is not None:
        print(spec.get('last_sync', 'never'))
    else:
        print('never')
except:
    print('never')
"
}

# Update spec metadata in session-log.xml
# Usage: sync_spec_status <spec_path> <status>
sync_spec_status() {
    local spec_path="$1"
    local status="$2"

    python3 -c "
import xml.etree.ElementTree as ET
from datetime import datetime

tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

# Update spec element
spec_elem = root.find('spec')
if spec_elem is not None:
    spec_elem.set('status', '$status')
    spec_elem.set('path', '$spec_path')
    spec_elem.set('last_sync', datetime.utcnow().isoformat() + 'Z')

# Update discussion phase
phases = root.find('phases')
if phases is not None:
    discussion_phase = phases.find('phase[@name=\"discussion\"]')
    if discussion_phase is not None:
        discussion_phase.set('status', 'in_progress')
        if not discussion_phase.get('start'):
            discussion_phase.set('start', datetime.utcnow().isoformat() + 'Z')

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
"
}
