#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"
# source "${pInit}/symlinks.sh"

# ----------------------------------------------------------------------
# Inventory all symbolic links.
# ----------------------------------------------------------------------
q-symlinks () {
    local directory
    directory="$(realpath -e -- "${1:-.}")" || return 1
    printf "\nHost: %s\nDirectory: %s\n\n" "$(hostname)" "${directory}"
    printf "%s\n" "All symbolic links:"
    find "${directory}" -type l -printf '%p -> %l\n'
}

# ----------------------------------------------------------------------
# Identify broken symbolic links.
# ----------------------------------------------------------------------
q-symlinks-broken () {
    local directory
    directory="$(realpath -e -- "${1:-.}")" || return 1
    printf "\nHost: %s\nDirectory: %s\n\n" "$(hostname)" "${directory}"
    printf "%s\n" "Broken symbolic links:"
    find "${directory}" -xtype l -printf '%p -> %l\n'
}

# ----------------------------------------------------------------------
# Summarize symbolic link integrity.
# ----------------------------------------------------------------------
q-symlinks-summary () {
    local directory total broken
    directory="$(realpath -e -- "${1:-.}")" || return 1
    total="$(find "${directory}" -type l -printf '.' | wc -c)"
    broken="$(find "${directory}" -xtype l -printf '.' | wc -c)"
    printf "\nHost: %s\nDirectory: %s\n\n" "$(hostname)" "${directory}"
    printf "Total symbolic links:  %8d\n" "${total}"
    printf "Valid symbolic links:  %8d\n" "$((total - broken))"
    printf "Broken symbolic links: %8d\n" "${broken}"
}

# ----------------------------------------------------------------------
# Catalogue the available symbolic link functions.
# ----------------------------------------------------------------------
q-symlinks-functions () {
    printf "\n%s\n\n" "Symbolic link interrogation functions:"
    printf "  %-24s %s\n" \
        "q-symlinks"           "Inventory all symbolic links" \
        "q-symlinks-broken"    "Identify broken symbolic links" \
        "q-symlinks-summary"   "Summarize symbolic link integrity" \
        "q-symlinks-functions" "Display this function catalogue"
    printf "\n%s\n" "Usage: q-symlinks[-broken|-summary] [directory]"
    printf "%s\n" "Default directory: current working directory"
    printf "%s\n" "Searches are recursive and read-only."
}
