# Bash Script Template & Conventions

## Core Rules
- **Single Source of Truth:** Maintain one authoritative copy of each script in its target directory; never create duplicate copies or symlinks across directories.
- **No Gaudy Comments:** Avoid decorative banner dividers (`# -------` or `# =======`). Keep comments minimal and functional.
- **Structured Flow:** Organize all execution logic using `new_step`, `sub_step`, and indentation.
- **Timer Invocation:** Call `display_total_elapsed_time` at the end of the script without trailing parentheses.

---

## Standard Template

```bash
#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# Invocation: ./script-name.sh (or source ./env-setup.sh)

# Initialize counters
counter=0
subcounter=0
start_time=${SECONDS}

# Count steps in batch process
function new_step() {
    counter=$((counter + 1))
    subcounter=0
    echo ""
    echo "Step ${counter}: ${1}"
}

function sub_step() {
    subcounter=$((subcounter + 1))
    echo ""
    echo "  Substep ${counter}.${subcounter}: ${1}"
}

# Function to print total elapsed time
function display_total_elapsed_time() {
    local total_elapsed_time=$((SECONDS - start_time))
    local total_minutes=$((total_elapsed_time / 60))
    local total_seconds=$((total_elapsed_time % 60))
    echo ""
    printf "Total elapsed time: %02d:%02d (MM:SS)\n" "$total_minutes" "$total_seconds"
}

new_step "First major task"
    sub_step "Detail or command"

display_total_elapsed_time
```