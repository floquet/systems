#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold 2>/dev/null)${BASH_SOURCE[0]}$(tput sgr0 2>/dev/null)"

# Nuclide. Archive ONE authorized ordinary Git repository, including .git.
# Usage: bash 05-git-repository-preserve.sh APPROVED_BACKUP_DIRECTORY REPOSITORY
# Stop development in the repository before running this script.

main() {
    local dst="${1:-}" repo="${2:-}" top archive worktrees
    if [[ ! -d "$dst" || ! -d "$repo" ]]; then
        printf 'Supply existing approved backup directory and repository.\n' >&2
        return 1
    fi
    dst=$(realpath -- "$dst") || return 1
    repo=$(realpath -- "$repo") || return 1
    top=$(git -C "$repo" rev-parse --show-toplevel) || return 1
    if [[ "$top" != "$repo" || ! -d "$repo/.git" || -L "$repo/.git" ]]; then
        printf 'Not an ordinary self-contained repository root. Inspect separately.\n' >&2
        return 1
    fi
    if [[ "$dst" == "$repo" || "$dst" == "$repo/"* ]]; then
        printf 'Backup destination must be outside the repository.\n' >&2
        return 1
    fi
    if [[ -s "$repo/.git/objects/info/alternates" || -n "${GIT_ALTERNATE_OBJECT_DIRECTORIES:-}" ]]; then
        printf 'External object storage detected. Inspect separately.\n' >&2
        return 1
    fi
    worktrees=$(git -C "$repo" worktree list --porcelain) || return 1
    if [[ $(grep -c '^worktree ' <<< "$worktrees") != 1 ]]; then
        printf 'Linked worktrees detected. Preserve them separately before removal.\n' >&2
        return 1
    fi
    umask 077
    dst=$(mktemp -d "$dst/git-preserve.XXXXXXXX") || return 1
    archive="$(basename -- "$repo").tar.gz"
    printf 'Host: %s\n' "$(hostname -s)"
    printf 'Source: %s\n' "$repo"
    printf 'Destination: %s\n' "$dst"
    if ! tar -czf "$dst/$archive.partial" -C "$(dirname -- "$repo")" "$(basename -- "$repo")"; then
        printf 'Archive failed. Partial file is NOT a verified backup.\n' >&2
        return 1
    fi
    if ! tar -tzf "$dst/$archive.partial" >/dev/null; then
        printf 'Archive readability check failed.\n' >&2
        return 1
    fi
    mv -- "$dst/$archive.partial" "$dst/$archive" || return 1
    (cd "$dst" && sha256sum -- "$archive" > SHA256SUMS && sha256sum -c SHA256SUMS) || return 1
    printf 'Archive readable and checksum verified locally.\n'
    printf 'Verify sync and test extraction/restoration before removing the original.\n'
}
main "$@"
