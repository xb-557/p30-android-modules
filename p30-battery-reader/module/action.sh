#!/system/bin/sh
base=/sys/class/power_supply
raw=$(cat "$base/sc27xx-fgu/capacity") || exit 1
case "$raw" in ''|*[!0-9]*) echo "电量计数据不可用"; exit 1;; esac
[ "$raw" -le 1000 ] || exit 1
echo "电量计估算  $((raw/10)).$((raw%10))%"
echo "内核显示值  $(cat "$base/battery/capacity")%"
echo "Android 电量  $(cmd battery get -f level)%"
echo "状态  $(cat "$base/battery/status")"
echo "显示值可能因系统平滑处理而滞后。"
sleep 5
