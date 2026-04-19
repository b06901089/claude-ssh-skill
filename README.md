# claude-ssh-skill

A [Claude Code](https://github.com/anthropics/claude-code) skill that enables Claude to execute commands and transfer files on remote servers over SSH. Give me a star 🌟 if you wish to support my work, thank you.

## Overview

This skill provides two shell scripts that Claude uses internally to interact with remote hosts:

| Script | Purpose |
|---|---|
| `scripts/auto_ssh_sshpass.sh` | Run commands on a remote server (or open an interactive session) |
| `scripts/auto_scp_sshpass.sh` | Transfer files between local and remote hosts |

Server credentials are stored in `servers/.env` and loaded automatically by both scripts.

## Prerequisites

Install `sshpass` on your local machine:

```bash
# macOS
brew install sshpass

# Debian / Ubuntu
sudo apt-get install sshpass
```

## Usage

Clone this repo:

```bash
cd ~/.claude/skills/
git clone https://github.com/b06901089/claude-ssh-skill.git
```

## Setup

### Option 1 — Password-based authentication (`.env`)

Add your servers to `servers/.env`. The format is:

```
abbr:username:host:password:port
```

| Field | Description |
|---|---|
| `abbr` | Short name used to reference the server |
| `username` | SSH login user |
| `host` | IP address or hostname |
| `password` | SSH password |
| `port` | SSH port (usually `22`) |

Example:

```
# servers/.env
my_server:admin:192.168.1.100:s3cr3t:22
prod:deploy:10.0.0.50:Pa$$word:2222
```

### Option 2 — Key-based authentication (`~/.ssh/config`)

If your server is already configured in your local SSH config, no `.env` entry is needed. Claude will use `ssh`/`scp` directly.

Example `~/.ssh/config` entry:

```
Host my_server
    HostName 10.0.0.50
    User deploy
    IdentityFile ~/.ssh/id_ed25519
```

## Project Structure

```
claude-ssh-skill/
├── SKILL.md                  # Claude skill definition (read by Claude Code)
├── README.md                 # This file
├── .gitignore
├── scripts/
│   ├── auto_ssh_sshpass.sh   # SSH execution script
│   └── auto_scp_sshpass.sh   # SCP file transfer script
└── servers/
    ├── .env                  # Server credentials (gitignored)
    └── servers.md            # .env format reference
```