#!/system/bin/sh
dir=${0%/*}
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 5; done
boot=$(settings get global boot_count)
last=
while [ -d "$dir" ] && [ ! -f "$dir/disable" ] && [ ! -f "$dir/remove" ]; do
 read -r up rest < /proc/uptime
 now=${up%.*}
 read -r raw < /sys/class/power_supply/sc27xx-fgu/capacity || raw=
 case "$raw" in ""|*[!0-9]*) sleep 15; continue;; esac
 level=$(((raw+5)/10))
 if [ "$raw" -le 1000 ] && { [ "$level" != "$last" ] || [ $((now-sent)) -ge 120 ]; }; then
  settings put global p30_fgu_sample "$boot:$now:$level" && last=$level && sent=$now
 fi
 sleep 15
done
settings delete global p30_fgu_sample
