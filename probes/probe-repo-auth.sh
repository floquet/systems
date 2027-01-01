#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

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
    printf "Total elapsed time: %02d:%02d (MM:SS)\n" \
        "$total_minutes" "$total_seconds"
}

export GIT_TERMINAL_PROMPT=0
export GCM_INTERACTIVE=Never
export GIT_ASKPASS=/bin/false

unset GH_DEBUG GLAB_DEBUG

function probe_api() {
    local output

    if output=$("$@" 2>&1); then
        echo "PASS: API authentication"
        printf '%s\n' "$output"
    else
        echo "FAIL: API authentication"
        printf '%s\n' "$output"
    fi
}

function probe_ssh() {
    local server="$1"
    local expected="$2"
    local output

    output=$(ssh -T \
        -o BatchMode=yes \
        -o ConnectTimeout=10 \
        -o StrictHostKeyChecking=yes \
        -o ConnectionAttempts=1 \
        "git@${server}" 2>&1)

    printf '%s\n' "$output"

    if printf '%s\n' "$output" | grep -qiF "$expected"; then
        echo "PASS: SSH authentication"
    else
        echo "FAIL: SSH authentication"
    fi
}

hostname -s
pwd

#### GitHub

new_step "GitHub"

sub_step "API authentication"

probe_api gh api --hostname github.com user --jq .login

sub_step "SSH authentication"

probe_ssh github.com "successfully authenticated"

#### GitLab

new_step "GitLab"

sub_step "API authentication"

probe_api glab auth status --hostname gitlab.com

sub_step "SSH authentication"

probe_ssh gitlab.com "Welcome to GitLab"

#### Bitbucket

new_step "Bitbucket"

sub_step "API authentication"

python3 - <<'PY'
import base64
import json
import os
import subprocess
import urllib.request
import urllib.error

email = os.environ.get("BITBUCKET_EMAIL", "dantopa@gmail.com")
token = os.environ.get("BITBUCKET_API_TOKEN")

if not token:
    try:
        result = subprocess.run(
            ["git", "credential", "fill"],
            input="protocol=https\nhost=bitbucket.org\n\n",
            text=True,
            capture_output=True,
            timeout=15
        )

        credentials = dict(
            line.split("=", 1)
            for line in result.stdout.splitlines()
            if "=" in line
        )

        token = credentials.get("password")

        if "@" in credentials.get("username", ""):
            email = credentials["username"]

    except subprocess.TimeoutExpired:
        print("NOT TESTED: credential helper timed out")

if not token:
    print("NOT TESTED: no Bitbucket HTTPS credential available")
else:
    authorization = base64.b64encode(
        f"{email}:{token}".encode()
    ).decode()

    request = urllib.request.Request(
        "https://api.bitbucket.org/2.0/user",
        headers={"Authorization": f"Basic {authorization}"}
    )

    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            user = json.load(response)
            print("PASS: API authentication")
            print(user.get("display_name", "Unknown user"))

    except urllib.error.HTTPError as error:
        print(f"FAIL: HTTP {error.code}")

    except Exception as error:
        print(f"FAIL: {type(error).__name__}: {error.reason}"
              if hasattr(error, "reason")
              else f"FAIL: {type(error).__name__}")
PY

sub_step "SSH authentication"

probe_ssh ssh.bitbucket.org "authenticated via ssh key"

display_total_elapsed_time
