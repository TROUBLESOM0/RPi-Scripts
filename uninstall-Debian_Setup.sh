#!/bin/bash
#
#
### VARIABLES ###
#################
userHome=$(eval echo "~$SUDO_USER")
docksc="$userHome/docker_sc"
scriptsFile=""$userHome/scripts/uninstall-scripts_list.sh""
#
################
## RM_SCRIPTS ##
################
rm_Scripts () {
echo ""
read -r -p "Remove Custom Scripts ($scriptsFile)? [y/N]" key_input
#convert to lowercase
key_input="${key_input,,}"
if [[ "$key_input" == "y" || "$key_input" == "yes" ]]
then :
else return 0
fi

if [[ ! -d "$userHome/scripts" ]]
then echo "scripts directory doesn't exist"
return 1
fi

if [[ ! -f "$scriptsFile" ]]
then echo "$scriptsFile doesn't exist"
return 1
fi

bash "$scriptsFile"
}
#
#############
## RM_MOTD ##
#############
rm_MOTD () {
echo ""
read -r -p "Remove MOTD (90-script)? [y/N]" key_input
#convert to lowercase
key_input="${key_input,,}"
if [[ "$key_input" == "y" || "$key_input" == "yes" ]]
then :
else return 0
fi
if [[ -f /etc/update-motd.d/90-script ]]
then rm /etc/update-motd.d/90-script
else echo "90-script not found in /etc/update-motd.d"
fi
if [[ -f /etc/update-motd.d/90-script ]]
then echo "90-script failed to remove from /etc/update-motd.d"
else echo "90-script removed"
fi
}
#
#######################
## UNINSTALL_SSH-KEY ##
#######################
uninstall_SSH-KEY () {
echo -e "\n\n***** This next portion will remove ssh keys. (authorized_keys file in /.ssh ******"
echo "You will need to update '/etc/ssh/sshd_config'!! "
read -r -p "Remove ssh keys? [y/N]" key_input
#convert to lowercase
key_input="${key_input,,}"
if [[ "$key_input" == "y" || "$key_input" == "yes" ]]
then :
else return 0
fi

if [[ -d $userHome/.ssh ]]
then :
else echo ".ssh file not found in $userHome.  Nothing left to do here."
return 0
fi

if [[ -f $userHome/.ssh/authorized_keys ]]
then rm -f $userHome/.ssh/authorized_keys
else echo "authorized_keys file not found in $userHome/.ssh"
echo "No ssh files removed"
fi

if [[ ! -f $userHome/.ssh/authorized_keys ]]
then echo "SSH keys removed."
echo "Don't forget to adjust ssh config"
else echo "Failed to remove $userHome/.ssh/authorized_keys"
fi
}
#
############################
###   RM_PASSWORDLESS    ###
############################
rm_Passwordless () {
read -p "Do you want to remove sudo password access for a user? [y/N]" DelPWD_input
#convert to lowercase
DelPWD_input="${DelPWD_input,,}"
if [[ "$DelPWD_input" == "y" || "$DelPWD_input" == "yes" ]]
then read -p "Name of user to remove access:" DelUser
sudoersfile="/etc/sudoers.d/010_${DelUser//./_}-nopasswd"  #replace "." in username with "_"

  if [[ "$DelUser" == "root" ]]
  then echo "Can Not remove $DelUser (root)"
  return 1
  fi

  if [[ -f $sudoersfile ]]
  then echo "  Removing $sudoersfile"
  rm -f $sudoersfile
    if [[ -f $sudoersfile ]]
    then echo "Unable to remove $sudoersfile"
    else echo "  Access Removed for  $DelUser"
    fi
  else echo "ERROR: Couldn't find file for $DelUser ($sudoersfile)"
  return 1
  fi

else :
fi
}
#
########################
###   ASK_DELUSER    ###
########################
ask_DelUser () {
echo -e "\n\nList of current users"
ls /home
read -p "Do you want to remove a user? [y/N]" DelUser_input
#convert to lowercase
DelUser_input="${DelUser_input,,}"
if [[ "$DelUser_input" == "y" || "$DelUser_input" == "yes" ]]
then read -p "Name of user to remove:" DelUser
  if [[ "$DelUser" == "root" || "$DelUser" == "$SUDO_USER" ]]
  then echo "Can Not remove $DelUser (root or the user running this script)"
  else deluser --remove-home $DelUser
  fi
else :
fi
}
#
#####################
###   ASK_HOST    ###
#####################
ask_Host () {
echo -e "\n\nCurrent hostname: $HOSTNAME"
read -p "Do you want to change hostname of server? [y/N]" host_input
#convert to lowercase
host_input="${host_input,,}"
if [[ "$host_input" == "y" || "$host_input" == "yes" ]]
then read -p "Enter new hostname:" NewHost
hostnamectl set-hostname "$NewHost"
echo "Hostname set to - $HOSTNAME"
else
echo "Keeping current hostname: $HOSTNAME"
fi
}
#
######################
## UNINSTALL_DOCKER ##
######################
uninstall_Docker () {
read -p "Do you want to remove docker? [y/N]" Docker_input
#convert to lowercase
Docker_input="${Docker_input,,}"
if [[ "$Docker_input" == "y" || "$Docker_input" == "yes" ]]
then echo -e "\n\nUninstalling docker..."
else return 0
fi
#echo "Trying something ..."
pkgs=$(dpkg -l | awk '/^ii/ { sub(/:.*/,"",$2) } /^ii/ && $2 ~ /^(docker-ce|docker-ce-cli|containerd\.io|docker-buildx-plugin|docker-compose-plugin|docker-ce-rootless-extras|docker\.io|docker-compose|docker-compose-v2)$/ {print $2}')
if [[ -z "$pkgs" ]]
then
sudo rm /etc/apt/sources.list.d/docker.list
sudo rm /etc/apt/keyrings/docker*
sudo apt remove docker-ce docker-ce-cli containerd.io docker-compose-plugin docker-ce-rootless-extras docker-buildx-plugin -y &>/dev/null
sudo rm -rf /var/lib/docker
sudo apt autoremove -y
sudo rm -r /etc/containerd
sudo rm -r /opt/containerd
sudo rm -rf $docksc
else echo "Removing: ${pkgs//$'\n'/ }"
  if ! apt remove -y $pkgs
  then echo -e "${Error}ERROR: apt could not remove: $pkgs. Nothing else was changed. ${Off}"
  return 1
  fi
fi
}
#
#####################
###   ASK_START   ###
#####################
ask_Start () {
while true
do
read -r -p "Do you want to continue with the uninstall of the Debian_Setup script? [Y/n]" ask_start_input
case $ask_start_input in
[yY][eE][sS]|[yY])
echo "Starting script..."
break
;;
[nN][oO]|[nN])
echo "Cancelled"
exit 0
;;
*)
echo "Must enter [Y/n]"
;;
esac
done
}
#
############################
#      Initial Checks      #
############################
# Check script is running with sudo
if [[ $( whoami ) != "root" ]]
then echo -e "${Error}ERROR:  Must be run with sudo. ${Off}"
exit 1
fi
# Check user is NOT root or empty
if [[ "$userHome" == "/root" || -z "${SUDO_USER:-}" || "${SUDO_USER}" == "root" ]]
then echo -e "${Error}ERROR:  Must be run as a user other than root. ${Off}"
exit 1
fi
#
#############################################
#              Begin Script                 #
#############################################
echo "This will:"
echo "1. Remove docker and the 'docker_sc' folder."
echo "   - will also run 'autoremove'"
echo "2. Change the hostname."
echo "3. Delete a user."
echo "4. Remove passwordless sudo access"
echo "5. Delete ssh-keys (**** External Work Required ****)."
echo "6. Delete custom MOTD (90-script)"
echo "7. Delete custom RPI-Scripts."
echo ""
echo "You should receive queries for every task"
echo ""

ask_Start
uninstall_Docker
ask_Host
ask_DelUser
rm_Passwordless
uninstall_SSH-KEY
rm_MOTD
rm_Scripts
exit 0
