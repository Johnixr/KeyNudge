# KeyNudge

**一个住在菜单栏里的快捷键教练：把你的鼠标习惯，变成键盘快捷键。**

[English →](README.md)

每当你用鼠标点击一个**本来有快捷键**的菜单项，KeyNudge 会默默记一笔。同一个菜单项点得多了，菜单栏就会出现一条未读提醒——点开一看：*「新建标签页」你已经用鼠标点了 5 次，试试 ⌘T。* 之后 KeyNudge 观察到你真的用上了这个快捷键，提醒会变成 **已学会** ✓。

可以理解为 [Key Promoter X](https://plugins.jetbrains.com/plugin/9792-key-promoter-x)，但作用于 **Mac 上的所有应用**，而不只是 IDE。

## 工作原理

- 通过 macOS 辅助功能 API 监听最前台应用的 `AXMenuItemSelected` 通知。
- 菜单项被激活时，读取它的标题、菜单路径和键位（`AXMenuItemCmdChar` 等属性）——这正是 macOS 在菜单里画出快捷键用的那份数据。
- 一个全局按键监视器提供两样东西：一个时间戳（用来区分这次菜单激活是键盘触发还是鼠标触发），和两个每日计数（总按键次数、快捷键组合次数）。
- 对**有快捷键**的菜单项的鼠标点击会累积；超过阈值（默认 3 次，可调）就生成一条提醒，菜单栏图标显示未读数。

## 隐私

这是一个与按键沾边的应用，所以规则必须严格而简单：

- **绝不读取、存储或记录任何字符内容。** 按键监视器只累加计数和更新时间戳，仅此而已。
- 会存储的内容：你点过的菜单项标题（如「文件 › 新建标签页」）、所属应用、次数。
- 全部数据只是本机的一个 JSON 文件：`~/Library/Application Support/KeyNudge/state.json`。任何数据都不会离开你的电脑，代码里没有任何网络请求。

## 安装

需要 macOS 14+。不需要 Xcode，Command Line Tools 即可。

```bash
git clone https://github.com/Johnixr/KeyNudge.git
cd KeyNudge
make install   # 构建、打包、ad-hoc 签名、拷贝到 /Applications
open /Applications/KeyNudge.app
```

首次启动时授予辅助功能权限（系统设置 › 隐私与安全性 › 辅助功能）。授权生效的一刻即开始追踪，无需重启。

> macOS 的辅助功能授权是按二进制发放的：重新编译后需要重新勾选。

## 开发

```bash
swift build    # 调试构建
swift test     # 单元测试（swift-testing，无需 Xcode）
make run       # 不打包直接跑在菜单栏
make app       # 产出 dist/KeyNudge.app
```

## 路线图

- [ ] App 图标
- [ ] 菜单之外的习惯提醒（窗口切换、标签页切换）
- [ ] 每周摘要（「你的快捷键使用率提升了 12%」）
- [ ] **Windows 移植——征集贡献者。** 思路可以整体平移（UI Automation + `InvokePattern`），但作者只有 Mac。有兴趣的话开个 issue，认领即可。

## 许可证

[MIT](LICENSE)
