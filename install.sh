#!/bin/bash

# V2
GITHUB_RAW_URL="https://raw.githubusercontent.com/Alirezaghassemi/iptable-cleaner/main/install.sh"

INSTALL_DIR="/opt/iptables-cleaner"
SCRIPT_PATH="$INSTALL_DIR/iptables-cleaner.sh"

IPTABLES_CMD="/sbin/iptables"
NETFILTER_CMD="/usr/sbin/netfilter-persistent"
LOGGER_CMD="/usr/bin/logger"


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
    echo "Script successfully downloaded and created at $SCRIPT_PATH."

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



$LOGGER_CMD "Iptables Cleaner: Script started."
CHANGES_MADE=0

if $IPTABLES_CMD -C OUTPUT -p tcp -j ACCEPT >/dev/null 2>&1; then
    $LOGGER_CMD "Iptables Cleaner: Found broad TCP ACCEPT rule. Removing all instances..."
    while $IPTABLES_CMD -C OUTPUT -p tcp -j ACCEPT >/dev/null 2>&1; do
        $IPTABLES_CMD -D OUTPUT -p tcp -j ACCEPT
        CHANGES_MADE=1
    done
fi

if $IPTABLES_CMD -C OUTPUT -p udp -j ACCEPT >/dev/null 2>&1; then
    $LOGGER_CMD "Iptables Cleaner: Found broad UDP ACCEPT rule. Removing all instances..."
    while $IPTABLES_CMD -C OUTPUT -p udp -j ACCEPT >/dev/null 2>&1; do
        $IPTABLES_CMD -D OUTPUT -p udp -j ACCEPT
        CHANGES_MADE=1
    done
fi

if [ "$CHANGES_MADE" -eq 1 ]; then
    $LOGGER_CMD "Iptables Cleaner: Unnecessary rules removed. Saving changes now."
    $NETFILTER_CMD save >/dev/null 2>&1
else
    $LOGGER_CMD "Iptables Cleaner: No unnecessary rules found. No action taken."
fi

exit 0
