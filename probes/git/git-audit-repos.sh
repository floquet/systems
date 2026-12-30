#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# Invocation:
#   ./git-audit-repos.sh              # Scans all forges; writes <host>-<flavor>.txt and <host>-all.txt
#   ./git-audit-repos.sh $pGithub     # Scans GitHub only; writes <host>-gh.txt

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

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPORT_DIR="${SCRIPT_DIR}/reports"
mkdir -p "$REPORT_DIR"

HOST_NAME="${HOSTNAME:-$(hostname -s)}"
HOST_NAME="${HOST_NAME%%.*}"

ALL_FORGES=("bitbucket" "gitlab" "github")
TARGET_DIRS=()

function forge_flavor() {
    case "$1" in
        bitbucket) echo "bb" ;;
        gitlab)    echo "gl" ;;
        github)    echo "gh" ;;
        *)         echo "$1" ;;
    esac
}

function resolve_targets() {
    local target="$1"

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
        for f in "${ALL_FORGES[@]}"; do
            [[ -d "${target}/${f}" ]] && TARGET_DIRS+=("${target}/${f}")
        done
        [[ ${#TARGET_DIRS[@]} -gt 0 ]] && return 0
        echo "Error: No forge directories found in ${target}" >&2
        return 1
    fi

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

    local host_root="${HOME}/repos-${HOST_NAME}"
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

declare -a ALL_PULL=()
declare -a ALL_PUSH=()
declare -a ALL_DIRTY=()
declare -a ALL_NO_UPSTREAM=()
declare -a WRITTEN_FILES=()

RUN_STAMP=$(date "+%Y-%m-%d %H:%M:%S %Z")

new_step "Scanning ${#TARGET_DIRS[@]} forge target(s) on ${HOST_NAME}"

for host_dir in "${TARGET_DIRS[@]}"; do
    host=$(basename "$host_dir")
    flavor=$(forge_flavor "$host")
    report_file="${REPORT_DIR}/${HOST_NAME}-${flavor}.txt"

    declare -a FORGE_PULL=()
    declare -a FORGE_PUSH=()
    declare -a FORGE_DIRTY=()
    declare -a FORGE_NO_UPSTREAM=()
    declare -a FORGE_LINES=()

    sub_step "Auditing forge: ${host} [${flavor}] (${host_dir})"

    for repo in "${host_dir}"/*; do
        [[ -d "${repo}/.git" ]] || continue
        repo_name=$(basename "$repo")
        repo_label="${flavor}/${repo_name}"

        GIT_TERMINAL_PROMPT=0 git -C "$repo" fetch --all --prune -q 2>/dev/null

        porcelain=$(git -C "$repo" status --porcelain 2>/dev/null)
        is_dirty=false
        if [[ -n "$porcelain" ]]; then
            is_dirty=true
            FORGE_DIRTY+=("$repo_label")
            ALL_DIRTY+=("$repo_label")
        fi

        upstream=$(git -C "$repo" rev-parse --abbrev-ref --symbolic-full-name @{u} 2>/dev/null)
        if [[ -z "$upstream" ]]; then
            FORGE_NO_UPSTREAM+=("$repo_label")
            ALL_NO_UPSTREAM+=("$repo_label")
            plain_flag="[NO UPSTREAM]$($is_dirty && echo " [DIRTY]")"
            FORGE_LINES+=("$(printf "  %-38s %s" "$repo_label" "$plain_flag")")
            printf "  %-38s %s[NO UPSTREAM]%s%s\n" \
                "$repo_label" "$C_YELLOW" "$C_RESET" \
                "$($is_dirty && echo " ${C_RED}[DIRTY]${C_RESET}")"
            continue
        fi

        counts=$(git -C "$repo" rev-list --left-right --count HEAD..."$upstream" 2>/dev/null)
        ahead=$(echo "$counts" | awk '{print $1}')
        behind=$(echo "$counts" | awk '{print $2}')

        color_flags=""
        plain_flags=""
        if [[ "$behind" -gt 0 ]]; then
            entry="${repo_label} (${behind} behind)"
            FORGE_PULL+=("$entry")
            ALL_PULL+=("$entry")
            color_flags+=" ${C_BLUE}[PULL: -${behind}]${C_RESET}"
            plain_flags+=" [PULL: -${behind}]"
        fi
        if [[ "$ahead" -gt 0 ]]; then
            entry="${repo_label} (${ahead} ahead)"
            FORGE_PUSH+=("$entry")
            ALL_PUSH+=("$entry")
            color_flags+=" ${C_YELLOW}[PUSH: +${ahead}]${C_RESET}"
            plain_flags+=" [PUSH: +${ahead}]"
        fi
        if [[ "$is_dirty" == true ]]; then
            color_flags+=" ${C_RED}[DIRTY]${C_RESET}"
            plain_flags+=" [DIRTY]"
        fi

        if [[ -n "$color_flags" ]]; then
            FORGE_LINES+=("$(printf "  %-38s%s" "$repo_label" "$plain_flags")")
            printf "  %-38s%s\n" "$repo_label" "$color_flags"
        fi
    done

    # Write clean, plain-text per-forge report
    {
        printf "Host:      %s\n" "$HOST_NAME"
        printf "Forge:     %s (%s)\n" "$host" "$flavor"
        printf "Path:      %s\n" "$host_dir"
        printf "Timestamp: %s\n" "$RUN_STAMP"
        printf "============================================================\n"
        if [[ ${#FORGE_LINES[@]} -eq 0 ]]; then
            printf "All repositories clean and up to date.\n"
        else
            printf "%s\n" "${FORGE_LINES[@]}"
        fi
        printf "\nSummary [%s/%s]:\n" "$HOST_NAME" "$flavor"
        printf "  Need PULL (%d):\n" "${#FORGE_PULL[@]}"
        for item in "${FORGE_PULL[@]}"; do printf "    - %s\n" "$item"; done
        printf "  Need PUSH (%d):\n" "${#FORGE_PUSH[@]}"
        for item in "${FORGE_PUSH[@]}"; do printf "    - %s\n" "$item"; done
        printf "  Dirty (%d):\n" "${#FORGE_DIRTY[@]}"
        for item in "${FORGE_DIRTY[@]}"; do printf "    - %s\n" "$item"; done
        printf "  No Upstream (%d):\n" "${#FORGE_NO_UPSTREAM[@]}"
        for item in "${FORGE_NO_UPSTREAM[@]}"; do printf "    - %s\n" "$item"; done
    } > "$report_file"

    WRITTEN_FILES+=("$report_file")
done

# If multiple forges were scanned, also write a combined host report
if [[ ${#TARGET_DIRS[@]} -gt 1 ]]; then
    all_report="${REPORT_DIR}/${HOST_NAME}-all.txt"
    {
        printf "Host:      %s\n" "$HOST_NAME"
        printf "Forges:    %s\n" "${ALL_FORGES[*]}"
        printf "Timestamp: %s\n" "$RUN_STAMP"
        printf "============================================================\n"
        printf "Need PULL (%d):\n" "${#ALL_PULL[@]}"
        for item in "${ALL_PULL[@]}"; do printf "  - %s\n" "$item"; done
        printf "Need PUSH (%d):\n" "${#ALL_PUSH[@]}"
        for item in "${ALL_PUSH[@]}"; do printf "  - %s\n" "$item"; done
        printf "Dirty (%d):\n" "${#ALL_DIRTY[@]}"
        for item in "${ALL_DIRTY[@]}"; do printf "  - %s\n" "$item"; done
        printf "No Upstream (%d):\n" "${#ALL_NO_UPSTREAM[@]}"
        for item in "${ALL_NO_UPSTREAM[@]}"; do printf "  - %s\n" "$item"; done
    } > "$all_report"
    WRITTEN_FILES+=("$all_report")
fi

new_step "Summary Report (${HOST_NAME})"

echo "  Need PULL (${#ALL_PULL[@]}):"
for item in "${ALL_PULL[@]}"; do echo "    - $item"; done

echo "  Need PUSH (${#ALL_PUSH[@]}):"
for item in "${ALL_PUSH[@]}"; do echo "    - $item"; done

echo "  Uncommitted / Untracked Changes (${#ALL_DIRTY[@]}):"
for item in "${ALL_DIRTY[@]}"; do echo "    - $item"; done

echo "  No Upstream Tracking Branch (${#ALL_NO_UPSTREAM[@]}):"
for item in "${ALL_NO_UPSTREAM[@]}"; do echo "    - $item"; done

new_step "Recorded Reports"
for f in "${WRITTEN_FILES[@]}"; do
    echo "  -> $f"
done

display_total_elapsed_time

