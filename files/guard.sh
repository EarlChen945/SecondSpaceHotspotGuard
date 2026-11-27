#!/system/bin/sh
# 分身热点保活守护进程  作者：Ronrole
#
# 策略：只在「用户切换后的守护窗口」内自动恢复热点。
# 窗口外热点被关掉（例如下拉状态栏手动关闭）一律视为手动操作，不再自动拉起。

MODDIR=${MODDIR:-/data/adb/modules/secondspace_hotspot_guard}
. "$MODDIR/files/ap.sh"

DATA=/data/adb/ss_hotspot_guard
CFG="$DATA/config"
LOG="$DATA/logs/guard.log"
mkdir -p "$DATA/logs"
: >> "$LOG"
[ -f "$CFG" ] || cp "$MODDIR/config.default" "$CFG"
. "$CFG"

POLL_INTERVAL=${POLL_INTERVAL:-2}
GUARD_SECONDS=${GUARD_SECONDS:-60}
ALWAYS_RESTORE=${ALWAYS_RESTORE:-false}
ENABLE_CMD_FALLBACK=${ENABLE_CMD_FALLBACK:-true}
MAX_RETRY=${MAX_RETRY:-3}

stamp() { date '+%Y-%m-%d %H:%M:%S'; }
log() { echo "[$(stamp)] $1" >> "$LOG"; }

rotate_log() {
  n=$(wc -l < "$LOG" 2>/dev/null)
  if [ "${n:-0}" -gt 4000 ]; then
    tail -2000 "$LOG" > "$LOG.1"
    mv "$LOG.1" "$LOG"
  fi
}

cur_user() {
  u=$(am get-current-user 2>/dev/null | tr -d ' \r\n')
  [ -n "$u" ] || u=$(dumpsys activity 2>/dev/null | sed -n 's/.*mCurrentUserId=\([0-9]*\).*/\1/p' | head -1)
  printf '%s' "$u"
}

user_name() {
  case "$1" in
    0) echo "主设备用户" ;;
    10) echo "分身用户" ;;
    999) echo "分身用户（XSpace）" ;;
    *) echo "用户 $1" ;;
  esac
}

force_on() {
  i=1
  while [ "$i" -le "$MAX_RETRY" ]; do
    log "  force_on: binder startTethering（第 $i 次）"
    ctl_ap on >> "$LOG" 2>&1
    sleep 1
    if ap_up; then return 0; fi
    i=$((i + 1))
  done

  if [ "$ENABLE_CMD_FALLBACK" = "true" ]; then
    log "  force_on: stopTethering 后重试 startTethering"
    ctl_ap off >> "$LOG" 2>&1
    sleep 1
    ctl_ap on >> "$LOG" 2>&1
    sleep 2
    ap_up && return 0
  fi
  return 1
}

# 读取最近一次「SystemUI 手动关闭热点」的记录指纹（日期+时间）。
# 下拉状态栏点热点图标关闭时，系统会记录 stopTethering calling: com.android.systemui；
# 切换用户导致的热点关闭没有这条记录，据此区分手动/系统关闭。
last_manual_off() {
  dumpsys tethering 2>/dev/null \
    | grep "stopTethering calling: com.android.systemui" \
    | tail -1 \
    | sed 's/^[[:space:]]*//'
}

GUARD_UNTIL=0
CURRENT_USER=$(cur_user)
[ -z "$CURRENT_USER" ] && CURRENT_USER=0
if ap_up; then DESIRED=on; LAST_AP=on; else DESIRED=off; LAST_AP=off; fi
LAST_MANUAL_OFF=$(last_manual_off)

log "守护启动 v6: user=$CURRENT_USER hotspot=$DESIRED pid=$$"
echo $$ > "$DATA/guard.pid"

STATUS=/sdcard/Download/分身热点保活状态.txt
AP_TEXT() { if ap_up; then echo "热点状态已开启"; else echo "热点状态未开启"; fi; }
write_status() {
  {
    echo "分身热点保活 - 作者 Ronrole"
    echo "更新时间: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "当前用户为：$(user_name "$CURRENT_USER")"
    AP_TEXT
    NOW=$(date +%s)
    if [ "$GUARD_UNTIL" -gt "$NOW" ] 2>/dev/null; then
      echo "守护窗口：开启中（剩余 $((GUARD_UNTIL - NOW)) 秒，掉线会自动拉起）"
    else
      echo "守护窗口：未开启（手动关闭热点不会自动拉起）"
    fi
    echo "--- 最近日志 ---"
    tail -20 "$LOG" 2>/dev/null
  } > "$STATUS" 2>/dev/null
}
write_status

while :; do
  sleep "$POLL_INTERVAL"

  U=$(cur_user)
  NOW=$(date +%s)

  # 检测是否有新的「SystemUI 手动关闭热点」记录：有则取消守护窗口，
  # 尊重用户手动操作，窗口内也不再拉起。
  MO=$(last_manual_off)
  if [ -n "$MO" ] && [ "$MO" != "$LAST_MANUAL_OFF" ]; then
    log "检测到手动关闭热点（$MO），取消守护窗口，不再自动拉起"
    LAST_MANUAL_OFF=$MO
    GUARD_UNTIL=0
    DESIRED=off
    LAST_AP=off
    write_status
    continue
  fi

  # 用户切换：用上一轮缓存的热点状态判断（切换瞬间系统可能已经把热点关了，
  # 现场再查会得到 off，导致误判为"切换前就没开"）
  if [ -n "$U" ] && [ "$U" != "$CURRENT_USER" ]; then
    PRE=$LAST_AP
    log "用户切换 $CURRENT_USER -> $U（$(user_name "$CURRENT_USER") -> $(user_name "$U")），切换前热点=$PRE（缓存）"
    CURRENT_USER=$U
    if [ "$ALWAYS_RESTORE" = "true" ] || [ "$PRE" = "on" ]; then
      GUARD_UNTIL=$((NOW + GUARD_SECONDS))
      DESIRED=on
      log "进入守护窗口 ${GUARD_SECONDS}s（窗口内掉线会自动拉起）"
    else
      GUARD_UNTIL=0
      DESIRED=off
      log "切换前热点未开启，不进入守护窗口"
    fi
    write_status
    continue
  fi

  if ap_up; then
    LAST_AP=on
    if [ "$DESIRED" != "on" ]; then
      DESIRED=on
      log "热点已开启（手动/系统开启），当前不处于守护窗口"
      write_status
    fi
    rotate_log
    continue
  fi

  # 热点不在线（更新缓存：只有非切换导致的持续关闭才算 off）
  LAST_AP=off
  if [ "$GUARD_UNTIL" -gt "$NOW" ]; then
    # 窗口内：系统切用户导致的掉线，自动拉起
    log "守护窗口内热点掉线，开始拉起（user=$CURRENT_USER / $(user_name "$CURRENT_USER")）"
    ap_no_auto_off >> "$LOG" 2>&1
    if force_on; then
      log "拉起成功"
    else
      log "本轮拉起失败，下轮继续"
    fi
    write_status
  else
    # 窗口外：一律视为手动关闭，不再拉起
    if [ "$DESIRED" != "off" ]; then
      log "热点被关闭（守护窗口外），判定为手动关闭，不再自动拉起"
      DESIRED=off
      write_status
    fi
  fi

  rotate_log
done
