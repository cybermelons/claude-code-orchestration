#!/bin/bash

# Issue Orchestration: Finalize Specification
# Mark spec as finalized in session log

set -e

if [ ! -f .context/session-log.xml ]; then
    echo "Error: Not in an active issue worktree"
    exit 1
fi

# Check if spec exists by reading path from session log
SPEC_PATH=$(python3 -c "
import xml.etree.ElementTree as ET
try:
    tree = ET.parse('.context/session-log.xml')
    root = tree.getroot()
    spec = root.find('spec')
    if spec is not None:
        print(spec.get('path', ''))
    else:
        print('')
except:
    print('')
")

if [ -z "$SPEC_PATH" ] || [ ! -f "$SPEC_PATH" ]; then
    echo "Error: No specification found. Run /spec first."
    exit 1
fi

# Mark spec as finalized
python3 -c "
import xml.etree.ElementTree as ET
from datetime import datetime

tree = ET.parse('.context/session-log.xml')
root = tree.getroot()
spec = root.find('spec')

if spec is not None:
    spec.set('status', 'finalized')
    spec.set('last_sync', datetime.utcnow().isoformat() + 'Z')
    tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
    print('✅ Specification marked as finalized in session log')
    print('🚀 Ready for implementation phase')
else:
    print('❌ Spec element not found in session log')
    exit(1)
"