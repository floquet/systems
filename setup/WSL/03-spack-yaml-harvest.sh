#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold 2>/dev/null)${BASH_SOURCE[0]}$(tput sgr0 2>/dev/null)"

# Nuclide. No Spack invocation. Inventory paths only, then copy YAML files.
# Usage: bash 03-spack-yaml-harvest.sh PRIVATE_DESTINATION [OTHER_CONFIG_DIRECTORY ...]
# Destination must be private and approved; YAMLs may contain credentials.
# Explicit additional directories may include a known Spack checkout's etc/spack.

main() {
    local dst="${1:-}" root file relative count=0
    local -a roots
    if [[ -z "$dst" || ! -d "$dst" ]]; then
        printf 'Supply an existing private recovery directory.\n' >&2
        return 1
    fi
    shift
    umask 077
    dst=$(realpath -- "$dst") || return 1
    dst=$(mktemp -d "$dst/spack-yaml.XXXXXXXX") || return 1
    roots=("$HOME/.spack" "${XDG_CONFIG_HOME:-$HOME/.config}/spack" /etc/spack)
    if [[ -n "${SPACK_ROOT:-}" ]]; then
        roots+=("$SPACK_ROOT/etc/spack")
    fi
    roots+=("$@")
    printf 'Host: %s\n' "$(hostname -s)"
    printf 'Destination: %s\n' "$dst"
    for root in "${roots[@]}"; do
        [[ -d "$root" ]] || continue
        root=$(realpath -- "$root") || continue
        while IFS= read -r -d '' file; do
            relative="${file#/}"
            if mkdir -p -- "$dst/$(dirname -- "$relative")" &&
               cp -p -- "$file" "$dst/$relative"; then
                chmod 600 -- "$dst/$relative" || return 1
                printf '%s\n' "$relative" >> "$dst/paths.txt"
                ((count+=1))
            else
                printf 'Copy failed: %s\n' "$file" >&2
                return 1
            fi
        done < <(find "$root" -type f \( -name '*.yaml' -o -name '*.yml' -o -name 'spack.lock' \) -print0)
    done
    printf 'Files captured: %s\n' "$count"
    printf 'Review privately; do not disclose raw YAML or embedded secrets.\n'
}
main "$@"
