#!/bin/bash

# --- Configuration ---
GITHUB_RAW_URL="https://raw.githubusercontent.com/Alirezaghassemi/iptable-cleaner/main/install.sh"

INSTALL_DIR="/opt/iptables-cleaner"
SCRIPT_PATH="$INSTALL_DIR/iptables-cleaner.sh"


if [[ "$(readlink -f "$0")" != "$SCRIPT_PATH" ]]; then

    if [[ $EUID -ne 0 ]]; then
        echo "Error: This script must be run as root to install."
        exit 1
    fi
    
    echo "Running in Install Mode..."

    mkdir -p "$INSTALL_DIR"

    echo "Downloading script from GitHub to $SCRIPT_PATH..."
    if command -v curl &> /dev/null; then
        curl -Ls "$GITHUB_RAW_URL" -o "$SCRIPT_PATH"
    elif command -v wget &> /dev/null; then
        wget -qO "$SCRIPT_PATH" "$GITHUB_RAW_URL"
    else
        echo "Error: curl or wget is required to download the script."
        exit 1
    fi

    if [ ! -s "$SCRIPT_PATH" ]; then
        echo "Error: Script download failed. Please check the URL in the script."
        exit 1
    fi
    echo "Script successfully downloaded to $SCRIPT_PATH."

    chmod +x "$SCRIPT_PATH"
    echo "Script made executable."

    CRON_COMMAND="* * * * * root $SCRIPT_PATH"
    CRON_COMMENT="# Iptables Cleaner Job (abuse-defender)"

    (crontab -l 2>/dev/null | grep -v -F "$SCRIPT_PATH") | crontab -
    
    (crontab -l 2>/dev/null; echo "$CRON_COMMENT"; echo "$CRON_COMMAND") | crontab -
    
    echo "Cron job successfully added to run every minute."
    echo "-------------------------------------"
    echo "Installation completed successfully!"
    echo "-------------------------------------"
    
    exit 0
fi

CHANGES_MADE=0

while iptables -C OUTPUT -p tcp -j ACCEPT >/dev/null 2>&1; do
    CHANGES_MADE=1
    iptables -D OUTPUT -p tcp -j ACCEPT
done

while iptables -C OUTPUT -p udp -j ACCEPT >/dev/null 2>&1; do
    CHANGES_MADE=1
    iptables -D OUTPUT -p udp -j ACCEPT
done

if [ "$CHANGES_MADE" -eq 1 ]; then
    logger "Iptables Cleaner: Found and removed unnecessary ACCEPT rules."
    netfilter-persistent save >/dev/null 2>&1
fi

exit 0
