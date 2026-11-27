#!/system/bin/sh
# Magisk 模块操作按钮: 立即检测并恢复一次热点
# 作者: Ronrole
MODDIR=${0%/*}
. "$MODDIR/files/ap.sh"

U=$(am get-current-user 2>/dev/null)
case "$U" in
  0) UNAME="主设备用户" ;;
  10) UNAME="分身用户" ;;
  999) UNAME="分身用户(XSpace)" ;;
  *) UNAME="用户 $U" ;;
esac
echo "当前用户为: $UNAME"
if ap_up; then
  echo "热点状态已开启"
  exit 0
fi

echo "热点状态: 未开启, 正在恢复..."
ap_no_auto_off >/dev/null 2>&1
ctl_ap on >/dev/null 2>&1
sleep 4
if ap_up; then
  echo "热点状态已开启"
else
  echo "恢复失败, 请在 root 下执行 diag.sh 生成诊断文件"
  exit 1
fi
