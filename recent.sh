#!/bin/bash
if [[ -f /var/log/dpkg.log ]]
then
cat /var/log/dpkg.log | grep -w install
else
echo "unable to find (/var/log/dpkg.log)"
fi
