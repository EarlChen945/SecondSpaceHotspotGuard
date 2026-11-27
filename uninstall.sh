#!/system/bin/sh
# 作者: Ronrole
DATA=/data/adb/ss_hotspot_guard
if [ -f "$DATA/guard.pid" ]; then
  pid=$(cat "$DATA/guard.pid" 2>/dev/null)
  [ -n "$pid" ] && kill "$pid" 2>/dev/null
  rm -f "$DATA/guard.pid"
fi
exit 0
