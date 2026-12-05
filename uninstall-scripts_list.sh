#!/bin/bash
#
####################
# variables
BOLDRED='\033[1;31m'
Error='\033[1;31m'
Off='\033[0m'

#
#############################################
### variables for current date ###
currentDate=$(date "+%m-%d-%Y")
repeatDate=$(date "+%m-%d-%Y.%T")
#
#############################################
### variables for files/directories ###
dir=`pwd`
userHome=$(eval echo "~$SUDO_USER")
scripts="$userHome/scripts"
bin=/bin/
gitDir="RPi-Scripts-Scripts"
scriptsDir="RPI-Scripts"
gitDL="Scripts.zip"
gitLink="https://github.com/TROUBLESOM0/RPi-Scripts/archive/refs/heads/Scripts.zip"
LOG_FILE=$userHome/uninstall_scripts-$currentDate.log
DLscript="$userHome/Scripts_Install.sh"

#
######################
###   ASK_UPDATE   ###
######################
ask_Update () {
read -r -p "Do you want to download and install RPI-Scripts again?" input_update
if [[ "${input_update,,}" == "y" || "${input_update,,}" == "yes" ]]
then echo ""
  cd $userHome  # The current pwd (scripts folder) may not exist anymore
  if [[ -f $DLscript ]]
  then rm -f $DLscript
  fi
  if wget -O "$DLscript" "https://raw.githubusercontent.com/TROUBLESOM0/RPi-Scripts/refs/heads/Scripts/Scripts_Install.sh"
  then bash $DLscript
  else echo "ERROR DOWNLOADING from uninstall-scripts_list"
  fi
else :
fi
}
#
##########################
###   Remove_Scripts   ###
##########################
Remove_Scripts () {
if [[ -d $myHome ]]
then :
else echo -e "]nYOU WILL NEED TO DELETE SCRIPTS FOLDER MANUALLY\n"
return 0
fi

while true
do
read -r -p "Do you want to delete $myHome folder?(y/n)" scripts_input
case $scripts_input in
[yY][eE][sS]|[yY])
rm -rf $myHome
if [[ -d $myHome ]]
then echo "Error deleting $myHome"
else :
fi
break
;;
[nN][oO]|[nN])
echo "++Cancelled"
exit 1
;;
*)
echo "+++[ERROR] Must enter (Y/n)"
;;
esac
done
}
#
########################
###   Remove_Links   ###
########################
Remove_Links () {
echo "Starting removal of links in /bin"

echo "===================================="
echo "Using $IN_FILE"
#echo "===================================="


while IFS='=' read -r key value
do
if [[ -n "$key" ]]
then
declare "lnk_$key=$value" 2>/dev/null
fi
done < <(grep -E '^([a-z])\1*1=' "$IN_FILE")

# List variables loaded
#declare -p ${!lnk_*}
#exit 0

# check files exist
for var_link in ${!lnk_*}
do
filelink="${!var_link}"
if [[ ! -L "$bin$filelink" ]]
then printf "File $bin$filelink missing, removing variable: %s (%s)\n" "$var_link" "$filelink"
unset "$var_link"
else
echo "$filelink exists."
fi
done

# remove links
#loop thru remaining variables
for var_link in ${!lnk_*}
do
filelink="${!var_link}"
filepath="$bin$filelink"

if [[ -L "$filepath" ]]
then echo "--deleting $filelink"
rm -f "$filepath"
  if [[ -L $filepath ]]
  then echo -e "${Error}+++ERROR:${Off} Unable to delete $filelink from /bin. Continuing script..."
  else echo $filelink >> $LOG_FILE
  fi
fi

done
}
#
########################
###   Remove_Files   ###
########################
Remove_Files () {
echo "Starting removal of $myHome"
echo "Searching for install-[]-lists.sh..."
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
then IN_FILE="${file_array[0]}"
printf "Found: %s\n" "$(basename "$IN_FILE")"
else printf "Multiple versions found. Select one:\n"
PS3="Choice: "

# Show only the filenames (basename) in the menu
select opt in "${file_array[@]}"
do
  if [ -n "$opt" ]
  then IN_FILE="$opt"
  break
  else
  printf "Invalid choice.\n"
  fi
done
fi

echo "Using $IN_FILE"

# create variables for list of scripts
while IFS='=' read -r key value
do
if [[ -n "$key" ]]
then
declare "in_$key=$value" 2>/dev/null
fi
done < <(grep -E '^([a-z])\1*=' "$IN_FILE")

# List variables loaded
#declare -p ${!in_*}
#exit 0

# check files exist
for var_name in ${!in_*}
do
filename="${!var_name}"
if [[ ! -f "$myHome/$filename" ]]
then printf "File missing, removing variable: %s (%s)\n" "$var_name" "$filename"
unset "$var_name"
else
echo "$filename exists."
fi
done

# remove files
#loop thru remaining variables
for var_name in ${!in_*}
do
filename="${!var_name}"
filepath="$myHome/$filename"
if [[ -f "$filepath" ]]
then echo "--deleting $filename"
rm -f "$filepath"
  if [[ -f $filepath ]]
  then echo -e "${Error}+++ERROR:${Off} Unable to delete $filename. Continuing script..."
  else echo $filename >> $LOG_FILE
  fi
fi
done
}
#
#######################
###   ASK_Removal   ###
#######################
ask_Removal () {
if [[ -z $myHome ]]
then
read -p "Enter name of user's home directory to use (ex. pi): " username
myHome="/home/$username/scripts"
  if [[ -d $myHome ]]
  then :
  else echo -e "${Error}+++ERROR:${Off}No location found at $myHome."
  exit 1
  fi
else :
fi
}
#
############################
###   ASK_MOTD_RESTORE   ###
############################
ask_MOTD_Restore () {
local COMMENTED_PATTERN='^[[:space:]]*#[[:space:]]*(session[[:space:]]+optional[[:space:]]+pam_motd\.so[[:space:]]+noupdate)([[:space:]]*#.*)?$'
if [[ ! -f "$default_motd_File" ]]
then echo -e "${Error}ERROR:  unable to find $default_motd_File. ${Off}"
return 0
fi

if ! grep -Eq "$COMMENTED_PATTERN" "$default_motd_File"
then echo -e "${Error}ERROR:  No commented 'session optional pam_motd.so noupdate' line found in $default_motd_File. ${Off}"
return 0
fi

echo "Found commented MOTD line:"
grep -En "$COMMENTED_PATTERN" "$default_motd_File"

read -r -p "Do you want to re-enable this on future ssh logins? [y/N] " input_restore
if [[ "${input_restore,,}" == "y" || "${input_restore,,}" == "yes" ]]
then
echo "Re-enabling default MOTD..."
sed -E -i "s|${COMMENTED_PATTERN}|\1|" "$default_motd_File"
echo -e "  Re-connect and check that the line was uncommented.\n"
else
return 0
fi
}
#
####################
###   ASK_HOME   ###
####################
ask_Home () {
if [[ -d $scripts ]]
then echo "Found /scripts folder in $scripts..."
while true
do
read -r -p "Do You Want To Uninstall from $userHome? [Y/n]" ask_home_input
case $ask_home_input in
[yY][eE][sS]|[yY])
myHome=$scripts
break
;;
[nN][oO]|[nN])
break
;;
*)
echo "+++[ERROR] Must enter (Y/n)"
;;
esac
done

else
read -p "Enter name of user's home directory to use (ex. pi): " username
myHome="/home/$username/scripts"
  if [[ -d $myHome ]]
  then :
  else echo -e "${Error}+++ERROR:${Off}No location found at $myHome."
  exit 1
  fi
fi
}
#
######################
###   ASK_DELETE   ###
######################
ask_Delete () {
while true
do
read -r -p "Do You Want To Uninstall Scripts (option to update at end)? [Y/n]" ask_delete_input
case $ask_delete_input in
[yY][eE][sS]|[yY])
break
;;
[nN][oO]|[nN])
echo "++Cancelled"
exit 1
;;
*)
echo "+++[ERROR] Must enter (Y/n)"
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

# Chech user is NOT root or empty
if [[ "$userHome" == "/root" || -z "${SUDO_USER:-}" || "${SUDO_USER}" == "root" ]]
then echo -e "${Error}ERROR:  Must be run as a user other than root. ${Off}"
exit 1
fi
#
# Check if unzip is installed
if type unzip &>/dev/null
then : # continues script
else
echo "ERROR unzip is not installed"
exit 1
fi
#
#
#############################################
#              Begin Script                 #
#############################################
echo -e "\n${BOLDRED}This will completely remove the \"/scripts\" folder"
echo -e "and all script links in \"/bin\".${Off}"
echo -e "There will be an option to download the latest version at the end.\n"

ask_Delete
ask_Home
ask_MOTD_Restore
ask_Removal
Remove_Files
Remove_Links
Remove_Scripts
ask_Update

echo "COMPLETE"
echo "There should be a log file created in users home directory:"
echo "$LOG_FILE"
exit 0
