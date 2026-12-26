#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)$(realpath "${BASH_SOURCE[0]}")$(tput sgr0)"

# Invocation: ./configure-gcc-alternatives.sh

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

new_step "Register installed Ubuntu GCC suites in update-alternatives"
for ver in 14 15 16; do
    if [[ -x "/usr/bin/gcc-${ver}" && -x "/usr/bin/g++-${ver}" && -x "/usr/bin/gfortran-${ver}" && -x "/usr/bin/cpp-${ver}" ]]; then
        priority=$((ver * 10))
        sub_step "Registering GCC ${ver} (priority ${priority})"
        sudo update-alternatives \
            --install /usr/bin/gcc gcc "/usr/bin/gcc-${ver}" "${priority}" \
            --slave /usr/bin/g++ g++ "/usr/bin/g++-${ver}" \
            --slave /usr/bin/gfortran gfortran "/usr/bin/gfortran-${ver}"
    else
        sub_step "Skipping GCC ${ver} (not all 4 binaries present in /usr/bin)"
    fi
done

new_step "Set update-alternatives to auto (highest installed priority)"
sudo update-alternatives --auto gcc

new_step "Verify active alternatives and compiler version"
update-alternatives --display gcc
echo ""
gfortran --version | head -n 1

display_total_elapsed_time
