#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# Invocation:
#   ./git-clean-repos.sh [options] [root_or_forge_dir]
#
# Options:
#   --aggressive       Run `git gc --aggressive` (slower, tighter pack compression)
#   --clean-untracked  Remove untracked working-tree files (`git clean -fd`) in clean repos
#   --force            Allow `--clean-untracked` even on repos with staged/modified tracked files
#   --dry-run          Report .git sizes and preview untracked files without modifying repos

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

command -v git >/dev/null 2>&1 || { echo "Error: git is not installed on ${HOSTNAME:-$(hostname -s)}" >&2; exit 1; }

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

AGGRESSIVE=false
CLEAN_UNTRACKED=false
FORCE_CLEAN=false
DRY_RUN=false
EXPLICIT_TARGET=""

for arg in "$@"; do
    case "$arg" in
        --aggressive)      AGGRESSIVE=true ;;
        --clean-untracked) CLEAN_UNTRACKED=true ;;
        --force)           FORCE_CLEAN=true ;;
        --dry-run)         DRY_RUN=true ;;
        *)                 EXPLICIT_TARGET="$arg" ;;
    esac
done

resolve_targets "$EXPLICIT_TARGET" || exit 1

C_YELLOW=$(tput setaf 3)
C_GREEN=$(tput setaf 2)
C_RESET=$(tput sgr0)

total_before_kb=0
total_after_kb=0
RUN_STAMP=$(date "+%Y-%m-%d %H:%M:%S %Z")

declare -a WRITTEN_FILES=()
declare -a ALL_SKIPPED_DIRTY=()
declare -a ALL_RECLAIMED_LINES=()

new_step "Running .git maintenance on ${HOST_NAME} (aggressive=${AGGRESSIVE}, clean_untracked=${CLEAN_UNTRACKED}, dry_run=${DRY_RUN})"

for host_dir in "${TARGET_DIRS[@]}"; do
    host=$(basename "$host_dir")
    flavor=$(forge_flavor "$host")
    report_file="${REPORT_DIR}/${HOST_NAME}-${flavor}-clean.txt"

    forge_before_kb=0
    forge_after_kb=0
    declare -a FORGE_LINES=()
    declare -a FORGE_SKIPPED=()

    sub_step "Optimizing forge: ${host} [${flavor}] (${host_dir})"

    for repo in "${host_dir}"/*; do
        [[ -d "${repo}/.git" ]] || continue
        repo_name=$(basename "$repo")
        repo_label="${flavor}/${repo_name}"

        before_kb=$(du -sk "${repo}/.git" | awk '{print $1}')
        forge_before_kb=$((forge_before_kb + before_kb))
        total_before_kb=$((total_before_kb + before_kb))

        # Check for staged or unstaged modifications to tracked files
        has_tracked_mods=false
        if ! git -C "$repo" diff --quiet 2>/dev/null || ! git -C "$repo" diff --cached --quiet 2>/dev/null; then
            has_tracked_mods=true
        fi

        if [[ "$DRY_RUN" == true ]]; then
            after_kb="$before_kb"
            if [[ "$CLEAN_UNTRACKED" == true ]]; then
                preview=$(git -C "$repo" clean -nd 2>/dev/null)
                if [[ -n "$preview" ]]; then
                    if [[ "$has_tracked_mods" == true && "$FORCE_CLEAN" == false ]]; then
                        printf "  %-38s %s[SKIP UNTRACKED: tracked mods present]%s\n" \
                            "$repo_label" "$C_YELLOW" "$C_RESET"
                        FORGE_SKIPPED+=("$repo_label")
                        ALL_SKIPPED_DIRTY+=("$repo_label")
                    else
                        printf "  %-38s [DRY-RUN would remove untracked files]\n" "$repo_label"
                        FORGE_LINES+=("  ${repo_label}: dry-run untracked preview")
                    fi
                fi
            fi
        else
            # 1. Prune stale remote-tracking branches across all remotes
            while IFS= read -r remote; do
                [[ -n "$remote" ]] && git -C "$repo" remote prune "$remote" >/dev/null 2>&1
            done < <(git -C "$repo" remote 2>/dev/null)

            # 2. Expire old reflog entries & repack objects
            git -C "$repo" reflog expire --expire=30.days.ago --expire-unreachable=now --all >/dev/null 2>&1
            if [[ "$AGGRESSIVE" == true ]]; then
                git -C "$repo" gc --aggressive --prune=now -q 2>/dev/null
            else
                git -C "$repo" gc --prune=now -q 2>/dev/null
            fi

            # 3. Safely clean untracked files only when tracked tree is clean (unless --force)
            if [[ "$CLEAN_UNTRACKED" == true ]]; then
                if [[ "$has_tracked_mods" == true && "$FORCE_CLEAN" == false ]]; then
                    printf "  %-38s %s[SKIP UNTRACKED: tracked mods present]%s\n" \
                        "$repo_label" "$C_YELLOW" "$C_RESET"
                    FORGE_SKIPPED+=("$repo_label")
                    ALL_SKIPPED_DIRTY+=("$repo_label")
                else
                    git -C "$repo" clean -fd -q 2>/dev/null
                fi
            fi

            after_kb=$(du -sk "${repo}/.git" | awk '{print $1}')
        fi

        forge_after_kb=$((forge_after_kb + after_kb))
        total_after_kb=$((total_after_kb + after_kb))

        saved_kb=$((before_kb - after_kb))
        if [[ "$saved_kb" -gt 1024 ]]; then
            line=$(printf "  %-38s reclaimed %d MB (%d MB -> %d MB)" \
                "$repo_label" $((saved_kb / 1024)) $((before_kb / 1024)) $((after_kb / 1024)))
            printf "%s%s%s\n" "$C_GREEN" "$line" "$C_RESET"
            FORGE_LINES+=("$line")
            ALL_RECLAIMED_LINES+=("$line")
        fi
    done

    forge_saved_mb=$(( (forge_before_kb - forge_after_kb) / 1024 ))
    {
        printf "Host:      %s\n" "$HOST_NAME"
        printf "Forge:     %s (%s)\n" "$host" "$flavor"
        printf "Path:      %s\n" "$host_dir"
        printf "Timestamp: %s\n" "$RUN_STAMP"
        printf "Options:   aggressive=%s clean_untracked=%s force=%s dry_run=%s\n" \
            "$AGGRESSIVE" "$CLEAN_UNTRACKED" "$FORCE_CLEAN" "$DRY_RUN"
        printf "============================================================\n"
        printf "Footprint: %d MB -> %d MB (Saved: %d MB)\n\n" \
            $((forge_before_kb / 1024)) $((forge_after_kb / 1024)) "$forge_saved_mb"
        if [[ ${#FORGE_LINES[@]} -gt 0 ]]; then
            printf "Reclaimed (>1 MB):\n"
            printf "%s\n" "${FORGE_LINES[@]}"
        fi
        if [[ ${#FORGE_SKIPPED[@]} -gt 0 ]]; then
            printf "\nSkipped --clean-untracked (tracked mods present):\n"
            for item in "${FORGE_SKIPPED[@]}"; do printf "  - %s\n" "$item"; done
        fi
    } > "$report_file"

    WRITTEN_FILES+=("$report_file")
done

if [[ ${#TARGET_DIRS[@]} -gt 1 ]]; then
    all_report="${REPORT_DIR}/${HOST_NAME}-all-clean.txt"
    saved_total_mb=$(( (total_before_kb - total_after_kb) / 1024 ))
    {
        printf "Host:      %s\n" "$HOST_NAME"
        printf "Forges:    %s\n" "${ALL_FORGES[*]}"
        printf "Timestamp: %s\n" "$RUN_STAMP"
        printf "Options:   aggressive=%s clean_untracked=%s force=%s dry_run=%s\n" \
            "$AGGRESSIVE" "$CLEAN_UNTRACKED" "$FORCE_CLEAN" "$DRY_RUN"
        printf "============================================================\n"
        printf "Total .git footprint: %d MB -> %d MB (Saved: %d MB)\n" \
            $((total_before_kb / 1024)) $((total_after_kb / 1024)) "$saved_total_mb"
        if [[ ${#ALL_RECLAIMED_LINES[@]} -gt 0 ]]; then
            printf "\nReclaimed (>1 MB):\n"
            printf "%s\n" "${ALL_RECLAIMED_LINES[@]}"
        fi
        if [[ ${#ALL_SKIPPED_DIRTY[@]} -gt 0 ]]; then
            printf "\nSkipped --clean-untracked (tracked mods present):\n"
            for item in "${ALL_SKIPPED_DIRTY[@]}"; do printf "  - %s\n" "$item"; done
        fi
    } > "$all_report"
    WRITTEN_FILES+=("$all_report")
fi

new_step "Storage Summary (${HOST_NAME})"
saved_total_mb=$(( (total_before_kb - total_after_kb) / 1024 ))
printf "  Total .git footprint: %d MB -> %d MB (Saved: %d MB)\n" \
    $((total_before_kb / 1024)) $((total_after_kb / 1024)) "$saved_total_mb"

new_step "Recorded Reports"
for f in "${WRITTEN_FILES[@]}"; do
    echo "  -> $f"
done

display_total_elapsed_time
