# HumanTrainer for Mac · 能工智人训练器

## 简体中文

拖动 Claude 大小姐移动小窗，点她或倒计时展开面板。右上角的 **EN / 中文** 随时切换语言，训练进度和选项顺序保持不变。用户自己写的训练目标保留原文。右键桌宠打开设置，菜单栏可切换纯计时条、隐藏或退出。

点播放键启动专注。弧形刻度显示当前阶段的进度，计时条下的四段灯显示轮次。每轮默认专注 25 分钟后短休 5 分钟，每完成 4 轮长休 15 分钟。休息自动开始，下一轮由你启动。提前结束记录已用时长，不计入完整轮次。睡眠或退出不会暂停时钟，离开前可以手动暂停。退出后没有提示音。

可选的专注抽查每 5 分钟触发一次。30 秒内点击对勾回应，否则触发提示。暂停和休息期间不抽查。挥鞭特效和声音可以分别关闭。

内置 18 道中英文练习题，优先重练错题。桌面端离线运行，不读取其他应用的内容。训练记录保存在本机用户偏好里，和浏览器存档分开。AI 出题、经验和成就保留在网页版。

## English

Drag Claude to position the widget. Click her or the countdown to open the panel. Use **EN / 中文** in the top right to switch languages without losing your progress or reshuffling answers. Your own goal text stays as written. Right-click Claude for settings. The menu bar lets you hide the companion, switch to the timer alone or quit.

Press Play to start. The arc shows progress through the current phase. Four lights indicate the current round. By default, each 25-minute session leads to a 5-minute break. Every fourth completed round gives you a 15-minute break. Breaks start automatically. You start each new session yourself. Ending early saves elapsed time without counting a full round. The clock keeps running during sleep and after quitting. Pause before stepping away. Sounds only play while the app is open.

Optional check-ins appear every five minutes during focus. Click the checkmark within 30 seconds to respond. You can control sound and whip effects separately.

All 18 practice questions include Chinese and English explanations. Missed questions come first. The app works offline and does not inspect other apps. It saves progress in macOS user preferences, separately from the web edition. AI exercises, XP and achievements are available in the web edition.

## 构建 / Build

在 macOS 上安装 Xcode 命令行工具和 Node.js，从仓库根目录运行以下命令。脚本先运行测试，再为当前架构打包。应用采用本地签名，未经过 Apple 公证。

On macOS, install Xcode Command Line Tools and Node.js, then run the following from the repository root. This tests and builds for the current architecture. The app is ad hoc signed and has no Apple notarization.

```sh
./macos/build.sh
open dist/HumanTrainer-Mac.zip
```

代码使用 MIT。角色插图仅供非商业使用。Code is MIT licensed. Character art is for noncommercial use only. [素材署名 / Art credits](../assets/CREDITS.md)
