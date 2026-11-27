# SecondSpace Hotspot Guard (分身热点保活)

> 切换小米分身(第二空间)后自动恢复 Wi-Fi 热点的 KernelSU / Magisk 模块。
> 作者: Ronrole

## 背景

小米 15 Ultra 刷 OS4.0.4.0 后, 开着热点切进分身查看/回复微信, 系统会把热点自动关掉; 分身里找不到热点开关, 其他联网设备全部断网。OS3 切分身热点不会关, OS4 改了这个行为。

本模块只在「用户切换后的守护窗口」内自动恢复热点, 窗口外手动关热点不会被自动拉起。

## 功能

- 开启热点后切进分身, 热点保持在线; 异常掉线数秒内自动拉起
- 切回主空间后热点依然在线
- 只在切换后的守护窗口(默认 60 秒)内自动恢复
- 通过 dumpsys tethering 中 stopTethering calling: com.android.systemui 区分手动关闭和系统切换关闭
- 关闭「无设备连接自动关热点」(Android 11+ 通过 SoftApConfiguration)
- /sdcard/Download/分身热点保活状态.txt 实时状态文件
- 模块页操作按钮: 一键检测并恢复一次
- diag.sh 一键生成诊断文件

## 适配

- 实测: 小米 15 Ultra / OS4.0.4.0(江南精简版) / KernelSU / API 37
- 其他机型和 ROM 尚未验证, 欢迎提 Issue

## 安装

1. 到 Releases 下载 SecondSpaceHotspotGuard-v6.0.zip
2. KernelSU / Magisk 管理器 → 模块 → 从本地安装 → 选择该 zip
3. 重启
4. 先手动开一次热点, 之后正常切分身即可

## 停用 / 卸载

- 临时停用: 模块管理页关闭开关
- 彻底卸载: 模块管理页点卸载

## 配置

配置文件: /data/adb/ss_hotspot_guard/config, 修改后下一轮轮询生效。

| 项 | 默认 | 说明 |
|---|---|---|
| POLL_INTERVAL | 2 | 轮询间隔(秒) |
| GUARD_SECONDS | 60 | 切换后的守护窗口时长(秒) |
| ALWAYS_RESTORE | false | 切换后是否无条件拉起热点 |
| ENABLE_CMD_FALLBACK | true | binder 失败后是否 stop/start 重置 |
| MAX_RETRY | 3 | 单次恢复最大尝试次数 |

## 源码结构

| 文件 | 作用 |
|---|---|
| module.prop | 模块元信息 |
| service.sh | 开机启动守护进程 |
| action.sh | 模块页操作按钮: 立即恢复一次 |
| uninstall.sh | 卸载时清理 |
| config.default | 默认配置模板 |
| files/guard.sh | 守护主逻辑 |
| files/ap.sh | 热点状态检测与开关公共函数 |
| files/diag.sh | 诊断脚本 |
| files/hotspotctl.dex | 热点控制 dex, 来自 0730aa/HotspotPlus, 致谢 |

## 日志与诊断

- 守护日志: /data/adb/ss_hotspot_guard/logs/guard.log
- 状态文件: /sdcard/Download/分身热点保活状态.txt
- 诊断: root 下执行 files/diag.sh

## 许可

仅用于个人学习与设备优化, 请自行评估风险后使用。
