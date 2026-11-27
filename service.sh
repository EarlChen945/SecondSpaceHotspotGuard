#!/system/bin/sh
# Magisk / KernelSU 开机启动
# 作者: Ronrole
MODDIR=${0%/*}
DATA=/data/adb/ss_hotspot_guard

mkdir -p "$DATA/logs"
[ -f "$DATA/config" ] || cp "$MODDIR/config.default" "$DATA/config"

# 防止模块升级/重复触发导致多个守护进程
if [ -f "$DATA/guard.pid" ]; then
  old=$(cat "$DATA/guard.pid" 2>/dev/null)
  [ -n "$old" ] && kill "$old" 2>/dev/null
fi

sleep 1
sh "$MODDIR/files/guard.sh" >/dev/null 2>&1 &
echo $! > "$DATA/guard.pid"
exit 0
