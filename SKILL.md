---
name: claude-ssh-skill
description: This skill teach your Claude-code to execute command through ssh
---

**Introduction:**
- Use this skill when the user ask you to execute commands on the remote host.
- The user should explicitly provide you the remote servers you should connect to.

**Instruction:**
- Use the scripts under 'scipts/'
    - Read the scripts to understand what they do
- Make sure remote servers are configured under 'servers/.env'
    - If the servers are not found in 'servers/.env', check whether they're configured in the local ssh config files.

**Common Usage Example:**
- Example .env:
    - exp_server:admin:127.0.0.1:exp_pwd:22
- Basic Linux-based commands, for example:
    - ./auto_ssh_sshpass.sh exp_server 'ls -la /path/to/dirs'
    - ./auto_ssh_sshpass.sh exp_server 'cat /path/to/files'
    - ./auto_ssh_sshpass.sh exp_server 'cp a_file b_file'
- If you need root privilege for some commands, try to pipe the password.
    - ./auto_ssh_sshpass.sh exp_server 'echo exp_pwd | sudo -S <command>'
- If you want to transfer files between, use auto_scp_sshpass.sh
    - ./auto_scp_sshpass.sh exp_server source/file/path destination/file/path


- In the case where servers are configured in the local ssh config files, instead of using the scripts, use ssh/scp directly.
- Example .ssh/config:
    - Host remote_host
        - HostName 1.2.3.4
        - User user
        - IdentityFile /path/to/keys
- Ex:
    - ssh remote_host '<command>'
    
**Others:**
- The local README.md under the same directory is for Github and Human Readers, you can ignore it.