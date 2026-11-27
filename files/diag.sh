#!/system/bin/sh
# 诊断脚本: 生成排查文件到 /sdcard/Download/secondspace_hotspot_diag.txt
# 作者: Ronrole
MODDIR=${MODDIR:-/data/adb/modules/secondspace_hotspot_guard}
. "$MODDIR/files/ap.sh"

OUT=/sdcard/Download/secondspace_hotspot_diag.txt
DATA=/data/adb/ss_hotspot_guard

{
  echo "===== 时间 ====="
  date
  echo "===== 设备/系统 ====="
  getprop ro.product.model
  getprop ro.product.device
  getprop ro.build.version.release
  getprop ro.build.version.sdk
  getprop ro.build.version.incremental
  echo "===== 当前用户 ====="
  am get-current-user 2>/dev/null
  pm list users 2>/dev/null | head -20
  echo "===== 热点状态(WifiManager) ====="
  if [ -f "$DEX" ]; then
    CLASSPATH="$DEX" app_process /system/bin com.hotspotplus.HotspotCtl state 2>&1
  else
    echo "hotspotctl.dex 不存在"
  fi
  echo "===== tethering 服务 ====="
  dumpsys tethering 2>/dev/null | head -120
  echo "===== Wi-Fi softap 相关 ====="
  dumpsys wifi 2>/dev/null | grep -iE 'softap|ap state|hotspot|ap0|wlan1|WifiAp' | head -100
  echo "===== 网卡 ====="
  ip -o addr 2>/dev/null
  ip -o link show up 2>/dev/null
  echo "===== 守护日志(尾部) ====="
  tail -150 "$DATA/logs/guard.log" 2>/dev/null
  echo "===== 相关系统日志(尾部) ====="
  logcat -d -t 1500 2>/dev/null \
    | grep -iE 'tether|softap|hotspot|wifiap|user.*switch|switch.*user|ap0|wlan1' \
    | tail -300
} > "$OUT" 2>&1

echo "诊断文件已生成: $OUT"
