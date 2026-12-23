#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"
# Invocation: source fortran-probe.sh

probe() {
    printf '\n$ %s\n' "$*"
    "$@"
}

printf '\n===== SYSTEM =====\n'
probe hostname
probe whoami
probe pwd
probe uname -srmo

printf '\n===== COMPILER ENVIRONMENT =====\n'
printf 'FC       = %s\n' "${FC:-undefined}"
printf 'GFORTRAN = %s\n' "${GFORTRAN:-undefined}"
printf 'CC       = %s\n' "${CC:-undefined}"
printf 'CXX      = %s\n' "${CXX:-undefined}"

printf '\n===== AVAILABLE COMPILERS =====\n'
while IFS= read -r compiler; do
    printf '\n$ %s --version\n' "${compiler}"
    "${compiler}" --version | head -n 1
    printf 'Path: %s\n' "$(command -v "${compiler}")"
    printf 'Real: %s\n' "$(readlink -f "$(command -v "${compiler}")")"
done < <(
    compgen -c |
        grep -E '^(gcc|g\+\+|gfortran|flang|ifort|ifx|nvfortran)(-[0-9]+)?$' |
        sort -Vu
)

printf '\n===== COARRAY FORTRAN =====\n'
for cmd in caf cafrun; do
    if command -v "${cmd}" >/dev/null 2>&1; then
        probe type -a "${cmd}"
        probe "${cmd}" --version
    else
        printf '%s: not found\n' "${cmd}"
    fi
done

printf '\n===== MPI =====\n'
# mpifort -show
for cmd in mpifort mpicc mpirun; do
    if command -v "${cmd}" >/dev/null 2>&1; then
        probe type -a "${cmd}"
        probe "${cmd}" --version
    else
        printf '%s: not found\n' "${cmd}"
    fi
done

printf '\n===== WARNING FLAGS =====\n'
printf '%s\n' ${Wflags:-}

printf '\n===== DIAGNOSTIC FLAGS =====\n'
printf '%s\n' ${fflags:-}

printf '\n===== OPTIMIZATION FLAGS =====\n'
printf '%s\n' ${oflags:-}

printf '\n===== CANONICAL FLAGS =====\n'
printf '%s\n' ${allflags:-}

printf '\n===== PROBE COMPLETE =====\n'
