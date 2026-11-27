# SecondSpace Hotspot Guard（分身热点保活）

> 切换小米分身（第二空间）后自动恢复 Wi-Fi 热点的 KernelSU / Magisk 模块。
> 作者：**Ronrole**

## 背景

在小米 15 Ultra 上刷了 OS4.0.4.0 之后，开着热点切进分身查看/回复微信，系统会把热点自动关掉；分身里找不到热点开关，导致其他联网设备全部断网。OS3 上切分身热点不会关，OS4 改了这个行为。

本模块只在「用户切换后的守护窗口」内自动恢复热点，窗口外你手动关热点不会被自动拉起，避免和用户的手动操作对着干。

## 功能

- 开启热点后切进分身，热点保持在线；异常掉线数秒内自动拉起
- 切回主空间后热点依然在线
- 只在切换后的守护窗口（默认 60 秒）内自动恢复
- 通过 `dumpsys tethering` 中 `stopTethering calling: com.android.systemui` 区分「手动关闭」和「切用户导致的关闭」
- 关闭「无设备连接自动关热点」（Android 11+ 通过 SoftApConfiguration）
- `/sdcard/Download/分身热点保活状态.txt` 实时状态文件
- 模块页操作按钮：一键检测并恢复一次
- `diag.sh` 一键生成诊断文件

## 适配

- 实测：**小米 15 Ultra / OS4.0.4.0（江南精简版）/ KernelSU / API 37**
- 其他机型和 ROM 尚未验证，欢迎提 Issue 反馈

## 下载

Releases 页面（推荐，含校验值）：

https://github.com/EarlChen945/SecondSpaceHotspotGuard/releases

v6.0 直链：
https://github.com/EarlChen945/SecondSpaceHotspotGuard/releases/download/v6.0/SecondSpaceHotspotGuard-v6.0.zip

SHA-256: 5eaf7d11ea49db2fbe5cfd6020a6e750d7e04b51982071abea209fd344009f69

## 安装

1. 到 [Releases](../../releases) 下载 `SecondSpaceHotspotGuard-v6.0.zip`
2. KernelSU / Magisk 管理器 → 模块 → 从本地安装 → 选择该 zip
3. 重启
4. 先手动开一次热点，之后正常切分身即可

## 停用 / 卸载

- 临时停用：在模块管理页关闭该模块的开关
- 彻底卸载：在模块管理页点卸载，或刷入模块自带的卸载流程

## 配置

配置文件：`/data/adb/ss_hotspot_guard/config`（首次启动从 `config.default` 复制），修改后下一轮轮询生效，也可重启手机生效。

| 项 | 默认 | 说明 |
|---|---|---|
| `POLL_INTERVAL` | 2 | 轮询间隔（秒），越小恢复越快、略增耗电 |
| `GUARD_SECONDS` | 60 | 用户切换后的守护窗口时长（秒），窗口内掉线自动拉起 |
| `ALWAYS_RESTORE` | false | 切换后是否无条件拉起热点（默认只在切换前热点开着时才恢复） |
| `ENABLE_CMD_FALLBACK` | true | binder 重试失败后是否用 stop/start 重置状态机 |
| `MAX_RETRY` | 3 | 单次恢复的最大尝试次数 |

## 文件说明

| 文件 | 作用 |
|---|---|
| `module.prop` | 模块元信息 |
| `service.sh` | 开机启动守护进程，防重复拉起 |
| `action.sh` | 模块页操作按钮：立即检测并恢复一次 |
| `uninstall.sh` | 卸载时清理 PID 与停止守护 |
| `config.default` | 默认配置模板 |
| `files/guard.sh` | 守护主逻辑：用户切换检测、守护窗口、自动恢复、手动关闭判定 |
| `files/ap.sh` | 热点状态检测与开关公共函数 |
| `files/diag.sh` | 诊断脚本，生成 `/sdcard/Download/secondspace_hotspot_diag.txt` |
| `files/hotspotctl.dex` | 热点控制 dex，来自 [0730aa/HotspotPlus](https://github.com/0730aa/HotspotPlus)（`bin/hotspotctl.dex`），在此致谢 |

## 日志与诊断

- 守护日志：`/data/adb/ss_hotspot_guard/logs/guard.log`（超过 4000 行自动轮转）
- 状态文件：`/sdcard/Download/分身热点保活状态.txt`
- 出问题在 root 下执行 `files/diag.sh`，把生成的 `secondspace_hotspot_diag.txt` 贴到 Issue（注意隐去账号等敏感信息）

## 源码一致性

仓库中的脚本与 `files/hotspotctl.dex` 与设备上实际运行的 v6.0 **逐字节一致**，
刷入包即由这些文件打包而成，源码与发布物同源。

## 致谢

- `files/hotspotctl.dex` 来自开源项目 [0730aa/HotspotPlus](https://github.com/0730aa/HotspotPlus) 的
  `bin/hotspotctl.dex`，本模块直接附带并致谢。

## 许可

仅用于个人学习与设备优化，请自行评估风险后使用。
