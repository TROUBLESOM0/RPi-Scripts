#!/bin/bash
# displays cpu temperature
if command -v vcgencmd >/dev/null
then
cpu=$(vcgencmd measure_temp | cut -d'=' -f2 | cut -d"'" -f1)
cpuf=$(echo "(1.8 * $cpu) + 32" |bc)
echo "CPU_temp = $cpu'C ($cpuf'F)"

else
TEMP_RAW=""

  # Find the first readable temp*_input file in hwmon0
  for f in /sys/class/hwmon/hwmon0/temp*_input
  do
    if [[ -r "$f" ]]
    then
      val=$(cat "$f" 2>/dev/null)
      if [[ "$val" =~ ^-?[0-9]+$ && "$val" -gt 0 ]]
      then
        TEMP_RAW="$val"
        break
      fi
    fi
  done

  # Fallback to thermal zones if hwmon0 had no valid reading
  if [[ -z "$TEMP_RAW" ]]
  then
    for z in /sys/class/thermal/thermal_zone*/temp
    do
      if [[ -r "$z" ]]
      then
        val=$(cat "$z" 2>/dev/null)
        if [[ "$val" =~ ^-?[0-9]+$ && "$val" -gt 0 ]]
        then
          TEMP_RAW="$val"
          break
        fi
      fi
    done
  fi

  if [[ -n "$TEMP_RAW" ]]
  then
    cpuC=$(awk -v t="$TEMP_RAW" 'BEGIN { printf "%.1f", t / 1000 }')
    cpuF=$(awk -v c="$cpuC" 'BEGIN { printf "%.1f", (1.8 * c) + 32 }')
    echo "CPU_temp = ${cpuC}'C (${cpuF}'F)"
  fi
fi
#/opt/vc/bin/vcgencmd measure_temp
#cpu=$(/opt/vc/bin/vcgencmd measure_temp | awk -F "[=\']" '{print $2}')
