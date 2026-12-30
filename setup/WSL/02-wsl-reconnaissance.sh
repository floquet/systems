#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold 2>/dev/null)${BASH_SOURCE[0]}$(tput sgr0 2>/dev/null)"

# Invocation: bash ./02-wsl-reconnaissance.sh (Nuclide WSL)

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

new_step "Linux identity"
hostname -s
pwd
grep -E '^(PRETTY_NAME|VERSION_ID)=' /etc/os-release
uname -r

new_step "Memory and swap"
free -h
swapon --show

sub_step "Eight largest processes by resident memory (KiB)"
ps -eo pid,comm,rss --sort=-rss | head -n 9

new_step "Root filesystem capacity and inode availability"
df -hT /
df -i /
findmnt -n -o SOURCE,FSTYPE /

new_step "Available logical processors"
nproc

display_total_elapsed_time
