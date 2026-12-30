#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# Invocation:
#   ./git-audit-repos.sh              # Auto-detects root from $PWD or ~/repos-$(hostname -s)
#   ./git-audit-repos.sh $pRepos      # Scans all forges under $pRepos (bitbucket, gitlab, github)
#   ./git-audit-repos.sh $pGithub     # Scans only that single forge directory

# Initialize counters
counter=0
subcounter=0
start_time=${SECONDS}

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

function display_total_elapsed_time() {
    local total_elapsed_time=$((SECONDS - start_time))
    local total_minutes=$((total_elapsed_time / 60))
    local total_seconds=$((total_elapsed_time % 60))
    echo ""
    printf "Total elapsed time: %02d:%02d (MM:SS)\n" "$total_minutes" "$total_seconds"
}

#### actions go here

ALL_FORGES=("bitbucket" "gitlab" "github")
TARGET_DIRS=()

function resolve_targets() {
    local target="$1"

    # Case 1: Explicit argument provided
    if [[ -n "$target" ]]; then
        target=$(realpath "$target")
        local base
        base=$(basename "$target")
        for f in "${ALL_FORGES[@]}"; do
            if [[ "$base" == "$f" ]]; then
                TARGET_DIRS=("$target")
                return 0
            fi
        done
        # Otherwise treat as parent root containing forge subdirs
        for f in "${ALL_FORGES[@]}"; do
            [[ -d "${target}/${f}" ]] && TARGET_DIRS+=("${target}/${f}")
        done
        [[ ${#TARGET_DIRS[@]} -gt 0 ]] && return 0
        echo "Error: No forge directories found in ${target}" >&2
        return 1
    fi

    # Case 2: Walk up from $PWD to find parent root
    local dir="$PWD"
    while [[ "$dir" != "/" ]]; do
        for f in "${ALL_FORGES[@]}"; do
            if [[ -d "${dir}/${f}" ]]; then
                for sub in "${ALL_FORGES[@]}"; do
                    [[ -d "${dir}/${sub}" ]] && TARGET_DIRS+=("${dir}/${sub}")
                done
                return 0
            fi
        done
        dir="$(dirname "$dir")"
    done

    # Case 3: Host fallback ~/repos-$(hostname -s)
    local host_root="${HOME}/repos-$(hostname -s)"
    if [[ -d "$host_root" ]]; then
        for f in "${ALL_FORGES[@]}"; do
            [[ -d "${host_root}/${f}" ]] && TARGET_DIRS+=("${host_root}/${f}")
        done
        [[ ${#TARGET_DIRS[@]} -gt 0 ]] && return 0
    fi

    echo "Error: Could not locate forge directories (${ALL_FORGES[*]})." >&2
    return 1
}

resolve_targets "$1" || exit 1

C_RED=$(tput setaf 1)
C_YELLOW=$(tput setaf 3)
C_BLUE=$(tput setaf 4)
C_RESET=$(tput sgr0)

declare -a NEEDS_PULL=()
declare -a NEEDS_PUSH=()
declare -a DIRTY_REPOS=()
declare -a NO_UPSTREAM=()

new_step "Scanning ${#TARGET_DIRS[@]} forge target(s)"

for host_dir in "${TARGET_DIRS[@]}"; do
    host=$(basename "$host_dir")
    sub_step "Auditing forge: ${host} (${host_dir})"

    for repo in "${host_dir}"/*; do
        [[ -d "${repo}/.git" ]] || continue
        repo_label="${host}/$(basename "$repo")"

        GIT_TERMINAL_PROMPT=0 git -C "$repo" fetch --all --prune -q 2>/dev/null

        porcelain=$(git -C "$repo" status --porcelain 2>/dev/null)
        is_dirty=false
        if [[ -n "$porcelain" ]]; then
            is_dirty=true
            DIRTY_REPOS+=("$repo_label")
        fi

        upstream=$(git -C "$repo" rev-parse --abbrev-ref --symbolic-full-name @{u} 2>/dev/null)
        if [[ -z "$upstream" ]]; then
            NO_UPSTREAM+=("$repo_label")
            printf "  %-38s %s[NO UPSTREAM]%s%s\n" \
                "$repo_label" "$C_YELLOW" "$C_RESET" \
                "$($is_dirty && echo " ${C_RED}[DIRTY]${C_RESET}")"
            continue
        fi

        counts=$(git -C "$repo" rev-list --left-right --count HEAD..."$upstream" 2>/dev/null)
        ahead=$(echo "$counts" | awk '{print $1}')
        behind=$(echo "$counts" | awk '{print $2}')

        status_flags=""
        if [[ "$behind" -gt 0 ]]; then
            NEEDS_PULL+=("${repo_label} (${behind} behind)")
            status_flags+=" ${C_BLUE}[PULL: -${behind}]${C_RESET}"
        fi
        if [[ "$ahead" -gt 0 ]]; then
            NEEDS_PUSH+=("${repo_label} (${ahead} ahead)")
            status_flags+=" ${C_YELLOW}[PUSH: +${ahead}]${C_RESET}"
        fi
        if [[ "$is_dirty" == true ]]; then
            status_flags+=" ${C_RED}[DIRTY]${C_RESET}"
        fi

        if [[ -n "$status_flags" ]]; then
            printf "  %-38s%s\n" "$repo_label" "$status_flags"
        fi
    done
done

new_step "Summary Report"

echo "  Need PULL (${#NEEDS_PULL[@]}):"
for item in "${NEEDS_PULL[@]}"; do echo "    - $item"; done

echo "  Need PUSH (${#NEEDS_PUSH[@]}):"
for item in "${NEEDS_PUSH[@]}"; do echo "    - $item"; done

echo "  Uncommitted / Untracked Changes (${#DIRTY_REPOS[@]}):"
for item in "${DIRTY_REPOS[@]}"; do echo "    - $item"; done

echo "  No Upstream Tracking Branch (${#NO_UPSTREAM[@]}):"
for item in "${NO_UPSTREAM[@]}"; do echo "    - $item"; done

display_total_elapsed_time

