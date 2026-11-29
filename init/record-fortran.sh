#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# Capture Fortran / CAF / MPI configuration
{
    date
    hostname
    whoami
    q-fortran-stack
} > "${pSnapshot}/fortran.txt" 2>&1
