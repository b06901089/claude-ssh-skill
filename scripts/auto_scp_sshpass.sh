#!/usr/bin/env bash

# SCP Auto-transfer with sshpass - Multi-Server Support
# Usage:
#   ./auto_scp_sshpass.sh [server_name] [source] [destination]
#   ./auto_scp_sshpass.sh -l (list available servers)
#   ./auto_scp_sshpass.sh -h (show help)
#
# Note: Install sshpass first:
#   brew install hudochenkov/sshpass/sshpass (macOS)
#   apt-get install sshpass (Linux)
#
# Examples:
#   Upload:   ./auto_scp_sshpass.sh 144 /local/file.txt /remote/path/
#   Download: ./auto_scp_sshpass.sh 144 /remote/file.txt /local/path/
#   Upload dir: ./auto_scp_sshpass.sh 144 /local/dir/ /remote/path/

# 1) This script does not consider RSA fingerprints for the first-time login.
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
    echo "Usage: $0 [server_name] [source] [destination]"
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
    echo "Transfer Modes:"
    echo "  Upload file:      $0 srv /local/file.txt /remote/path/"
    echo "  Download file:    $0 srv /remote/file.txt /local/path/"
    echo "  Upload directory: $0 srv /local/dir/ /remote/path/"
    echo "  Download dir:     $0 srv /remote/dir/ /local/path/"
    echo ""
    echo "Notes:"
    echo "  - Use absolute or relative paths"
    echo "  - For directories, add -r flag will be added automatically"
    echo "  - Remote paths are prefixed with username@host:"
    echo "  - To specify remote path: just use the path (e.g., /home/user/file.txt)"
    echo "  - To specify local path: use local path (e.g., ./file.txt or /tmp/file.txt)"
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

# Function to determine if path is remote (starts with / or ~)
is_remote_path() {
    local path="$1"
    # If path starts with / or ~, it's likely a remote path
    # If it contains :, it's already formatted as remote
    if [[ "$path" =~ ^/ ]] || [[ "$path" =~ ^~ ]]; then
        return 0
    fi
    return 1
}

# Function to perform SCP transfer
scp_transfer() {
    local server_name=$1
    local source=$2
    local destination=$3

    # Validate arguments
    if [ -z "$server_name" ] || [ -z "$source" ] || [ -z "$destination" ]; then
        echo "Error: Missing required arguments!"
        echo ""
        show_usage
        exit 1
    fi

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

    # Determine transfer direction and format paths
    local scp_source=""
    local scp_dest=""
    local direction=""

    # Check if source is local (exists locally) or remote
    if [ -e "$source" ]; then
        # Upload: local -> remote
        direction="upload"
        scp_source="$source"
        scp_dest="$SSH_USER@$SSH_HOST:$destination"
        echo "Uploading to $server_name ($SSH_USER@$SSH_HOST:$SSH_PORT)..."
    else
        # Download: remote -> local
        direction="download"
        scp_source="$SSH_USER@$SSH_HOST:$source"
        scp_dest="$destination"
        echo "Downloading from $server_name ($SSH_USER@$SSH_HOST:$SSH_PORT)..."
    fi

    # Check if source is a directory (for upload) or assume directory for download with trailing /
    local scp_flags="-P $SSH_PORT -o StrictHostKeyChecking=no"
    if [ "$direction" = "upload" ] && [ -d "$source" ]; then
        scp_flags="$scp_flags -r"
        echo "Mode: Directory upload"
    elif [ "$direction" = "download" ] && [[ "$source" == */ ]]; then
        scp_flags="$scp_flags -r"
        echo "Mode: Directory download"
    else
        echo "Mode: File transfer"
    fi

    echo "Source: $scp_source"
    echo "Destination: $scp_dest"
    echo "---"

    # Execute SCP command
    sshpass -p "$SSH_PASS" scp $scp_flags "$scp_source" "$scp_dest"

    # Check transfer status
    if [ $? -eq 0 ]; then
        echo "---"
        echo "Transfer completed successfully!"
    else
        echo "---"
        echo "Error: Transfer failed!"
        exit 1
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
        scp_transfer "$1" "$2" "$3"
        ;;
esac
