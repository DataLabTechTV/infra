if [[ $- == *i* && -n "$SSH_CONNECTION" && "$PWD" == "$HOME" ]]; then
    cd /workspace
fi

# Setup npm for user-level installs
mkdir -p "$HOME/.local/share/npm" && npm config set prefix "$HOME/.local/share/npm"
export PATH="$HOME/.local/share/npm/bin:$PATH"

# Ensure ssh-agent is running

if [ -z "$SSH_AUTH_SOCK" ]; then
    SSH_AUTH_SOCK=/tmp/ssh-agent-$(id -u).sock
    export SSH_AUTH_SOCK
fi

ssh-add -l >/dev/null 2>&1
if [ $? -eq 2 ]; then
    rm -f "$SSH_AUTH_SOCK"
    ssh-agent -a "$SSH_AUTH_SOCK" >/dev/null
fi
