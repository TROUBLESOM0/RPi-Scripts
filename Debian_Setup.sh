#!/bin/bash
#
#   Interactive setup script for Debian systems (specifically Raspberry Pi).
#   *** WILL NOT RUN FROM /scripts FOLDER ***
#   - Create Users 
#   - Give sudo access
#   - Update the hostname
#   - Generate SSH keys
#   - Install helper scripts
#   - Install Docker (with ARMv6 detection and an option to install docker.io via apt)
#   - Configure a physical power button
#   Each setting provides an option to skip if desired.

##################
# variables
Error='\033[1;31m'
Off='\033[0m'
bkupDate=$(date "+%m-%d-%Y_%H-%M")
userHome=$(eval echo "~$SUDO_USER")
docksc="$userHome/docker_sc"
sshkey_generated=0
os_version=""
RPI_SCRIPTS_URL="https://raw.githubusercontent.com/TROUBLESOM0/RPi-Scripts/refs/heads/Scripts/Scripts_Install.sh"
PWRBUTTON_FILE="/etc/modules-load.d/usb-gadget.conf"
PWRBUTTON_MOTD="/etc/update_motd.d/20-rpi-usb-gadget"
_bcmd="/boot/cmdline.txt"
new_bcmd="/boot/firmware/cmdline.txt"
_bcmdbk="$userHome/cmdline.txt.$bkupDate.bkup"
_bcfg="/boot/config.txt"
new_bcfg="/boot/firmware/config.txt"
_bcfgbk="$userHome/config.txt.$bkupDate.bkup"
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
######################
###   ASK_END    ###
######################
ask_END () {
echo -e "\n\n*** Don't forget to move the private ssh key off this machine if it was set up ***"

case "$sshkey_generated" in
  1) key_file="/home/$key_User/$HOSTNAME.pem" ;;
  2) key_file="/home/$key_User/$pub.pem" ;;
  *) key_file="" ;;
esac

if [[ -n "$key_file" && -f "$key_file" ]]
then cat "$key_file"
echo ""
echo "--- this is end of private key ---"
echo "Once moved off of server, and tested working, you should delete it from this server"
echo "permissions should be set to rw by owner"
echo "***"
echo "FOR SECURITY SETTINGS SEE SSHD_CONFIG IN /etc/ssh/"
echo "To list all ssh settings run ' sudo sshd -T ' "
echo "See sshd_simple_conf.sh"
echo "***"
else :
fi

}
#
###########################
###   ASK_POWERBUTTON   ###
###########################
ask_PowerButton () {
echo -e "\nIf this device is a raspberry pi that has a physical button installed,"
read -p "Do you want to configure PowerKey Off? [y/n]" pwr_input
pwr_input="${pwr_input,,}"
if [[ "$pwr_input" == "y" || "$pwr_input" == "yes" ]]
then :
else return 0
fi

config_file="/boot/firmware/config.txt"
[[ -f "$config_file" ]] || config_file="/boot/config.txt"
if [[ -f $config_file ]]
then echo "  Checking config.txt"
  if ! grep -Eq '^[[:space:]]*dtoverlay=gpio-shutdown([[:space:],#]|$)' "$config_file"
  then cat <<'EOF' >> "$config_file"

# Enable Power Button between pins 5 | 6
dtoverlay=gpio-shutdown
EOF
  fi
else
  echo "Config file not found: $config_file"
fi

if [[ -f "/etc/systemd/logind.conf" ]]
then echo "  Verified config file exists for power-button."
else echo "  Unable to determine /etc/systemd/logind.conf exists."
return 0
fi

if ! systemd-analyze cat-config systemd/logind.conf | grep -P '(?<!\S)HandlePowerKey=poweroff(?!\S)' >/dev/null
then
printf '
HandlePowerKey=poweroff
PowerKeyIgnoreInhibited=yes
' >> /etc/systemd/logind.conf
echo -e "  Power key configured.\n"
else systemd-analyze cat-config systemd/logind.conf | grep -P '(?<!\S)HandlePowerKey=poweroff(?!\S)'
echo -e "  Power key already configured.\n"
fi
}
#
######################
###   ASK_USB_NET  ###
######################
ask_USB_NET () {
echo ""
local CFG=0
local CMD=0

if [[ "$os_version" == "trixie(test)" ]]
then usb_gadget="new"
elif [[ "$os_version" == "buster" || "$os_version" == "bullseye" ]]
then usb_gadget="original"
elif [[ "$os_version" == "bookworm" ]]
then usb_gadget="firmware"
else echo "Skipping USB-RNDIS: Unable to determine version compatible with USB-RNDIS"
return 0
fi

case $usb_gadget in
  new)
    echo "This ($os_version) version requires 'rpi-usb-gadget' to be installed for USB -> Ethernet."
    echo "*** If enabled, It will no longer function as a usb host port!!! ***"
    read -p "Do you want to enable 'apt install rpi-usb-gadget' : " pwr_input
    pwr_input="${pwr_input,,}"
    if [[ "$pwr_input" == "y" || "$pwr_input" == "yes" ]]
    then echo "Installing rpi-usb-gadget"
    apt install rpi-usb-gadget -y
    return 0
    else echo "Canceled rpi-usb-gadget install"
    return 0
    fi
    ;;
  original)
    _bcmd="/boot/cmdline.txt"
    _bcfg="/boot/config.txt"
    ;;
  firmware)
    _bcmd="/boot/firmware/cmdline.txt"
    _bcfg="/boot/firmware/config.txt"
    ;;
  "" | "null" | *)
    echo "empty/unreadable/incompatible/malformed value for os_version"
    return 1
    ;;    
esac

read -p "Do you want to enable 'USB -> Ethernet' : " pwr_input
pwr_input="${pwr_input,,}"
if [[ "$pwr_input" == "y" || "$pwr_input" == "yes" ]]
then :
else return 0
fi

echo -e "\n Making backup of $_bcfg"
if [[ -f $_bcfg ]]
then cp $_bcfg $_bcfgbk
else echo -e "${Error}Error:  $_bcfg doesn't exist. No change ${Off}"
return 1
fi
    
if grep -qE '^[[:space:]]*dtoverlay=dwc2([,[:space:]]|$)' $_bcfg
then echo "Already added in config.txt."
CFG=1
fi
      
echo -e "\n Making backup of $_bcmd"
if [[ -f $_bcmd ]]
then cp $_bcmd $_bcmdbk
else echo "$_bcmd doesn't exist. No change"
return 1
fi

if ! grep -q '\brootwait\b' $_bcmd
then echo -e "${Error}Error: 'rootwait' missing in $_bcmd. No change ${Off}"
return 1
fi

if grep -q 'modules-load=dwc2,g_ether' $_bcmd
then echo "Already added in cmdline.txt."
CMD=1
fi

#updating /boot/config.txt
if [[ $CFG -eq 1 ]]
then :
else
echo -e "\n Appending dtoverlay=dwc2 to end of $_bcfg"
[[ -n "$(tail -c1 $_bcfg)" ]] && echo >> $_bcfg  #goto lastline
echo "dtoverlay=dwc2" >> $_bcfg
echo "$_bcfg updated"
fi

#updating /boot/cmdline.txt
if [[ $CMD -eq 1 ]]
then :
else
echo -e "\n Adding 'modules-load=dwc2,g_ether' after 'rootwait' in $_bcmd"
sed -i 's/\brootwait\b/& modules-load=dwc2,g_ether/' $_bcmd
echo "New $_bcmd:"
cat $_bcmd
echo ""
echo "$_bcmd updated"
fi
}
#
#######################
###   ASK_DOCKER    ###
#######################
ask_docker () {
echo ""
read -p "Do you want to install docker? [y/n]" dock_input
#convert to lowercase
dock_input="${dock_input,,}"
if [[ "$dock_input" == "y" || "$dock_input" == "yes" ]]
then
  # ---- Check the system (architecture, 32/64-bit, RAM) ----
docker_issue=0
cpu_arch=$(uname -m)                      # kernel arch (armv6l = Pi Zero / Pi 1)
pkg_arch=$(dpkg --print-architecture)     # package arch (amd64, arm64, armhf, ...)
bits=$(getconf LONG_BIT)                  # 32 or 64
os_id=$(. /etc/os-release && echo "$ID")  # raspbian = 32-bit Raspberry Pi OS
mem_kb=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
mem_mb=$((mem_kb / 1024))
echo "Detected: $cpu_arch, $pkg_arch packages, ${bits}-bit, ${mem_mb} MB RAM"

  if [[ "$bits" == "32" ]]
  then echo -e "\n${Error}WARNING: This is a 32-bit system.${Off}"
  echo "Many container images are not published for 32-bit ARM/x86, so some will not run."
  echo "If the hardware supports it, a 64-bit OS is the better choice for Docker."
  docker_issue=1
  fi

  # A device with 1 GB of RAM or less
  if (( mem_kb <= 1048576 ))
  then echo -e "\n${Error}WARNING: Only ${mem_mb} MB of RAM (1 GB or less).${Off}"
  echo "Docker will run, but resource-intensive containers (databases, Java apps, etc.) may be slow,"
  echo "be killed when memory runs out, or make the whole system unresponsive."
  docker_issue=1
  fi

# Pick the install method. Official packages exist for amd64, arm64, armhf (ARMv7) and ppc64el.
# ARMv6 also reports "armhf", but the official armhf binaries do not run on it.
docker_method="official"

  if [[ "$cpu_arch" == "armv6l" ]]
  then docker_method="apt"
  docker_issue=1
  echo "ARMv6 detected: Docker does not provide packages for it."
  elif [[ "$pkg_arch" != "amd64" && "$pkg_arch" != "arm64" && "$pkg_arch" != "armhf" && "$pkg_arch" != "ppc64el" ]]
  then docker_method="apt"
  docker_issue=1
  echo "No official Docker packages for $pkg_arch."
  fi
  
  # Ask Docker's own repository whether it publishes this distro + release
  # (https://download.docker.com/linux/<distro>/dists/<release>/). If the site is
  # unreachable we cannot tell, so we keep the official method and let the fallback handle failures.
  if [[ "$docker_method" == "official" ]] && command -v curl >/dev/null 2>&1
  then codename=$(. /etc/os-release && echo "$VERSION_CODENAME")
  
    if curl -fsI -m 10 "https://download.docker.com/linux/$os_id/dists/$codename/Release" >/dev/null 2>&1
    then :
    elif curl -fsI -m 10 "https://download.docker.com/linux/" >/dev/null 2>&1
    then docker_method="apt"
    docker_issue=1
    echo -e "\nDocker does not publish packages for $os_id $codename."
    fi
    
  fi

  if [[ "$docker_method" == "official" && "$bits" == "32" && "$os_id" == "raspbian" ]]
  then echo -e "\nNote: Docker's packages for 32-bit Raspberry Pi OS end with Docker Engine v28; newer major versions will not be published for it."
  fi

  if [[ "$docker_issue" == "1" ]]
  then echo -e "\nPotential issues were found. To see which distributions and architectures Docker publishes packages for, visit:"
  echo "https://download.docker.com/linux/"
  echo ""
  echo "Install method that would be used: $docker_method (official = get.docker.com script, apt = docker.io from the Debian repositories)"
  read -p "Do you want to continue installing docker anyway? [y/N]" docker_continue
  docker_continue="${docker_continue,,}"
  
    if [[ "$docker_continue" != "y" && "$docker_continue" != "yes" ]]
    then echo "Skipping docker installation"
    return 0
    fi
    
  fi
  # ---- end of system checks ----

  if [[ "$docker_method" == "official" ]]
  then echo "Installing Docker Engine and Docker Compose with the official script (get.docker.com)"
  echo "installing apt-transport-https"
  apt update
  #apt upgrade -y
  apt install apt-transport-https -y
  dpkg -l | grep -qw apt-transport-https
  
    if [ $? -eq 0 ]
    then :
    else echo -e "\n+++${Error}ERROR${Off} apt-transport-https installation failed. Try installing manually with sudo apt install apt-transport-https\n"
    fi
    
  wget https://get.docker.com/ -O get-docker.sh
  bash get-docker.sh
  
    if ! command -v docker >/dev/null 2>&1
    then echo -e "\n${Error}ERROR${Off} Official Docker install did not complete. Falling back to docker.io from apt."
    echo "Supported platforms: https://download.docker.com/linux/"
    docker_method="apt"
    fi
    
  fi

  if [[ "$docker_method" == "apt" ]]
  then echo "Installing docker.io from apt"
  apt update
  apt install docker.io -y
  fi

  # ---- Docker Compose ----
  if ! command -v docker >/dev/null 2>&1
  then echo -e "\n${Error}ERROR: Docker was not installed. ${Off}"
  echo "Supported platforms: https://download.docker.com/linux/"
  return 1
  elif docker compose version >/dev/null 2>&1
  then echo "Docker Compose plugin installed: $(docker compose version)"
  else echo "Installing Docker Compose from apt"
  
    if apt-cache show docker-compose-v2 >/dev/null 2>&1
    then apt install docker-compose-v2 -y
    else apt install docker-compose -y
    fi
    
    if docker compose version >/dev/null 2>&1
    then echo "Docker Compose installed: $(docker compose version)"
    elif docker-compose version >/dev/null 2>&1
    then echo "Docker-Compose installed: $(docker-compose version)"
    echo "On this system use the command 'docker-compose' (with a hyphen)."
    else echo -e "\n${Error}ERROR: Docker Compose could not be installed. ${Off}"
    echo "Supported platforms: https://download.docker.com/linux/"
    fi
    
  fi
echo ""
read -p "Enter user to attach docker group:" dockGroup_input
id -u "$dockGroup_input" >/dev/null 2>&1 || { echo "User doesn't exist"; return 1; }
usermod -aG docker $dockGroup_input

  # Creating docker folder
  if [[ -d $docksc ]]
  then echo ""
  echo "Storing docker compose files in $docksc"
  chown -R "$dockGroup_input":"$dockGroup_input" $docksc
  else echo ""
  mkdir $docksc
  echo "Storing docker compose files in $docksc"
  chown -R "$dockGroup_input":"$dockGroup_input" $docksc
  fi

else :
fi
}
#
############################
###   ASK_RPI_SCRIPTS    ###
############################
ask_RPI_Scripts () {
echo ""
read -r -p "Do you want to install some basic scripts in $SUDO_USER home folder?" scripts_input
if [[ ${scripts_input,,} == "y" || ${scripts_input,,} == "yes" ]]
then 
  if wget -O Scripts_Install.sh "$RPI_SCRIPTS_URL"
  then bash Scripts_Install.sh
  else echo -e "${Error}ERROR:  Download failed. Scripts not installed. ${Off}"
  rm -f Scripts_Install.sh
  fi
else return 0
fi
}
#
#####################
###   ASK_SSHD    ###
#####################
ask_sshd () {
echo ""
read -p "Do you want to create a new ssh key? [y/n]" key_input
#convert to lowercase
key_input="${key_input,,}"
if [[ "$key_input" == "y" || "$key_input" == "yes" ]]
then
echo "What do you want to use for the name of private key?"
echo "1) hostname = $HOSTNAME"
pub=$(curl -s -m 10 ifconfig.me)
echo "2) ip address = $pub"
read -p "Type (1) or (2) :" host_Type
case $host_Type in
1)
ssh-keygen -t rsa -b 4096 -C none -f authorized_keys
mv authorized_keys $HOSTNAME.pem
mv authorized_keys.pub authorized_keys
chmod 600 $HOSTNAME.pem
chmod 600 authorized_keys
echo -e "\nPublic file changed to 'authorized_keys'"
sshkey_generated=1
;;
2)
ssh-keygen -t rsa -b 4096 -C none -f authorized_keys
mv authorized_keys $pub.pem
mv authorized_keys.pub authorized_keys
chmod 600 $pub.pem
chmod 600 authorized_keys
echo -e "\nPublic file changed to 'authorized_keys'"
sshkey_generated=2
;;
*)
echo "Must enter [1 or 2]"
exit 1
;;
esac

echo ""
echo "***************************************************"
echo ""
echo "    Configuring the user for the new key..."
echo "Name of User to use for key (must be one of below):"
ls /home
echo ""
echo "***************************************************"
read -p "YOU MUST ENTER NAME OF A CURRENT USER (SEE ABOVE ^): " key_User
echo "***************************************************"
echo ""
echo "***************************************************"

  if ! id -u "$key_User" >/dev/null 2>&1
  then echo "User $key_User doesn't exist"
  rm -f authorized_keys authorized_keys.pub "$HOSTNAME.pem" "$pub.pem"
  exit 1
  fi

  if [[ -d /home/$key_User/.ssh ]]
  then :
  else mkdir /home/$key_User/.ssh
  fi

  if [[ -s authorized_keys ]]
  then [[ -s /home/$key_User/.ssh/authorized_keys && -n "$(tail -c1 /home/$key_User/.ssh/authorized_keys)" ]] && echo >> /home/$key_User/.ssh/authorized_keys
  cat authorized_keys >> /home/$key_User/.ssh/authorized_keys

    if [[ -s /home/$key_User/.ssh/authorized_keys ]]
    then rm -f authorized_keys
    else echo "ERROR VERIFYING authorized_keys FILE IN USERS FOLDER"
    exit 1
    fi
  
  echo "public key added to .ssh folder for user: $key_User"
  chmod 600 /home/$key_User/.ssh/authorized_keys
  chmod 700 /home/$key_User/.ssh
  chown -R $key_User:$key_User /home/$key_User/.ssh
  echo "permissions set"
  echo "You need to move '$HOSTNAME.pem or $pub.pem' off of server---"
  echo "--- this is private key --- (copy it)"
  echo ""

    if [[ -f $HOSTNAME.pem ]]
    then cat $HOSTNAME.pem
    mv $HOSTNAME.pem /home/$key_User/$HOSTNAME.pem
    chown $key_User:$key_User /home/$key_User/$HOSTNAME.pem
    elif [[ -f $pub.pem ]]
    then cat $pub.pem
    mv $pub.pem /home/$key_User/$pub.pem
    chown $key_User:$key_User /home/$key_User/$pub.pem
    else echo -e "\nCan't find private key file...It should be here somewhere\n"
    fi

  echo ""
  echo "--- this is end of private key ---"
  echo -e "\nYour private key should be in home directory: /home/$key_User"
  echo "Once moved off of server, and tested working, you should delete it from this server"
  echo "permissions should be set to rw by owner"
  echo "***"
  echo "FOR BEST SECURITY CHANGE SSHD_CONFIG IN /etc/ssh/"
  echo "See sshd_simple_conf.sh"
  echo "***"

  else echo "Unable to locate authorized_keys file"
  exit 1
  fi

fi
}
#
#####################
###   ASK_HOST    ###
#####################
ask_Host () {
echo -e "\nCurrent hostname: $HOSTNAME"
read -p "Do you want to change hostname of server? [y/n]" host_input
#convert to lowercase
host_input="${host_input,,}"
if [[ "$host_input" == "y" || "$host_input" == "yes" ]]
then read -p "Enter new hostname:" NewHost

  if [[ ! "$NewHost" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]]
  then echo "Invalid hostname. Use letters, numbers and hyphens only (not at the start or end), max 63 characters."
  return 1
  fi

hostnamectl set-hostname "$NewHost"

  if grep -q '^127\.0\.1\.1' /etc/hosts  # Check for 127.0.1.1
  then sed -i "s/^127\.0\.1\.1.*/127.0.1.1\t$NewHost/" /etc/hosts
  else printf '127.0.1.1\t%s\n' "$NewHost" >> /etc/hosts  # Add 127.0.1.1 if missing
  fi
  
HOSTNAME=$(hostname)
echo "Hostname set to - $HOSTNAME"
else
echo "Keeping current hostname: $HOSTNAME"
fi
}
#
########################
###   ASK_DELUSER    ###
########################
ask_DelUser () {
echo -e "\nList of current users"
ls /home
read -p "Do you want to remove a user? [y/n]" DelUser_input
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
#############################
###   ASK_PASSWORDLESS    ###
#############################
ask_Passwordless () {
echo ""
read -p "Do you want to Add Passwordless Access to a user account? [y/n]" pwdless_input
#convert to lowercase
pwdless_input="${pwdless_input,,}"
if [[ "$pwdless_input" == "y" || "$pwdless_input" == "yes" ]]
then read -p "Name of user to give passwdless access: " PwdUser
  if id -u "$PwdUser" >/dev/null 2>&1
  then tmpfile=$(mktemp /tmp/Debian_Setup_sudoers-pwdless.XXXXX)
  echo "$PwdUser ALL=(ALL) NOPASSWD: ALL" > "$tmpfile"
    if visudo -cf "$tmpfile" >/dev/null
    then sudoersfile="/etc/sudoers.d/010_${PwdUser//./_}-nopasswd"  #replace "." in username with "_"
    install -m 0440 -o root -g root "$tmpfile" "$sudoersfile"
      if [[ -s $sudoersfile ]]
      then echo "  Added $PwdUser to 'sudoers.d'"
      else echo "Failed to create file in /etc/sudoers.d/"
      fi
    else echo  -e "${Error}ERROR:  Validation check failed in visudo. Nothing added to sudoers.d. ${Off}"
    fi
  rm -f "$tmpfile"
  else echo "User Doesn't Exist"
  fi
else :
fi
}
#
#####################
###   ASK_USER    ###
#####################
ask_User () {
echo "Current Users:"
ls /home
read -r -p "Do you want to create a new user? [y/N]" ask_user_input
ask_user_input="${ask_user_input,,}"
if [[ "$ask_user_input" == "y" || "$ask_user_input" == "yes" ]]
then read -p "Enter new user name:" NewUser
echo "Adding $NewUser"
adduser $NewUser
echo -e "\nGiving sudo permissions to $NewUser"
usermod -aG sudo $NewUser
echo "List of current users"
ls /home
else echo "No user created"
fi
}
#
##########################
#      ask_Check_OS      #
##########################
ask_Check_OS () {
if [[ -f /etc/os-release ]]
then :
else
echo "++Unable to get OS Version from os-release++"
echo -e "++Will continue but may have compatibility issues++\n"
fi

os_version=$(cat /etc/os-release | grep VERSION_CODENAME | cut -d '=' -f2)

if [[ $os_version = "buster" ]]
then echo -e "OS Version: Buster (compatible)\n"
elif [[ $os_version = "bullseye" ]]
then echo -e "OS Version: Bullseye (compatible)\n"
elif [[ $os_version = "bookworm" ]]
then echo -e "OS Version: Bookworm (compatible)\n"
elif [[ $os_version = "trixie" ]]
then echo -e "OS Version: Trixie (compatible)\n"
elif [[ $os_version = "" ]]
then echo "OS Version (not-found): $os_version (non-compatible)"
echo -e "Will continue installation, but may be issues\n"
else echo -e "OS Version: $os_version may not be compatible, but will continue installation\n"
fi
}
#
#####################
###   ASK_START   ###
#####################
ask_Start () {
while true
do
read -r -p "Start script to setup New Debian? [Y/n]" ask_start_input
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

# Prevent running inside scripts folder
blocked_dir=$(realpath -m "$userHome/scripts")
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
for check_dir in "$(pwd -P)" "$script_dir"
do
  if [[ "$check_dir" == "$blocked_dir" || "$check_dir" == "$blocked_dir"/* ]]
  then echo -e "${Error}ERROR:  Do not run this script from inside $blocked_dir (found: $check_dir). Move it elsewhere and run it again. ${Off}"
  exit 1
  fi
done
}
#
#############################################
#              Begin Script                 #
#############################################
#
echo "This will:"
echo "1. Create a new user, with sudo permission."
echo "--- option to delete existing user"
echo "--- option to add password-less access to sudo permissions"
echo "2. Change the hostname."
echo "3. Create ssh-keys (**** External Work Required ****)."
echo "4. Download & Install custom scripts."
echo "5. Install docker"
echo "6. Configure the physical power button GPIO."
echo "7. And Setup USB-RNDIS."
echo ""
echo "You should receive queries for every task"
echo ""
ask_Start
ask_Check_OS
ask_User
ask_Passwordless
ask_DelUser
ask_Host
ask_sshd
ask_RPI_Scripts
ask_docker
ask_USB_NET
ask_PowerButton
ask_END
echo "Setup Complete."

exit 0
