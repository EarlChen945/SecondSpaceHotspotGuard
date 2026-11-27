#!/system/bin/sh
# 热点状态检测 / 恢复公共函数
# 作者: Ronrole
# hotspotctl.dex 来自 0730aa/HotspotPlus (bin/hotspotctl.dex), 此处随模块附带并致谢。

MODDIR=${MODDIR:-/data/adb/modules/secondspace_hotspot_guard}
DEX="$MODDIR/files/hotspotctl.dex"

# 问系统网络共享服务: 有处于 TetheredState / LocalHotspotState 的无线网卡返回 0,
# 明确没有返回 1, 系统答不上来返回 2。
_ap_tethered() {
  sdk=$(getprop ro.build.version.sdk 2>/dev/null)
  if [ "${sdk:-0}" -ge 30 ] 2>/dev/null; then
    dump=$(dumpsys tethering 2>/dev/null)
  else
    dump=$(dumpsys connectivity tethering 2>/dev/null)
  fi
  case "$dump" in
    *"Tether state"*) ;;
    *) return 2 ;;
  esac
  for iface in $(echo "$dump" | grep -E ' - (TetheredState|LocalHotspotState)' \
                 | sed 's/^[[:space:]]*//; s/ - .*//'); do
    case "$iface" in
      p2p*) continue ;;
    esac
    if [ -e "/sys/class/net/$iface/phy80211" ] || [ -d "/sys/class/net/$iface/wireless" ]; then
      return 0
    fi
    if echo "$iface" | grep -qE '^(wlan|ap|softap|swlan|uap|wifi)'; then
      return 0
    fi
  done
  return 1
}

# 按网卡名/网关猜(仅在系统服务答不上来时用)
_ap_guess() {
  if ifconfig 2>/dev/null | grep -qE '^(ap0|wlan1|softap0|swlan0|uap0|ap_br0)'; then
    return 0
  fi
  if command -v ip >/dev/null 2>&1; then
    if ip -o link show up 2>/dev/null | sed 's/^[0-9]*: //' \
         | grep -qE '^(ap0|wlan1|softap0|swlan0|uap0|ap_br0)'; then
      return 0
    fi
    if ip -o -4 addr show 2>/dev/null \
         | grep -vE '\b(wlan0|lo|rmnet[0-9]*|dummy[0-9]*|eth0|clat[0-9]*)\b' \
         | grep -qE 'inet 192\.168\.[0-9]+\.1/'; then
      return 0
    fi
  fi
  return 1
}

# 轻量检测: 只问 tethering 服务, 不起 app_process
ap_up_fast() {
  _ap_tethered
  r=$?
  [ "$r" -eq 2 ] || return "$r"
  _ap_guess
}

# 问 WifiManager 热点状态, 13=已开启; 把结果放到 AP_SYS_STATE
ap_sys_state() {
  AP_SYS_STATE=""
  [ -f "$DEX" ] || return 1
  info=$(CLASSPATH="$DEX" app_process /system/bin com.hotspotplus.HotspotCtl state 2>/dev/null)
  AP_SYS_STATE=$(echo "$info" | sed -n 's/^\[hotspotctl\] apState=\([0-9]*\).*/\1/p' | head -1)
  [ -n "$AP_SYS_STATE" ]
}

# 准确检测热点是否开启
ap_up() {
  _ap_tethered
  r=$?
  [ "$r" -eq 0 ] && return 0
  if ap_sys_state; then
    [ "$AP_SYS_STATE" = "13" ] && return 0
    return 1
  fi
  [ "$r" -eq 1 ] && return 1
  _ap_guess
}

# 关闭"无设备连接自动关闭热点"。Android 11+ 必须改 SoftApConfiguration。
ap_no_auto_off() {
  sdk=$(getprop ro.build.version.sdk 2>/dev/null)
  if [ "${sdk:-0}" -ge 30 ] 2>/dev/null && [ -f "$DEX" ]; then
    CLASSPATH="$DEX" app_process /system/bin com.hotspotplus.HotspotCtl noautooff 2>&1
    return $?
  fi
  settings put global soft_ap_timeout_enabled 0 2>/dev/null
  return 0
}

# ctl_ap on|off|state —— 通过 binder 开关"带网络共享的真热点"
ctl_ap() {
  [ -f "$DEX" ] || return 1
  CLASSPATH="$DEX" app_process /system/bin com.hotspotplus.HotspotCtl "$1" 2>&1
}
