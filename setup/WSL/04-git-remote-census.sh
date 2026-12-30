#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold 2>/dev/null)${BASH_SOURCE[0]}$(tput sgr0 2>/dev/null)"

# Nuclide. Local-only repo census; no remote contact or push.
# Usage: bash 04-git-remote-census.sh PRIVATE_DESTINATION REPOSITORY_ROOT
# Raw remotes and repository names may be confidential. Never print or commit this report.

main() {
    local dst="${1:-}" root="${2:-}" marker repo name count=0
    if [[ ! -d "$dst" || ! -d "$root" ]]; then
        printf 'Supply existing private destination and repository root.\n' >&2
        return 1
    fi
    umask 077
    dst=$(mktemp -d "$(realpath -- "$dst")/git-census.XXXXXXXX") || return 1
    root=$(realpath -- "$root") || return 1
    export GIT_OPTIONAL_LOCKS=0
    while IFS= read -r -d '' marker; do
        repo=${marker%/.git}
        if git -C "$repo" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
            {
                printf '\n=== %s ===\n' "$repo"
                git -C "$repo" remote -v
                git -C "$repo" branch -vv
                git -C "$repo" status --short --branch
                git -C "$repo" stash list
            } >> "$dst/repositories.txt" 2>> "$dst/errors.txt"
            ((count+=1))
        fi
    done < <(find "$root" -name .git -prune -print0)
    printf 'Host: %s\n' "$(hostname -s)"
    printf 'Repositories inspected: %s\n' "$count"
    printf 'Private census directory: %s\n' "$dst"
    printf 'Remote-tracking refs may be stale. Review private report and errors locally.\n'
}
main "$@"
