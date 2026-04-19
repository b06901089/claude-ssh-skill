#!/usr/bin/env bash

# SSH Auto-login with sshpass - Multi-Server Support
# Usage:
#   ./auto_ssh_sshpass.sh [server_name]
#   ./auto_ssh_sshpass.sh [server_name] "command"
#   ./auto_ssh_sshpass.sh -l (list available servers)
#   ./auto_ssh_sshpass.sh -h (show help)
#
# Note: Install sshpass first: 
#   brew install hudochenkov/sshpass/sshpass (macOS)
#   apt-get install sshpass (Linux)

# 1) This script does not consider RSA fingerprints for the first-time login or other reasons.
# 2) To add more servers:
#   a) Edit the servers/.env file and add your server in format: abbr:username:server:password:port
#   b) The script will automatically load all servers from the .env file.

# Get the directory where the script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../servers/.env"

# Function to get server config from .env file
get_server_config() {
    local server_name="$1"

    if [ ! -f "$ENV_FILE" ]; then
        echo "Error: .env file not found at $ENV_FILE" >&2
        return 1
    fi

    # Read .env file and find matching server
    while IFS=':' read -r abbr username server password port || [ -n "$abbr" ]; do
        # Skip empty lines and comments
        [[ -z "$abbr" || "$abbr" =~ ^[[:space:]]*# ]] && continue

        # Check if this is the server we're looking for
        if [ "$abbr" = "$server_name" ]; then
            echo "$username:$server:$password:$port"
            return 0
        fi
    done < "$ENV_FILE"

    # Server not found
    return 1
}

# Function to get all server names from .env file
get_all_servers() {
    if [ ! -f "$ENV_FILE" ]; then
        echo "Error: .env file not found at $ENV_FILE" >&2
        return 1
    fi

    local servers=""
    while IFS=':' read -r abbr username server password port || [ -n "$abbr" ]; do
        # Skip empty lines and comments
        [[ -z "$abbr" || "$abbr" =~ ^[[:space:]]*# ]] && continue

        servers="$servers $abbr"
    done < "$ENV_FILE"

    echo "$servers"
}

# Function to display usage
show_usage() {
    echo "Usage: $0 [server_name] [command]"
    echo ""
    echo "Available servers:"
    for server in $(get_all_servers); do
        config=$(get_server_config "$server")
        IFS=':' read -r user host pass port <<< "$config"
        echo "  - $server: $user@$host:$port"
    done
    echo ""
    echo "Options:"
    echo "  -l, --list    List all available servers"
    echo "  -h, --help    Show this help message"
    echo ""
    echo "Example Usages:"
    echo "  $0 srv                     Connect to remote server (interactive session)"
    echo "  $0 srv 'ls -la'            Execute 'ls -la' on remote server"
    echo "  $0 srv 'cat /etc/hostname' Read file on remote server"
}

# Function to list servers
list_servers() {
    echo "Available servers:"
    echo "================="
    for server in $(get_all_servers); do
        config=$(get_server_config "$server")
        IFS=':' read -r user host pass port <<< "$config"
        echo "Server: $server"
        echo "  User: $user"
        echo "  Host: $host"
        echo "  Port: $port"
        echo ""
    done
}

# Function to connect to server
connect_to_server() {
    local server_name=$1
    local remote_command=$2

    # Get server configuration
    local config=$(get_server_config "$server_name")

    # Check if server exists
    if [ -z "$config" ]; then
        echo "Error: Server '$server_name' not found!"
        echo ""
        show_usage
        exit 1
    fi

    # Parse server configuration
    IFS=':' read -r SSH_USER SSH_HOST SSH_PASS SSH_PORT <<< "$config"

    if [ -z "$remote_command" ]; then
        # Interactive session
        echo "Connecting to $server_name ($SSH_USER@$SSH_HOST:$SSH_PORT)..."
        sshpass -p "$SSH_PASS" ssh -p "$SSH_PORT" -o StrictHostKeyChecking=no "$SSH_USER@$SSH_HOST"

        # Check connection status
        if [ $? -eq 0 ]; then
            echo "Disconnected from $server_name"
        else
            echo "Error: Failed to connect to $server_name"
            exit 1
        fi
    else
        # Execute remote command
        echo "Executing command on $server_name ($SSH_USER@$SSH_HOST:$SSH_PORT)..."
        echo "Command: $remote_command"
        echo "---"
        sshpass -p "$SSH_PASS" ssh -p "$SSH_PORT" -o StrictHostKeyChecking=no "$SSH_USER@$SSH_HOST" "$remote_command"

        # Check execution status
        if [ $? -eq 0 ]; then
            echo "---"
            echo "Command executed successfully on $server_name"
        else
            echo "---"
            echo "Error: Failed to execute command on $server_name"
            exit 1
        fi
    fi
}

# Parse command line arguments
case "$1" in
    -l|--list)
        list_servers
        exit 0
        ;;
    -h|--help|"")
        show_usage
        exit 0
        ;;
    *)
        connect_to_server "$1" "$2"
        ;;
esac