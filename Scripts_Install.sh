#!/bin/bash
#
# Command to download Raspberry Pi Scripts package
#
### Scripts to Install ###
# a-j  [NOTE: CAN'T USE "i"]
# when adding more, must update /COPY scripts/ function
# **** MOVED TO EXTERNAL SCRIPT (install-[num]-lists.sh) ****

#############################################
### sets sleep functions ###
s () { sleep .5; }
s1 () { sleep 1; }
s2 () { sleep 2; }
s3 () { sleep 3; }
s4 () { sleep 4; }
s5 () { sleep 5; }
#
#############################################
### variables for current date ###
currentDate=$(date "+%m-%d-%Y")
repeatDate=$(date "+%m-%d-%Y.%T")
#
#############################################
### variables for files/directories ###
Error='\033[1;31m'   # Bold red
Off='\033[0m'
dir=`pwd`
userHome=$(eval echo "~$SUDO_USER")
scripts=$userHome/scripts
bin=/bin/
baseLink="https://github.com/TROUBLESOM0/RPi-Scripts/archive/refs/heads/Scripts.zip"
gitDir="RPi-Scripts-Scripts"
scriptsDir="RPI-Scripts"
gitDL_ZIP="Scripts.zip"
DLscript="Scripts_Install.sh"
motd_file="90-script"
default_motd_File="/etc/pam.d/sshd"
# #FOR TESTING ONLY# baseLink=~/Public/Scripts.zip
#
#############################################
###            repeat characters          ###
# example: char_repeat 25 "-"
# repeats "-" 25 times
function char_repeat() {
count="$1"
char="$2"
for (( i=0; i < $count; ++i ))
do printf "$char"
done
echo
}
#
#############################################
###              delay dots               ###
function dot_delay() {
for (( i=0; i < 25; ++i ))
do printf "."
  sleep .1
done
echo
}
#
######################
#      CLEAN_UP      #
######################
clean_Up () {
scriptsOwn=$(stat -c %U $scripts)
echo -e "\nCleaning up and setting permissions"

if [ "$scriptsOwn" != "$SUDO_USER" ]
then echo "..changing $scripts ownership to $SUDO_USER..."
chown -R $SUDO_USER:$SUDO_USER $scripts
else :
fi

if [ -d $dir/$scriptsDir ]
then rm -rf $dir/$scriptsDir
fi
if [ -f $dir/$DLscript ]
then rm -f $dir/$DLscript
fi
}
#
###############################
###   REMOVE_DEFAULT_MOTD   ###
###############################
remove_Default_MOTD () {
DEFAULT_PATTERN='^[[:space:]]*session[[:space:]]+optional[[:space:]]+pam_motd\.so[[:space:]]+noupdate([[:space:]]*#.*)?$'

if [[ ! -f "$default_motd_File" ]]
then echo -e "${Error}ERROR:  unable to find $default_motd. ${Off}"
return 0
fi

if ! grep -Eq "$DEFAULT_PATTERN" "$default_motd_File"
then echo -e "${Error}ERROR:  No active 'session optional pam_motd.so noupdate' line found in $default_motd_File. ${Off}"
echo -e "${Error}           It may already be commented out or absent. ${Off}"
return 0
fi

echo "Found default MOTD line:"
grep -En "$DEFAULT_PATTERN" "$default_motd_File"
echo "That prints:"
cat /etc/motd
read -r -p "Do you want to silence this on future ssh logins?" input_silence
if [[ "${input_silence,,}" == "y" || "${input_silence,,}" == "yes" ]]
then echo "Silencing default MOTD..."
sed -E -i "s|${DEFAULT_PATTERN}|# &|" "$default_motd_File"
echo -e "  Re-connect and check that the line was commented.\n"
else return 0
fi

}
#
########################
###   INSTALL_MOTD   ###
########################
install_MOTD () {
read -r -p "Do you want to install 90-script to MOTD?" input_motd
if [[ "${input_motd,,}" == "y" || "${input_motd,,}" == "yes" ]]
then :
else return 0
fi

if [[ -f $scripts/$motd_file ]]
then echo "Installing MOTD..."
else echo -e "${Error}ERROR: Unable to find $motd_file. Not installing MOTD. ${Off}"
return 0
fi

if [[ -d /etc/update-motd.d ]]
then :
else echo -e "${Error}ERROR: update-motd.d not found.${Off}"
return 0
fi

# Figlet required
type figlet &> /dev/null

if [[ $? -eq 0 ]]
then :
else echo "Installing figlet..."
apt install figlet
fi

type figlet &> /dev/null && echo "" || echo "Figlet not found, but continue install."

mv $scripts/$motd_file /etc/update-motd.d/$motd_file
chown root:root /etc/update-motd.d/$motd_file
chmod 755 /etc/update-motd.d/$motd_file
}
#
############################
###   ASK_INSTALLZIP   ###
############################
ask_Installzip () {
while true
do
read -r -p "Do You Want To Install zip? [Y/n]" ask_zip_input
case $ask_zip_input in
[yY][eE][sS]|[yY])
echo "Installing zip"
s
sudo apt install zip -y -qq > /dev/null
s
if type zip &>/dev/null
then :
else
echo "zip installation failed. Try installing manually with sudo apt install zip"
exit 1
fi
break
;;
[nN][oO]|[nN])
echo "Install Cancelled"
break
;;
*)
echo "Must enter [Y/n]"
s
exit 0
;;
esac
done
}
#
############################
###   ASK_INSTALLUNZIP   ###
############################
ask_Installunzip () {
while true
do
read -r -p "Do You Want To Install Unzip? [Y/n]" ask_unzip_input
case $ask_unzip_input in
[yY][eE][sS]|[yY])
echo "Installing unzip"
s
sudo apt install unzip -y -qq > /dev/null
s
if type unzip &>/dev/null
then :
else
echo "unzip installation failed. Try installing manually with sudo apt install unzip"
exit 1
fi
break
;;
[nN][oO]|[nN])
echo "Install Cancelled"
break
;;
*)
echo "Must enter [Y/n]"
s
exit 0
;;
esac
done
}
#
##########################
###   ASK_INSTALLJQ   ###
##########################
ask_Installjq () {
while true
do
read -r -p "Do You Want To Install jq? [Y/n]" ask_jq_input
case $ask_jq_input in
[yY][eE][sS]|[yY])
echo "Installing jq"
s
sudo apt install jq -y -qq > /dev/null
s
if type jq &>/dev/null
then :
else
echo "jq installation failed. Try installing manually with sudo apt install jq"
exit 1
fi
break
;;
[nN][oO]|[nN])
echo "Install Cancelled"
break
;;
*)
echo "Must enter [Y/n]"
s
exit 0
;;
esac
done
}
#
###########################
###   ASK_INSTALLCURL   ###
###########################
ask_Installcurl () {
while true
do
read -r -p "Do You Want To Install Curl? [Y/n]" ask_curl_input
case $ask_curl_input in
[yY][eE][sS]|[yY])
echo "Installing curl"
s
sudo apt install curl -y -qq > /dev/null
s
if type curl &>/dev/null
then :
else
echo "curl installation failed. Try installing manually with sudo apt install curl"
exit 1
fi
break
;;
[nN][oO]|[nN])
echo "Install Cancelled"
break
;;
*)
echo "Must enter [Y/n]"
s
exit 0
;;
esac
done
}
#
#############################################
###                 UNZIP                 ###
#############################################
ask_Unzip () {
if test -d $scriptsDir
then mv $scriptsDir/ bkup_$scriptsDir.$repeatDate/
else echo "'$scriptsDir' doesn't exist... Unzipping '$gitDL_ZIP'"
dot_delay
fi

if test -f $gitDL_ZIP
then
unzip -qq -o $gitDL_ZIP && mv $gitDir $scriptsDir
echo "Scripts unzipped to '$scriptsDir'."
s
else echo "ERROR: $gitDL_ZIP doesn't exist."
fi

while test -d $scriptsDir
do
read -r -p "Do you want to delete the .zip file?" del_zip
case $del_zip in
[yY][eE][sS]|[yY])
rm $gitDL_ZIP
s1
echo "Deleted Scripts.zip"
s3
#cp_Scripts
break
;;
[nN][oO]|[nN])
echo "Keeping Scripts.zip"
chown $SUDO_USER:$SUDO_USER $gitDL_ZIP
#cp_Scripts
break
;;
*)
echo "Must enter [Y/n]"
s
;;
esac
done
}
############################################
###               DOWNLOAD               ###
############################################
ask_DL () {
while true
do
read -r -p "Ready to download? [Y/n]" dl_input
case $dl_input in
[yY][eE][sS]|[yY])
echo "Downloading $gitDL_ZIP"
s1
wget -qq --timeout=20 --tries=3 -O $gitDL_ZIP $baseLink
# #FOR TESTING ONLY# cp $baseLink $dir
s1
if test -f $gitDL_ZIP
then char_repeat 25 "-"
echo "Download successful"
char_repeat 25 "-"
mkdir tmpDir
unzip -qq $gitDL_ZIP -d tmpDir/
rm $gitDL_ZIP
mkdir $gitDir && mv tmpDir/*/* $gitDir/
rm -r tmpDir
zip -qq -r $gitDL_ZIP $gitDir/
rm -r $gitDir
#ask_Unzip
else echo "Error downloading"
exit 1
fi
break
;;
[nN][oO]|[nN])
echo "Download Cancelled"
exit 0
;;
*)
echo "Must enter [Y/n]"
s
;;
esac
done
}
#############################################
###                REPLACE                ###
#############################################
ask_Replace () {
while true
do
read -r -p "Do you want to replace $gitDL_ZIP?" rep_input
case $rep_input in
[yY][eE][sS]|[yY])
echo "Backing up $gitDL_ZIP"
echo $currentDate

if test -f bkup_Scripts-$currentDate.zip
then cp $gitDL_ZIP bkup_Scripts-$repeatDate.zip
else cp $gitDL_ZIP bkup_Scripts-$currentDate.zip
chown $SUDO_USER:$SUDO_USER bkup_Scripts*
fi

rm $gitDL_ZIP
s3
echo "Downloading Scripts"
wget -q --timeout=20 --tries=3 $baseLink
#wget "http://10.10.10.5:8000/Scripts"
s1
if test -f $gitDL_ZIP
then char_repeat 25 "-"
echo "Download successful."
char_repeat 25 "-"
#ask_Unzip
else echo "Error Downloading"
fi
break
;;
[nN][oO]|[nN])
echo "END"
break
;;
*)
echo "Must enter [Y/n]"
s
;;
esac
done
}

#############################################
###                 COPY                  ###
#############################################
cp_Scripts () {
if [[ ! -d $scripts ]]
then mkdir $scripts
echo "scripts dir didn't exist so was created at '$scripts'"
s5
dot_delay
else echo "$scripts exists... creating backup"
cp -r $scripts $dir/bkup_scripts-$repeatDate
chown $SUDO_USER:$SUDO_USER $dir/bkup_scripts*
s5
dot_delay
echo "'$scripts' backed up to '$dir/bkup-scripts-$repeatDate'"
fi

#if [[ -f $dir/$scriptsDir/$a && -f $dir/$scriptsDir/$b && -f $dir/$scriptsDir/$c && -f $dir/$scriptsDir/$d && -f $dir/$scriptsDir/$e && -f $dir/$scriptsDir/$f && -f $dir/$scriptsDir/$g && -f $dir/$scriptsDir/$h && -f $dir/$scriptsDir/$j ]]
#then echo "All script files present. Ready to install scripts"
echo "Copying files to '$scripts'"
cp $dir/$scriptsDir/* $scripts
#s1
#dot_delay
#install_Scripts
#else echo "Missing script files in $dir/$scriptsDir"
#s5
#fi
}
#
#############################################
###           INSTALL_SCRIPTS             ###
#############################################
#
# installs from inside /scripts/ folder
# View install-[number]-lists.sh for scripts to be installed
#
install_Scripts () {

echo "Searching for install file (install-[]-lists.sh)..."
# array if more than 1 file
file_array=()
while IFS= read -r -d $'\0' file
do
file_array+=("$file")
done < <(find "$userHome/scripts" -maxdepth 1 -name "install-*-lists.sh" -print0)

# check results
if [ ${#file_array[@]} -eq 0 ]
then echo -e "${Error}+++ERROR:${Off}No install-*-lists.sh file found."
exit 1
fi

# single vs multiple files option
if [ ${#file_array[@]} -eq 1 ]
then S_FILE="${file_array[0]}"
printf "Found: %s\n" "$(basename "$S_FILE")"
else printf "Multiple versions found. Select one:\n"
PS3="Choice: "

# Show only the filenames (basename) in the menu
select opt in "${file_array[@]}"
do
  if [ -n "$opt" ]
  then S_FILE="$opt"
  break
  else
  printf "Invalid choice.\n"
  fi
done
fi

echo "Using $S_FILE"

if [ -f $S_FILE ]
then bash $S_FILE
else echo "ERROR:  Unable to locate install-[number]-lists.sh"
exit 1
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
############################
#         LINK_CHECK       #
############################
link_Check () {
echo -e "\nChecking if download link is valid..."
if ! curl -sfIL "$baseLink" >/dev/null
then echo -e "${Error}ERROR: Unable to verify GitHub download URL. ${Off}"
exit 1
else echo "Link verification passed."
fi
}
#
#############################################
#              Begin Script                 #
#############################################
############################
#      Initial_Checks      #
############################
echo "Downloads Raspberry Pi Scripts zip into current folder : '$dir'"
# Check script is running with sudo
if [[ $( whoami ) != "root" ]]
then echo -e "${Error}ERROR:  Must be run with sudo. ${Off}"
exit 1
fi
# Chech user is NOT root or empty
if [[ "$userHome" == "/root" || -z "${SUDO_USER:-}" || "${SUDO_USER}" == "root" ]]
then echo -e "${Error}ERROR:  Must be run as a user other than root. ${Off}"
exit 1
fi
#

# Check if zip/unzip is installed
if type unzip &>/dev/null
then : # continues script
else
echo "ERROR unzip is not installed"
ask_Installunzip
echo "zip install complete"
fi

if type zip &>/dev/null
then : # continues script
else
echo "ERROR zip is not installed"
ask_Installzip
echo "zip install complete"
fi

# Check if curl is installed
if type curl &>/dev/null
then : # continues script
else
echo "ERROR curl is not installed"
ask_Installcurl
echo "curl install complete"
fi

# Check if jq is installed
if type jq &>/dev/null
then : # continues script
else
echo "ERROR jq is not installed"
ask_Installjq
echo "jq install complete"
fi
#
#########################
#      Main Script      #
#########################
link_Check
# Check if Scripts.zip exists in current directory
if test -f $gitDL_ZIP
then echo "$gitDL_ZIP file already exists"
ask_Check_OS
ask_Replace
ask_Unzip
cp_Scripts
install_Scripts
else ask_Check_OS
ask_DL
ask_Unzip
cp_Scripts
install_Scripts
fi
install_MOTD
remove_Default_MOTD
clean_Up
echo "ENDING"
#########################################
exit 0
