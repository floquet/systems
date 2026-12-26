#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# ----------------------------------------------------------------------
# Fortran compiler
# ----------------------------------------------------------------------

alias gcc=gcc-16
alias gfortran=gfortran-16
export GFORTRAN=gfortran-16

export FC=caf

# ----------------------------------------------------------------------
# GNU Fortran warnings
# ----------------------------------------------------------------------

export Wflags="
-Wall
-Wextra
-Waliasing
-Wsurprising
-Wimplicit-procedure
-Wintrinsics-std
-Wfunction-elimination
-Wc-binding-type
# -Wrealloc-lhs-all
-Wrealloc-lhs
-Wuse-without-only
-Wconversion-extra
"

# ----------------------------------------------------------------------
# GNU Fortran diagnostics / runtime checking
# ----------------------------------------------------------------------

export fflags="
-ffpe-trap=denormal,invalid,zero
-fbacktrace
-fmax-errors=5
-fcheck=all
-fcheck=do
-fcheck=pointer
-fno-protect-parens
-faggressive-function-elimination
-fdiagnostics-color=auto
-finit-derived
-fimplicit-none
-fallow-argument-mismatch
"

# ----------------------------------------------------------------------
# Specialized numerical-kernel option
# ----------------------------------------------------------------------
# -fno-realloc-lhs
#     Suppresses standard Fortran automatic allocation and reallocation.
#     Potentially useful in intensive numerical kernels with controlled
#     allocation lifetimes and array dimensions.
#     Not appropriate as a universal compiler flag.
#     Prefer -Wrealloc-lhs-all to identify potential reallocations.
#     Enable selectively, based on measured performance.

# ----------------------------------------------------------------------
# Optimization / language behavior
# ----------------------------------------------------------------------

export oflags="
-g
-Og
-pedantic
"

# Canonical flag set
export allflags="${Wflags} ${fflags} ${oflags}"

# ----------------------------------------------------------------------
# Inspection
# ----------------------------------------------------------------------

alias echogf='printf "%s\n" "$allflags"'
alias echowf='printf "%s\n" "$Wflags"'
alias echoff='printf "%s\n" "$fflags"'
alias echoof='printf "%s\n" "$oflags"'

# ----------------------------------------------------------------------
# Compile a single .f08 source
#
# Usage:
#     gf alpha
#
# Executes:
#     gfortran <flags> alpha.f08 -o alpha
# ----------------------------------------------------------------------

gf() {
    local stem="$1"

    if [[ -z "$stem" ]]; then
        echo "Usage: gf <file-stem>"
        return 1
    fi

    echo "gfortran ${allflags} ${stem}.f08 -o ${stem}"
    gfortran ${allflags} "${stem}.f08" -o "${stem}"
}

# ----------------------------------------------------------------------
# Compiler philosophy: disciplined scientific programming
# ----------------------------------------------------------------------
#
# The compiler is an ally in writing correct, robust, maintainable,
# and efficient scientific software.
#
# Enable meaningful diagnostics. Investigate their causes.
# Do not confuse the absence of warnings with correctness.
# Do not confuse the presence of warnings with incorrectness.
#
# Distinguish three independent mechanisms:
#
#   1. Automatic allocation and reallocation of the left-hand side.
#   2. Creation of temporary storage during expression evaluation.
#   3. Placement of temporary storage on the stack or heap.
#
# Automatic reallocation is a standard Fortran language feature,
# not an inherently undesirable programming practice.
#
# ----------------------------------------------------------------------
# Recommended general-purpose diagnostics
# ----------------------------------------------------------------------
#
# -Wrealloc-lhs
#     Identify potential automatic reallocation of arrays.
#     Particularly relevant to numerical kernels where repeated
#     allocation may impose measurable computational costs.
#
# -Warray-temporaries
#     Identify compiler-generated array temporaries.
#     Investigate unnecessary memory traffic, copying, and storage.
#
# ----------------------------------------------------------------------
# Reserve for specialized investigations
# ----------------------------------------------------------------------
#
# -Wrealloc-lhs-all
#     Diagnose potential reallocation, including scalar characters.
#     Useful for detailed allocation audits but unnecessarily noisy
#     for intentional deferred-length character assignments.
#
# -fstack-arrays
#     Place unknown-size arrays and array temporaries on the stack.
#     Consider stack capacity and memory requirements before use.
#
# -fmax-stack-var-size=<n>
#     Control stack placement of certain constant-bound local arrays.
#     Not a universal control for temporary-array storage.
#
# ----------------------------------------------------------------------
# Avoid as a universal default
# ----------------------------------------------------------------------
#
# -fno-realloc-lhs
#     Disable standard automatic allocation and reallocation on
#     intrinsic assignment.
#
#     Changes language semantics rather than merely issuing diagnostics.
#     Does not necessarily eliminate right-hand-side temporaries.
#     Does not constitute a general remedy for stack overflow.
#
#     Reserve for carefully controlled numerical kernels with explicit
#     allocation, verified dimensions, and demonstrated benefit.
#
# ----------------------------------------------------------------------
# Principles
# ----------------------------------------------------------------------
#
# Preserve standard language semantics.
# Prefer diagnostics to blanket restrictions.
# Distinguish correctness from performance.
# Distinguish intentional allocation from accidental allocation.
# Measure computational costs before attempting optimization.
# Preserve diagnostic evidence and document configuration decisions.
#
# The objective is disciplined code, not simply silent compilation.
# The compiler is our best friend in achieving that objective.
#
# ----------------------------------------------------------------------


