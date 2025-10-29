#!/usr/bin/env python3
"""Task Writer Utility

Generates valid tasks.xml files from task breakdown data structures.
Part of Issue #57: Add task decomposition file output to /decompose command

Usage:
    from task_writer import write_tasks_xml

    write_tasks_xml(
        issue_number=57,
        title="Add task decomposition file output",
        tasks=[...],
        output_path=".context/tasks.xml"
    )
"""

import xml.etree.ElementTree as ET
from xml.dom import minidom
from datetime import datetime
from typing import List, Dict, Optional
import sys


def prettify_xml(elem: ET.Element) -> str:
    """Return a pretty-printed XML string for the Element."""
    rough_string = ET.tostring(elem, encoding='utf-8')
    reparsed = minidom.parseString(rough_string)
    return reparsed.toprettyxml(indent="  ", encoding='UTF-8').decode('utf-8')


def write_tasks_xml(
    issue_number: int,
    title: str,
    tasks: List[Dict],
    output_path: str = ".context/tasks.xml",
    created: Optional[str] = None
) -> None:
    """
    Generate tasks.xml file from task breakdown data.

    Args:
        issue_number: GitHub issue number
        title: Issue title
        tasks: List of task dictionaries with structure:
            {
                "task_id": "T001",
                "phase": "foundation",
                "title": "Task title",
                "description": "Task description",
                "files": ["path/to/file.py", ...],
                "dependencies": ["T000", ...],
                "validation": "Validation criteria",
                "complexity": "low|medium|high"
            }
        output_path: Path to write tasks.xml (default: .context/tasks.xml)
        created: ISO 8601 timestamp (default: current time)

    Raises:
        ValueError: If required fields are missing from task dictionaries
    """
    if created is None:
        created = datetime.now(datetime.UTC).strftime("%Y-%m-%dT%H:%M:%SZ") if hasattr(datetime, 'UTC') else datetime.utcnow().strftime("%Y-%m-%dT%H:%M:%SZ")

    # Create root element
    root = ET.Element("tasks")
    root.set("issue", str(issue_number))
    root.set("title", title)
    root.set("created", created)

    # Add comment
    comment = ET.Comment(
        f" Task Decomposition for Issue #{issue_number}\n"
        f"     Generated: {created}\n"
        f"     Source: task-decomposer agent analysis of finalized spec "
    )
    root.append(comment)

    # Group tasks by phase
    phases: Dict[str, List[Dict]] = {}
    for task in tasks:
        phase_name = task.get("phase", "default")
        if phase_name not in phases:
            phases[phase_name] = []
        phases[phase_name].append(task)

    # Build XML structure
    for phase_name, phase_tasks in phases.items():
        phase_elem = ET.SubElement(root, "phase")
        phase_elem.set("name", phase_name)

        for task in phase_tasks:
            # Validate required fields
            required_fields = ["task_id", "title", "description", "validation", "complexity"]
            for field in required_fields:
                if field not in task:
                    raise ValueError(f"Task missing required field '{field}': {task}")

            task_elem = ET.SubElement(phase_elem, "task")
            task_elem.set("id", task["task_id"])

            # Add task child elements
            title_elem = ET.SubElement(task_elem, "title")
            title_elem.text = task["title"]

            desc_elem = ET.SubElement(task_elem, "description")
            desc_elem.text = task["description"]

            files_elem = ET.SubElement(task_elem, "files")
            files_list = task.get("files", [])
            if isinstance(files_list, list):
                files_elem.text = "\n      ".join(files_list) if files_list else ""
            else:
                files_elem.text = str(files_list)

            deps_elem = ET.SubElement(task_elem, "dependencies")
            deps_list = task.get("dependencies", [])
            if isinstance(deps_list, list):
                deps_elem.text = " ".join(deps_list) if deps_list else ""
            else:
                deps_elem.text = str(deps_list)

            validation_elem = ET.SubElement(task_elem, "validation")
            validation_elem.text = task["validation"]

            complexity_elem = ET.SubElement(task_elem, "complexity")
            complexity_elem.text = task["complexity"]

    # Write to file with pretty formatting
    xml_string = prettify_xml(root)

    # Clean up extra blank lines
    lines = xml_string.split('\n')
    cleaned_lines = [lines[0]]  # Keep XML declaration
    for line in lines[1:]:
        if line.strip() or cleaned_lines[-1].strip():  # Keep non-empty or after non-empty
            cleaned_lines.append(line)

    with open(output_path, 'w', encoding='utf-8') as f:
        f.write('\n'.join(cleaned_lines))

    print(f"✅ Generated tasks.xml at {output_path}")
    print(f"   Issue: #{issue_number}")
    print(f"   Tasks: {len(tasks)} across {len(phases)} phases")


def main():
    """CLI interface for testing task_writer."""
    if len(sys.argv) < 2:
        print("Usage: task_writer.py <test>")
        print("       test: Generate sample tasks.xml for testing")
        sys.exit(1)

    if sys.argv[1] == "test":
        # Generate sample tasks.xml
        sample_tasks = [
            {
                "task_id": "T001",
                "phase": "foundation",
                "title": "Create XML schema template",
                "description": "Design and document the XML schema for tasks.xml",
                "files": ["docs/schemas/tasks.xml.template"],
                "dependencies": [],
                "validation": "Template file exists with complete structure",
                "complexity": "low"
            },
            {
                "task_id": "T002",
                "phase": "foundation",
                "title": "Create Python utility module",
                "description": "Build Python module for tasks.xml generation",
                "files": ["scripts/task_writer.py"],
                "dependencies": ["T001"],
                "validation": "Module can generate valid tasks.xml files",
                "complexity": "medium"
            }
        ]

        write_tasks_xml(
            issue_number=999,
            title="Test Issue",
            tasks=sample_tasks,
            output_path="/tmp/test-tasks.xml"
        )

        print("\n📄 Generated test file at /tmp/test-tasks.xml")


if __name__ == "__main__":
    main()
