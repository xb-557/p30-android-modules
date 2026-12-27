#!/system/bin/sh
# P30 Android 16. Only toggle the charger-manager user hold.
dir=${0%/*}
base=/sys/class/power_supply
hold=$base/battery/charger.0/stop_charge
cfg=/data/user_de/0/org.teclast.p30.bypass/files/mode
[ "$(getprop ro.product.model)" = P30 ] || exit 1
[ "$(getprop ro.boot.slot_suffix)" = _a ] || exit 1
[ -w "$hold" ] && [ -d "$base/bq2560x_charger" ] || exit 1
owned=0
release_hold() {
    if [ "$owned" = 1 ]; then
        echo 0 > "$hold" && owned=0
    fi
}
trap 'release_hold; settings delete global p30_refresh_ack; settings delete global p30_charge_service; settings delete global p30_fgu_sample' EXIT
trap 'exit' TERM INT
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 3; done
number() {
    case "$1" in ''|*[!0-9]*|0?*|?????*) return 1;; esac
}
# P5Y6 stock /battery ocv-capacity-table-0, mV and 5% steps.
ocv_level() {
    mv=$1
    top=4313
    pct=100
    for bottom in 4254 4201 4151 4102 4060 4006 3973 3930 3882 3851 3829 3810 3795 3781 3765 3746 3722 3684 3602 3450; do
        if [ "$mv" -ge "$top" ]; then echo "$pct"; return; fi
        if [ "$mv" -ge "$bottom" ]; then
            echo $((pct-((top-mv)*5+(top-bottom)/2)/(top-bottom)))
            return
        fi
        pct=$((pct-5))
        top=$bottom
    done
    echo 0
}
# Stock P5Y6 only. CALIBRATE rebases the driver's running SOC (per mille).
# A stale power-on voltage after warm reboot can override valid UI handoff.
tried=0
matches=0
handoff() {
    [ "$tried" = 0 ] && [ "$now" -le 180 ] || return
    read -r health < "$base/battery/health" || return
    read -r live < "$base/sc27xx-fgu/voltage_ocv" || return
    read -r full < "$base/sc27xx-fgu/charge_full_design" || return
    init= saved= cc= pocv= temp=
    while IFS=: read -r field value; do
        value=${value%%]*}
        case "$field" in
            "[init_cap") init=$value;;
            "[boot_cap") saved=$value;;
            "[boot_vol") pocv=$value;;
            "[cc_mah") cc=$value;;
            "[bat_temp") temp=$value;;
        esac
    done < "$base/sc27xx-fgu/debug/dump_info"
    if ! valid_handoff; then matches=0; return; fi
    matches=$((matches+1))
    [ "$matches" -ge 3 ] || return
    tried=1
    digest=$(sha256sum /vendor_dlkm/lib/modules/sc27xx_fuel_gauge.ko) || return
    [ "${digest%% *}" = dbbc745fbf7a151c72a7ce9317dc3bedf36d4c77b84d0a8ccfd0c694329655ee ] || return
    if echo "$target" > "$base/sc27xx-fgu/calibrate"; then
        log -t P30Battery "Rebased inconsistent boot SOC to $target per mille"
    fi
}
valid_handoff() {
    [ "$health" = Good ] && [ "$full" = 6500000 ] || return 1
    case "$live:$pocv" in
        4[0-9][0-9][0-9][0-9][0-9][0-9]:3[0-9][0-9][0-9][0-9][0-9][0-9]) ;;
        *) return 1;;
    esac
    for n in "$raw" "$init" "$saved" "$temp" "${cc#-}" "$system"; do
        number "$n" || return 1
    done
    [ "$live" -ge 4100000 ] && [ "$live" -le 4400000 ] &&
        [ "$pocv" -ge 3400000 ] && [ "$pocv" -le 3700000 ] &&
        [ "$init" -le 150 ] && [ "$raw" -le 180 ] &&
        [ "$saved" -ge 750 ] && [ "$saved" -le 1000 ] &&
        [ "$temp" -ge 100 ] && [ "$temp" -le 400 ] &&
        [ "${cc#-}" -le 100 ] && [ "$system" -le 100 ] || return 1
    diff=$((system*10-saved))
    [ "${diff#-}" -le 80 ] || return 1
    target=$((saved+cc*1000/6500))
    diff=$((target-10*$(ocv_level $((live/1000)))))
    [ "${diff#-}" -le 100 ] && [ "$target" -ge 750 ] && [ "$target" -le 1000 ]
}
# Use boot UI SOC plus net mAh only if the raw estimate is grossly
# inconsistent with the live OCV.
anchor=
checked=0
estimate() {
    level=$system
    source=system
    number "$system" && [ "$system" -le 100 ] || { level=; return; }
    number "$raw" && [ "$raw" -le 1000 ] || return
    read -r uv < "$base/sc27xx-fgu/voltage_ocv" || return
    case "$uv" in [34][0-9][0-9][0-9][0-9][0-9][0-9]) ;; *) return;; esac
    [ "$uv" -ge 3100000 ] && [ "$uv" -le 4500000 ] || return
    ref=$(ocv_level $((uv/1000)))
    gauge=$(((raw+5)/10))
    delta=$((ref-gauge))
    if [ "$delta" -lt 35 ] && [ "$delta" -gt -35 ]; then
        level=$gauge
        source=fgu
        return
    fi
    read -r tag count < "$base/sc27xx-fgu/debug/fgu_charge_now" || return
    count=${count#cc_mah:}
    count=${count%]}
    number "${count#-}" || return
    if [ "$checked" = 0 ]; then
        checked=1
        initial=$(dmesg | sed -n 's/^.*old_uisoc = \([0-9]*\),.*/\1/p' | head -n 1)
        if number "$initial" && [ "$initial" -le 1000 ]; then
            anchor=$(((initial+5)/10))
        else
            anchor=$((system-count/65))
        fi
    fi
    level=$(( (anchor*65+count+32)/65 ))
    [ "$level" -gt 0 ] || level=0
    [ "$level" -le 100 ] || level=100
    source=counter
    if [ "$level" -gt $((ref+18)) ] || [ "$level" -lt $((ref-18)) ]; then
        level=$ref
        source=ocv
    fi
}
policy() {
    mode=stock
    lo=60
    hi=85
    if [ -f "$cfg" ] && [ ! -L "$cfg" ]; then
        IFS=' ' read -r mode lo hi extra < "$cfg" || return 1
        [ -z "$extra" ] || return 1
    fi
    number "$lo" && number "$hi" && [ "$lo" -ge 25 ] &&
        [ "$hi" -le 100 ] && [ "$hi" -ge $((lo+5)) ] || return 1
    read -r online < "$base/battery/online" && [ "$online" = 1 ] || return 1
    number "$system" && [ "$system" -gt 20 ] || return 1
    number "$level" &&
        [ "$level" -gt 20 ] && [ "$level" -le 100 ] || return 1
    case "$mode" in
        bypass) [ "$owned" = 1 ] || [ "$level" -ge 25 ];;
        window) [ "$level" -ge "$hi" ] ||
            { [ "$owned" = 1 ] && [ "$level" -gt "$lo" ]; };;
        *) return 1;;
    esac
}
# Keep publishing the existing SystemUI protocol even on battery power.
boot=$(settings get global boot_count)
sent=-120
last=
heartbeat=-120
previous=
request=${cfg%/*}/refresh
handled=
while [ -d "$dir" ] && [ ! -f "$dir/disable" ] && [ ! -f "$dir/remove" ]; do
    read -r uptime rest < /proc/uptime
    now=${uptime%.*}
    token=
    if [ -f "$request" ] && [ ! -L "$request" ]; then
        read -r token < "$request" || token=
        case "$token" in *[!0-9]*|????????????????????*) token=;; esac
    fi
    force=0
    if [ -n "$token" ] && [ "$token" != "$handled" ]; then force=1; fi
    read -r raw < "$base/sc27xx-fgu/capacity" || raw=
    read -r system < "$base/battery/capacity" || system=
    handoff
    estimate
    published=0
    if number "$level" && [ "$level" -le 100 ]; then
        if [ "$force" = 1 ] || [ "$level" != "$last" ] || [ $((now-sent)) -ge 60 ]; then
            settings put global p30_fgu_sample "$boot:$now:$level" && last=$level && sent=$now && published=1
        fi
    elif [ -n "$last" ]; then
        settings delete global p30_fgu_sample
        last=
    fi
    if policy; then
        read -r state < "$base/bq2560x_charger/status" || state=unknown
        read -r path < "$base/battery/charger.0/enable_power_path" || path=0
        read -r health < "$base/battery/health" || health=unknown
        # Full and thermal holds also read as stop_charge=1. Do not undo them.
        if [ "$state" = Charging ] && [ "$path" = 1 ] && [ "$health" = Good ]; then
            echo 1 > "$hold" && owned=1
        fi
    else
        release_hold
    fi
    case "$mode" in stock|window|bypass) ;; *) mode=stock;; esac
    if ! number "$raw" || [ "$raw" -gt 1000 ]; then raw=-; fi
    state="$mode:$owned:$raw:$source"
    if [ "$force" = 1 ] || [ "$mode:$owned:$source" != "$previous" ] || [ $((now-heartbeat)) -ge 60 ]; then
        settings put global p30_charge_service "$boot:$now:$state" && previous=$mode:$owned:$source && heartbeat=$now
    fi
    if [ "$force" = 1 ] && [ "$published" = 1 ]; then
        settings put global p30_refresh_ack "$boot:$token" && handled=$token
    fi
    sleep 8
done
