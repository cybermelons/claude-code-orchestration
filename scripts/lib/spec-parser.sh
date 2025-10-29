#!/usr/bin/env bash
# Spec Parser Library - Extract sections from markdown spec files
# Part of lazy loading implementation for token reduction (Issue #72)

set -euo pipefail

# extract_section() - Extract specific section from markdown spec file
#
# Usage: extract_section <spec_file> <section_name>
#
# Arguments:
#   spec_file    - Path to markdown spec file
#   section_name - Section to extract: debates|acceptance|status|full
#
# Returns:
#   0 on success, 1 on error
#   Extracted content written to stdout
#
# Examples:
#   extract_section "docs/specs/issue-72.spec.md" "debates"
#   extract_section "docs/specs/issue-72.spec.md" "status"
#
extract_section() {
    local spec_file="$1"
    local section_name="$2"
    
    # Validate inputs
    if [[ -z "${spec_file:-}" ]]; then
        echo "ERROR: spec_file argument required" >&2
        return 1
    fi
    
    if [[ -z "${section_name:-}" ]]; then
        echo "ERROR: section_name argument required" >&2
        return 1
    fi
    
    if [[ ! -f "$spec_file" ]]; then
        echo "ERROR: Spec file not found: $spec_file" >&2
        return 1
    fi
    
    # Validate section name
    case "$section_name" in
        debates|acceptance|status|full)
            # Valid section names
            ;;
        *)
            echo "ERROR: Invalid section name '$section_name'. Valid options: debates, acceptance, status, full" >&2
            return 1
            ;;
    esac
    
    # Route to appropriate extraction function
    case "$section_name" in
        debates)
            _extract_debates "$spec_file"
            ;;
        acceptance)
            _extract_acceptance "$spec_file"
            ;;
        status)
            _extract_status "$spec_file"
            ;;
        full)
            _extract_full "$spec_file"
            ;;
    esac
}

# _extract_debates() - Extract DEBATE MARKERS section
_extract_debates() {
    local spec_file="$1"
    
    # Extract lines between "## DEBATE MARKERS" and next "##" or "---"
    # Use sed for robust extraction
    local in_section=0
    local found_section=0
    
    while IFS= read -r line; do
        # Check for section start
        if [[ "$line" =~ ^##[[:space:]]*DEBATE[[:space:]]*MARKERS ]]; then
            in_section=1
            found_section=1
            echo "$line"
            continue
        fi
        
        # If in section, check for end markers
        if [[ $in_section -eq 1 ]]; then
            # End on next ## heading (not ###) or --- separator
            if [[ "$line" =~ ^##[[:space:]][^#] ]] || [[ "$line" =~ ^---[[:space:]]*$ ]]; then
                break
            fi
            echo "$line"
        fi
    done < "$spec_file"
    
    # If section not found, return helpful message
    if [[ $found_section -eq 0 ]]; then
        echo "No DEBATE MARKERS section found in spec"
    fi
}

# _extract_acceptance() - Extract Acceptance Criteria section
_extract_acceptance() {
    local spec_file="$1"
    
    # Extract lines between "## Acceptance Criteria" and next "##"
    local in_section=0
    local found_section=0
    
    while IFS= read -r line; do
        # Check for section start
        if [[ "$line" =~ ^##[[:space:]]*Acceptance[[:space:]]*Criteria ]]; then
            in_section=1
            found_section=1
            echo "$line"
            continue
        fi
        
        # If in section, check for end marker
        if [[ $in_section -eq 1 ]]; then
            # End on next ## heading (not ###)
            if [[ "$line" =~ ^##[[:space:]][^#] ]]; then
                break
            fi
            echo "$line"
        fi
    done < "$spec_file"
    
    # If section not found, return helpful message
    if [[ $found_section -eq 0 ]]; then
        echo "No Acceptance Criteria section found in spec"
    fi
}

# _extract_status() - Extract status and completion metrics
_extract_status() {
    local spec_file="$1"
    
    echo "=== Spec Status Summary ==="
    echo ""
    
    # Extract header metadata (first 10 lines contain Issue, Status, Last Sync)
    head -10 "$spec_file" | grep -E '^\*\*(Issue|Created|Status|Last Sync)\*\*:' || true
    
    echo ""
    echo "=== Completion Metrics ==="
    echo ""
    
    # Count acceptance criteria
    local total_criteria=0
    local completed_criteria=0
    
    # Extract acceptance criteria section and count checkboxes
    while IFS= read -r line; do
        if [[ "$line" =~ ^-[[:space:]]*\[.*\] ]]; then
            ((total_criteria++))
            if [[ "$line" =~ ^-[[:space:]]*\[x\] ]] || [[ "$line" =~ ^-[[:space:]]*\[X\] ]]; then
                ((completed_criteria++))
            fi
        fi
    done < <(_extract_acceptance "$spec_file")
    
    echo "Acceptance Criteria: $completed_criteria/$total_criteria completed"
    
    # Count implementation scope items
    local total_scope=0
    local completed_scope=0
    
    # Extract implementation scope section
    local in_scope_section=0
    while IFS= read -r line; do
        if [[ "$line" =~ ^##[[:space:]]*Implementation[[:space:]]*Scope ]]; then
            in_scope_section=1
            continue
        fi
        
        if [[ $in_scope_section -eq 1 ]]; then
            # End on next ## heading
            if [[ "$line" =~ ^##[[:space:]][^#] ]]; then
                break
            fi
            
            if [[ "$line" =~ ^-[[:space:]]*\[.*\] ]]; then
                ((total_scope++))
                if [[ "$line" =~ ^-[[:space:]]*\[x\] ]] || [[ "$line" =~ ^-[[:space:]]*\[X\] ]]; then
                    ((completed_scope++))
                fi
            fi
        fi
    done < "$spec_file"
    
    if [[ $total_scope -gt 0 ]]; then
        echo "Implementation Scope: $completed_scope/$total_scope completed"
    fi
    
    # Count DEBATE markers
    local total_debates=0
    local resolved_debates=0
    
    while IFS= read -r line; do
        if [[ "$line" =~ ^###.*DEBATE ]]; then
            ((total_debates++))
            if [[ "$line" =~ RESOLVED ]]; then
                ((resolved_debates++))
            fi
        fi
    done < <(_extract_debates "$spec_file")
    
    if [[ $total_debates -gt 0 ]]; then
        echo "Debates: $resolved_debates/$total_debates resolved"
    fi
    
    # Calculate overall completion percentage
    if [[ $total_criteria -gt 0 ]]; then
        local completion_pct=$((completed_criteria * 100 / total_criteria))
        echo ""
        echo "Overall Progress: ${completion_pct}% complete"
    fi
}

# _extract_full() - Return entire spec file (passthrough)
_extract_full() {
    local spec_file="$1"
    cat "$spec_file"
}

# If script is executed directly (not sourced), run extract_section with arguments
if [[ "${BASH_SOURCE[0]:-}" == "${0:-}" ]]; then
    if [[ $# -lt 2 ]]; then
        echo "Usage: $0 <spec_file> <section_name>" >&2
        echo "Sections: debates, acceptance, status, full" >&2
        exit 1
    fi

    extract_section "$1" "$2"
fi
