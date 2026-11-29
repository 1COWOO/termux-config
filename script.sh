#!/system/bin/sh
while true; do
  cat /proc/stat > /data/local/tmp/stat
  cat /proc/uptime > /data/local/tmp/uptime
  cat /proc/loadavg > /data/local/tmp/loadavg
  read -t 1
done
