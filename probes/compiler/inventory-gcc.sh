#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)$(realpath "${BASH_SOURCE[0]}")$(tput sgr0)"

# Invocation: ./inventory-gcc.sh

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

# Function to print total elapsed time
function display_total_elapsed_time() {
    local total_elapsed_time=$((SECONDS - start_time))
    local total_minutes=$((total_elapsed_time / 60))
    local total_seconds=$((total_elapsed_time % 60))
    echo ""
    printf "Total elapsed time: %02d:%02d (MM:SS)\n" "$total_minutes" "$total_seconds"
}

#### actions go here

new_step "Active compilers on current PATH"
for tool in gcc g++ gfortran cpp; do
    if command -v "$tool" >/dev/null 2>&1; then
        printf "  %-10s -> %s (%s)\n" \
            "$tool" \
            "$(command -v "$tool")" \
            "$("$tool" --version | head -n 1)"
    else
        printf "  %-10s -> NOT FOUND\n" "$tool"
    fi
done

new_step "All versioned gcc / g++ / gfortran binaries in standard system paths"
for dir in /usr/bin /usr/local/bin /opt/*/bin; do
    if [ -d "$dir" ]; then
        find "$dir" -maxdepth 1 \( -name 'gcc*' -o -name 'g++*' -o -name 'gfortran*' \) \
            ! -name '*-ar*' ! -name '*-nm*' ! -name '*-ranlib*' \
            -printf "  %p -> %l\n" 2>/dev/null | sort
    fi
done

new_step "Debian/Ubuntu update-alternatives status"
for grp in gcc g++ gfortran; do
    sub_step "Alternatives group: ${grp}"
    update-alternatives --display "$grp" 2>/dev/null || echo "  (no update-alternatives group configured for ${grp})"
done

new_step "Installed apt / dpkg GCC & GFortran packages"
dpkg-query -W -f='  ${Status}\t${Package}\t${Version}\n' \
    'gcc' 'gcc-[0-9]*' 'g++' 'g++-[0-9]*' 'gfortran' 'gfortran-[0-9]*' 2>/dev/null \
    | grep '^  install ok installed' | cut -f2- | column -t

new_step "Available gcc / gfortran versions in Ubuntu apt repositories"
apt-cache policy gcc-14 gcc-15 gcc-16 gfortran-14 gfortran-15 gfortran-16 2>/dev/null \
    | grep -E '^(gcc|gfortran)-[0-9]+:|Installed:|Candidate:'

new_step "Spack-installed GCC compilers (if Spack is present)"
SPACK_SETUP="${HOME}/spacktivity/genesis/share/spack/setup-env.sh"
if [ -f "$SPACK_SETUP" ]; then
    # Source in a subshell so your interactive environment stays clean
    (
        source "$SPACK_SETUP"
        spack compilers
        echo ""
        spack find -v gcc
    )
else
    echo "  Spack setup script not found at ${SPACK_SETUP}"
fi

display_total_elapsed_time
