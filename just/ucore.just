set working-directory := '..'

default_ucore_ssh_authorized_key_path := env("HOME") / ".ssh/libvirt.pub"

export UCORE_SSH_AUTHORIZED_KEY_PATH := env("UCORE_SSH_AUTHORIZED_KEY_PATH", default_ucore_ssh_authorized_key_path)

_default:
    @just --justfile '{{module_file()}}' --list --unsorted

_render_butane:
    #!/usr/bin/env bash
    set -euo pipefail
    source "./lib/logging.sh"

    mkdir -p ./output/ucore

    read -rp "Hostname [localhost]: " UCORE_HOSTNAME
    [ -z "$UCORE_HOSTNAME" ] && UCORE_HOSTNAME="localhost"
    export UCORE_HOSTNAME

    read -rp "Keyboard layout [us]: " UCORE_KEYBOARD_LAYOUT
    [ -z "$UCORE_KEYBOARD_LAYOUT" ] && UCORE_KEYBOARD_LAYOUT="us"
    export UCORE_KEYBOARD_LAYOUT

    while true; do
        read -rp "CPU vendor [intel|*amd]: " UCORE_CPU_VENDOR
        [ -z "$UCORE_CPU_VENDOR" ] && UCORE_CPU_VENDOR="amd"

        case "$UCORE_CPU_VENDOR" in
            intel|amd)
                break
                ;;
        esac
    done
    export UCORE_CPU_VENDOR

    while true; do
        read -rp "NVIDIA [yN]: " is_nvidia
        case "$is_nvidia" in
            y|Y)
                DLTCORE_TAG='latest-nvidia'
                break
                ;;
            n|N|'')
                DLTCORE_TAG='latest'
                break
                ;;
        esac
    done
    export DLTCORE_TAG

    while true; do
        read -rsp "Password: " password; echo
        read -rsp "Confirm password: " password_confirm; echo
        if [ "$password" = "$password_confirm" ]; then
            break
        else
            warn "Passwords do not match."
        fi
    done

    export UCORE_PASSWORD_HASH="$(
        printf '%s' "$password" |
        podman run --interactive --rm quay.io/coreos/mkpasswd \
            --method=yescrypt --stdin
    )"
    printf '🗝️ Password hash set.\n'

    if [ -r "$UCORE_SSH_AUTHORIZED_KEY_PATH" ]; then
        export UCORE_SSH_AUTHORIZED_KEY="$(cat "$UCORE_SSH_AUTHORIZED_KEY_PATH")"
        printf '🔑 %s added to authorized keys.\n' "$UCORE_SSH_AUTHORIZED_KEY_PATH"
    else
        warn "No authorized SSH was key added: $UCORE_SSH_AUTHORIZED_KEY_PATH not readable."
    fi

    cat ucore/config.bu.tmpl | envsubst > ./output/ucore/config.bu
    printf '🎆 Butane config file rendered.\n'

_render_ignition:
    #!/usr/bin/env bash
    set -euo pipefail

    podman run --interactive --rm quay.io/coreos/butane:release \
       --pretty --strict < ./output/ucore/config.bu > ./output/ucore/config.ign
    printf '🔥 Ignition config file rendered.\n'

_serve_ignition:
    #!/usr/bin/env bash
    set -euo pipefail

    lan_ip=$(ip -o -4 route get 1.1.1.1 | awk '{print $7; exit}')
    cd ./output/ucore && python -m http.server -b $lan_ip 8000

ignite: _render_butane _render_ignition _serve_ignition
