#!/bin/bash
### Simple configuration for sshd_config
### You should already have keypairs created and stored
### ref. setupNewDebian.sh on Github
#
### Get full sshd config with " sudo sshd -T
### Test syntax with " sudo sshd -t
#
#
# Check script is running as root
if [[ $( whoami ) != "root" ]]
then echo -e "ERROR: Must be run as sudo or root"
exit 1
fi
# Is an SSH service registered?
SERVICE_CHECK=$(systemctl list-unit-files | grep -i ssh | grep enabled)

# Is anything listening on Port 22?
PORT_CHECK=$(ss -tlnp | grep :22)

# Is the 'sshd' command available?
COMMAND_CHECK=$(command -v sshd)

if [ -n "$COMMAND_CHECK" ] || [ -n "$PORT_CHECK" ]; then
    echo "An SSH server is detected."
    [ -n "$COMMAND_CHECK" ] && echo "   - Location: $COMMAND_CHECK"
    [ -n "$PORT_CHECK" ] && echo "   - Listening on Port 22"
else
    echo "No SSH server detected."
    exit 0
fi

# Get just the version number
### Checking version for MFA challenge option to use
SSH_VERSION=$(ssh -V 2>&1 | sed -n 's/.*OpenSSH_\([0-9][0-9.]*\).*/\1/p')
MIN_VERSION="8.7"
HIGHEST=$(printf '%s\n%s\n' "$MIN_VERSION" "$SSH_VERSION" | sort -V | tail -n1)
if [[ -z "$SSH_VERSION" ]]; then
  echo "Error: Could not determine OpenSSH version." >&2
  exit 1
fi
if [[ "$HIGHEST" == "$RAW_VERSION" ]]
then CHALLENGE_OPTION="KbdInteractiveAuthentication no"
else CHALLENGE_OPTION="ChallengeResponseAuthentication no"
fi


SSH_FILE=/etc/ssh/sshd_config
CUSTOM_SSH_FILE="/etc/ssh/sshd_config.d/010-$SUDO_USER.conf"
echo "You better have already created your keypairs !!!"
echo -e "**** Cause you about to \e[4mremove password login\e[0m"
echo
echo "Do you want to append the following to sshd_config :"
echo "----------------------------------------------"
echo "Subsystem sftp /usr/lib/openssh/sftp-server"
echo "AcceptEnv LANG LC_*"
echo "AllowAgentForwarding no"
echo "AllowTcpForwarding no"
echo "PrintMotd no"
echo "X11Forwarding no"
echo "$CHALLENGE_OPTION"
echo "PermitRootLogin no"
echo "PasswordAuthentication no"
echo "PermitEmptyPasswords no"
echo "UsePAM no"
echo "AuthenticationMethods publickey"
echo "AllowUsers [USERNAME]"
echo "----------------------------------------------"
echo
echo " Remember, you're about to remove password authentication!!!"
read -p "Do you want to continue? [y/N] " ask_input

if [[ "$ask_input" == [nN] ]]; then
    echo "Ending."
    exit 0
else
    echo "Checking presence of sshd_config"
fi

if [ -f $SSH_FILE ]
then echo "Making backup $SSH_FILE.default"
cp $SSH_FILE $SSH_FILE.default
else
echo "Unable to locate sshd_config. Exiting"
exit 1
fi

read -p "Type username to use for authentication with sshd:" ask_user

# There can be only one Subsystem configuration
# This should search for a configuration of 'Subsystem sftp' and replace or add
if grep -q "^Subsystem sftp" /etc/ssh/sshd_config
then sed -i 's|^Subsystem sftp.*|Subsystem sftp internal-sftp|' /etc/ssh/sshd_config
else echo "Subsystem sftp internal-sftp" >> /etc/ssh/sshd_config
fi

CUSTOM_SSH_FILE="/etc/ssh/sshd_config.d/010-$ask_user.conf"
if [ -f $CUSTOM_SSH_FILE ]
then echo "Making backup $CUSTOM_SSH_FILE.backup"
cp $CUSTOM_SSH_FILE $CUSTOM_SSH_FILE.backup
else
echo "No $CUSTOM_SSH_FILE to backup"
fi

cat <<- EOF >> $CUSTOM_SSH_FILE

# added by $ask_user
AcceptEnv LANG LC_*
AllowAgentForwarding no
AllowTcpForwarding no
PrintMotd no
X11Forwarding no
$CHALLENGE_OPTION
PermitRootLogin no
PasswordAuthentication no
PermitEmptyPasswords no
UsePAM no
AuthenticationMethods publickey
AllowUsers $ask_user
EOF

echo -e "Output of new file displayed below: \n"
echo "<---------------------------------------------------------------------->"
cat $CUSTOM_SSH_FILE
echo "<---------------------------------------------------------------------->"
echo -e "\nIf you are happy with output, You just need to:"
echo " 1) Again, make sure keypairs are complete and in right places w/ correct permissions."
echo " 2) Restart sshd daemon with ' sudo systemctl restart sshd ' "
echo "The ssh keys may have been made with 'Debian_Setup.sh'. Reference that at:  https://github.com/TROUBLESOM0/RPi-Scripts "
exit 0
