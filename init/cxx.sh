#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# ----------------------------------------------------------------------
# C++ compiler
# ----------------------------------------------------------------------

export CXX=g++

# ----------------------------------------------------------------------
# GNU C++ warnings
# ----------------------------------------------------------------------

export CXX_WFLAGS="
-Wall
-Wextra
-Wpedantic
-Wshadow
-Wconversion
-Wsign-conversion
-Wformat=2
"

# ----------------------------------------------------------------------
# GNU C++ diagnostics
# ----------------------------------------------------------------------

export CXX_DFLAGS="
-fmax-errors=5
-fdiagnostics-color=auto
"

# ----------------------------------------------------------------------
# Optimization / language behavior
# ----------------------------------------------------------------------

export CXX_OFLAGS="
-std=c++17
-g
-Og
"

# Canonical flag set
export CXXFLAGS="${CXX_WFLAGS} ${CXX_DFLAGS} ${CXX_OFLAGS}"

# ----------------------------------------------------------------------
# Inspection
# ----------------------------------------------------------------------

alias echocxx='printf "%s\n" "$CXXFLAGS"'
alias echocxxw='printf "%s\n" "$CXX_WFLAGS"'
alias echocxxd='printf "%s\n" "$CXX_DFLAGS"'
alias echocxxo='printf "%s\n" "$CXX_OFLAGS"'
