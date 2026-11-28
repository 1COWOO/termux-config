#!/system/bin/sh
while true; do
  cat /proc/stat > /data/local/tmp/stat
  read -t 1
done
