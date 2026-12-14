#! /bin/bash
printf '%s\n' "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# MacPorts Installer addition on 2020-06-02_at_19:57:24: adding an appropriate PATH variable for use with MacPorts.
export PATH="/opt/local/bin:/opt/local/sbin:$PATH"
# Finished adapting your PATH environment variable for use with MacPorts.



[ -f "/Users/dantopa/.ghcup/env" ] && . "/Users/dantopa/.ghcup/env" # ghcup-env
# Shared systems environment
source "${HOME}/.${HOSTNAME}.sh"

# Shared systems environment
source "${HOME}/.${HOSTNAME}.sh"
