# Bootstrap Pi agent configs
pi_config() {
    install -d "$HOME/.pi/agent"

    if [ ! -f "$HOME/.pi/agent/models.json" ]; then
        install /etc/pi-sandbox/models.json "$HOME/.pi/agent/models.json"
    fi

    if [[ $- == *i* && -n "$SSH_CONNECTION" && "$PWD" == "$HOME" ]]; then
        cd /workspace
    fi
}

# Setup npm for user-level installs
npm_config() {
    mkdir -p "$HOME/.local/share/npm" && npm config set prefix "$HOME/.local/share/npm"
    export PATH="$HOME/.local/share/npm/bin:$PATH"
}

# Ensure ssh-agent is running
ssh_agent_config() {
    if [ -z "$SSH_AUTH_SOCK" ]; then
        SSH_AUTH_SOCK=/tmp/ssh-agent-$(id -u).sock
        export SSH_AUTH_SOCK
    fi

    ssh-add -l >/dev/null 2>&1
    if [ $? -eq 2 ]; then
        rm -f "$SSH_AUTH_SOCK"
        ssh-agent -a "$SSH_AUTH_SOCK" >/dev/null
    fi
}

pi_config
npm_config
ssh_agent_config
