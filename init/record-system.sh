#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

: "${pSnapshot:?pSnapshot is not defined}"

# Capture Ubuntu system information
{
    date

    echo
    echo "COMMAND: hostnamectl"
    hostnamectl

    echo
    echo "COMMAND: uname -a"
    uname -a

    echo
    echo "COMMAND: lsb_release -a"
    lsb_release -a

    echo
    echo "COMMAND: lscpu"
    lscpu

    echo
    echo "COMMAND: lscpu -e"
    lscpu -e

    echo
    echo "COMMAND: lscpu -C"
    lscpu -C

    echo
    echo "COMMAND: numactl --hardware"
    numactl --hardware

    echo
    echo "COMMAND: free -h"
    free -h

    echo
    echo "COMMAND: lsblk"
    lsblk

    echo
    echo "COMMAND: df -hT"
    df -hT

    echo
    echo "COMMAND: findmnt"
    findmnt

} > "${pSnapshot}/system.txt" 2>&1

