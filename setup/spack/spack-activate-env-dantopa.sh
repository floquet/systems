#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# Invocation: source spack-activate-env-dantopa

printf '\n$ source /home/dantopa/spacktivity/genesis/share/spack/setup-env.sh\n'
source /home/dantopa/spacktivity/genesis/share/spack/setup-env.sh

printf '\n$ spack env activate env-dantopa\n'
if spack env activate env-dantopa; then
    printf '\n$ spack env status\n'
    spack env status

    printf '\n$ spack find -l pagmo2\n'
    spack find -l pagmo2

    printf '\n$ spack location -i pagmo2@2.20.0\n'
    if SPACK_PAGMO_PREFIX=$(spack location -i pagmo2@2.20.0); then
        export SPACK_PAGMO_PREFIX

        printf '\n$ echo "${SPACK_PAGMO_PREFIX}"\n'
        echo "${SPACK_PAGMO_PREFIX}"

        printf '\n$ ls -l "${SPACK_PAGMO_PREFIX}/include/pagmo/algorithms/nsga3.hpp"\n'
        ls -l "${SPACK_PAGMO_PREFIX}/include/pagmo/algorithms/nsga3.hpp"
    else
        unset SPACK_PAGMO_PREFIX
        printf 'Unable to locate pagmo2 2.20.0.\n'
    fi
else
    unset SPACK_PAGMO_PREFIX
    printf 'Activation failed: env-dantopa is unavailable.\n'
fi
