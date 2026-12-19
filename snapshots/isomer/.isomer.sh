#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# bootstrap: locate the shared systems repository
export pRepos="${HOME}/repos-${HOSTNAME}"
export pGithub="${pRepos}/github"
export pGitlab="${pRepos}/gitlab"

export pSystems="${pGithub}/systems"
export pInit="${pSystems}/init"

# shared shell environment
source "${pInit}/master.sh"

# experiment with Latex alignment
export pTheoremsGlobal=${pFramework}/global/latex-structures/theorems

alias hot='echo "cd $pGithub/f/caf/numa/monte-carlo/grumble"; cd "$pGithub/f/caf/numa/monte-carlo/grumble"; pwd'

# Optional machine-specific configuration
local_init="${HOME}/.local-${HOSTNAME}.sh"

if [[ -r "${local_init}" ]]; then
    source "${local_init}"
fi

unset local_init

#   echo 'export PATH=$HOME/.local/bin:$PATH' >> ~/.bashrc
#   source ~/.bashrc
#To run Zed now, '~/.local/bin/zed'


