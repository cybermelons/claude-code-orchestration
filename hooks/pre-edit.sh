#!/bin/bash
# Pre-edit logging hook for crash recovery
# Logs which file is being edited and current task context

# Only run in issue worktrees
if [[ ! "$PWD" =~ worktrees/issue-[0-9]+ ]]; then
  exit 0
fi

# Get file being edited from environment/args
FILE_PATH="${EDIT_FILE_PATH:-unknown}"

# Extract current task from session-log.xml
CURRENT_TASK="none"
if [ -f .orchestration/session-log.xml ]; then
  CURRENT_TASK=$(python3 -c "
import xml.etree.ElementTree as ET
try:
    tree = ET.parse('.orchestration/session-log.xml')
    root = tree.getroot()
    tasks = root.find('tasks')
    if tasks:
        for task in tasks.findall('task[@status=\"in_progress\"]'):
            task_id = task.get('id', 'unknown')
            assign = task.find('assign')
            desc = assign.text if assign is not None else 'unknown'
            print(f'{task_id}: {desc}')
            break
except:
    print('error')
" 2>/dev/null)
fi

# Create edit-log.xml if doesn't exist
if [ ! -f .orchestration/edit-log.xml ]; then
  cat > .orchestration/edit-log.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<edit-log>
  <!-- Crash recovery breadcrumbs: which files being edited for which tasks -->
</edit-log>
EOF
fi

# Append edit entry
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.orchestration/edit-log.xml')
root = tree.getroot()

edit = ET.SubElement(root, 'edit')
edit.set('ts', '$TIMESTAMP')
edit.set('file', '$FILE_PATH')
edit.set('task', '$CURRENT_TASK')

tree.write('.orchestration/edit-log.xml', xml_declaration=True, encoding='UTF-8')
" 2>/dev/null

# Always succeed, never block
exit 0
