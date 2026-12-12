#!/usr/bin/env bash
printf '%s\n' "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"
# Mon Aug 31 2026

# ----------------------------------------------------------------------
# Bootstrap location
# ----------------------------------------------------------------------

spack_bootstrap_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ----------------------------------------------------------------------
# Persistent locations
# ----------------------------------------------------------------------

spacktivity="/mnt/tethys/spacktivity"
spack_mirror="${spacktivity}/spack_mirror"
spack_yaml="${spacktivity}/spack_yaml"

# ----------------------------------------------------------------------
# Navigation
# ----------------------------------------------------------------------

gomirror() {
    cd "${spack_mirror}" || return
    pwd
}

gospacktivity() {
    cd "${HOME}/${spacktivity}" || return
    pwd
}

goyaml() {
    cd "${spack_yaml}" || return
    pwd
}

# ----------------------------------------------------------------------
# Load personal Spack tools
# ----------------------------------------------------------------------

l-spack() {
    source "${spack_bootstrap_dir}/spack-tools.sh"
}

# ----------------------------------------------------------------------
# Initialize Spack
#
# Run from the root of the Spack checkout.
# setup-env.sh establishes SPACK_ROOT.
# ----------------------------------------------------------------------

initspack() {

    if [[ ! -f share/spack/setup-env.sh ]]; then
        echo "ERROR: not in a Spack checkout"
        echo "missing:"
        echo "  $(pwd)/share/spack/setup-env.sh"
        return 1
    fi

    echo 'source share/spack/setup-env.sh'
    source share/spack/setup-env.sh

    echo 'l-spack'
    l-spack
}

# ----------------------------------------------------------------------
# Harmonize Spack infrastructure and package repositories
# ----------------------------------------------------------------------

harmonize-spack() (
    initspack || return 1
    printf '%s\n' "$(date), $(hostname), ${FUNCNAME[0]}"

    if [[ -z "${SPACK_ROOT:-}" ]]; then
        echo "ERROR: initialize Spack first"
        return 1
    fi

    local package_repo
    package_repo="$(command spack location -p petsc)" || return 1
    package_repo="$(git -C "${package_repo}" rev-parse --show-toplevel)" || return 1

    local repo
    for repo in "${SPACK_ROOT}" "${package_repo}"; do
        printf '\nRepository: %s\n\n' "${repo}"
        (
            set -x
            git -C "${repo}" remote -v &&
            git -C "${repo}" branch -vv &&
            git -C "${repo}" status --short &&
            git -C "${repo}" rev-parse HEAD &&
            git -C "${repo}" pull --ff-only &&
            git -C "${repo}" rev-parse HEAD
        ) || return 1
    done

    date
)

# ----------------------------------------------------------------------
# Create fresh Spack checkout
#
# Default directory:
#
#     spack-${HOSTNAME}
#
# Keep only the two most recent commits.
# ----------------------------------------------------------------------

genesis() {

    local target="${1:-spack-${HOSTNAME}}"

    echo \
        "git clone --depth 2 -c feature.manyFiles=true https://github.com/spack/spack.git ${target}"

    git clone \
        --depth 2 \
        -c feature.manyFiles=true \
        https://github.com/spack/spack.git \
        "${target}"
}

