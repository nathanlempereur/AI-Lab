#!/bin/bash


if [[ "${EUID}" -ne 0 ]]; then
    log_error "Ce script doit être exécuté en tant que root (ex: sudo ./install-client-cli.sh)."
    exit 1
fi

rm -f /usr/local/bin/ai
rm -rf ~/.config/ai-cli/config
rm -rf ~/.local/share/ai-cli/ai-cli.log

rm -rf /home/*/.config/ai-cli/config
rm -rf /home/*/.local/share/ai-cli/ai-cli.log