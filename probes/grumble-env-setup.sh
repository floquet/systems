#!/usr/bin/env bash

printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# Invocation:
# source ./grumble-env-setup.sh

# Initialize counters

counter=0
subcounter=0
start_time=${SECONDS}

# Count steps in batch process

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

# ----------------------------------------------------------------------

# Working environment

# ----------------------------------------------------------------------

new_step "Identify working environment"

sub_step "hostname -s"
          hostname -s

sub_step "pwd"
          pwd

# ----------------------------------------------------------------------

# Spack

# ----------------------------------------------------------------------

new_step "Ensure Spack initialization"

sub_step "declare -F spack"

if declare -F spack; then
    echo "Spack is already initialized."
else
    sub_step 'source "${HOME}/spacktivity/genesis/share/spack/setup-env.sh"'
              source "${HOME}/spacktivity/genesis/share/spack/setup-env.sh" || return 1

    sub_step "declare -F spack"
              declare -F spack || return 1
fi

sub_step "spack --version"
          spack --version || return 1

# ----------------------------------------------------------------------

# Toolchain

# ----------------------------------------------------------------------

new_step "Load Spack packages"

sub_step "spack load /f3bx4xz"
          spack load /f3bx4xz || return 1

sub_step "spack load /tncglga"
          spack load /tncglga || return 1

# ----------------------------------------------------------------------

# SPRNG

# ----------------------------------------------------------------------

new_step "Configure SPRNG"

sub_step 'SPRNG_ROOT="$(spack location -i /tncglga)"'
          SPRNG_ROOT="$(spack location -i /tncglga)" || return 1

sub_step "export SPRNG_ROOT"
          export SPRNG_ROOT

sub_step 'echo "${SPRNG_ROOT}"'
          echo "${SPRNG_ROOT}"

# ----------------------------------------------------------------------

# Temporary storage

# ----------------------------------------------------------------------

new_step "Configure temporary storage"

sub_step 'export TMPDIR="${HOME}/spack-tmp"'
          export TMPDIR="${HOME}/spack-tmp"

sub_step "mkdir -p ${TMPDIR}"
          mkdir -p "${TMPDIR}" || return 1

sub_step 'echo "${TMPDIR}"'
          echo "${TMPDIR}"

# ----------------------------------------------------------------------

# Verification

# ----------------------------------------------------------------------

new_step "Verify compiler toolchain"

sub_step "command -v caf"
          command -v caf

sub_step "caf --version"
          caf --version

sub_step "command -v cafrun"
          command -v cafrun

sub_step "cafrun --version"
          cafrun --version

sub_step "command -v mpifort"
          command -v mpifort

sub_step "mpifort --version"
          mpifort --version

# ----------------------------------------------------------------------

# Summary

# ----------------------------------------------------------------------

elapsed=$((SECONDS - start_time))

echo ""
printf "time to configure grumble: %dh:%dm:%ds\n" \
    $((elapsed / 3600)) \
    $((elapsed % 3600 / 60)) \
    $((elapsed % 60))

echo ""
echo "end: $(date)"
