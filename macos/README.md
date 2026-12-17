# HumanTrainer for Mac · 能工智人训练器

## 简体中文

拖动 Claude 大小姐移动小窗，点她或倒计时展开面板。右上角的 **EN / 中文** 随时切换语言，训练进度和选项顺序保持不变。用户自己写的训练目标保留原文。右键桌宠打开设置，菜单栏可切换纯计时条、隐藏或退出。

点播放键启动专注。弧形刻度显示当前阶段的进度，计时条下的四段灯显示轮次。每轮默认专注 25 分钟后短休 5 分钟，每完成 4 轮长休 15 分钟。休息自动开始，下一轮由你启动。提前结束记录已用时长，不计入完整轮次。睡眠或退出不会暂停时钟，离开前可以手动暂停。退出后没有提示音。

可选的专注抽查每 5 分钟触发一次。30 秒内点击对勾回应，否则触发提示。暂停和休息期间不抽查。挥鞭特效和声音可以分别关闭。

内置 18 道中英文练习题，优先重练错题。桌面端默认离线运行，不读取其他应用的内容。训练记录保存在本机用户偏好里，和浏览器存档分开。AI 出题、经验和成就保留在网页版。

### 对话与资料

点大小姐，打开 **对话 → 聊天 → 试说一句**。气泡会自动消失，聊天页保留最近一条回复。问「刹车距离」即可试用离线问答。应用按关键词先查你的笔记，再查内置题库。没有命中时，会从语料库取一句台词。

- **发言** 可开关桌面气泡和系统语音朗读。朗读默认关闭，启用时还需打开顶部声音开关。主动鼓励默认至少间隔 10 分钟，可选 5、10、15、30、60 分钟或仅手动。暂停、休息、隐藏或仅显示计时条时停止主动鼓励。手动提问和预览会重新计算间隔。计时铃声和抽查独立设置。
- **资料** 中每行写一句台词或一条知识笔记，也可追加 UTF-8 的 `.txt` 或 `.md`，然后点 **保存资料**。中英文台词分开编辑，知识库共用，每区最多 256 KiB。备份时复制本机明文文件 `~/Library/Application Support/HumanTrainer/library.json`。请勿在这里填写密钥。
- **接口** 可选择 OpenAI 兼容的 Chat Completions 或 Anthropic Messages。填写完整 HTTPS 地址（含接口路径）、模型 ID 和 API Key，打开 **使用语言模型** 并点 **保存配置**。本机回环地址也支持 HTTP 和无密钥服务。密钥存放在 macOS 钥匙串，**清除配置** 会一并删除密钥。
- 模型默认关闭。开启后每次仅发送当前问题和角色提示，不带历史对话。另行开启 **提问时附带匹配的资料** 后，最多随问题发送两段匹配内容，每段最多 400 字符。**主动鼓励也使用模型** 单独开启，只发送固定提示，不包含笔记或训练目标。服务商可能按调用计费。接口失败时自动使用本地回复。

## English

Drag Claude to position the widget. Click her or the countdown to open the panel. Use **EN / 中文** in the top right to switch languages without losing your progress or reshuffling answers. Your own goal text stays as written. Right-click Claude for settings. The menu bar lets you hide the companion, switch to the timer alone or quit.

Press Play to start. The arc shows progress through the current phase. Four lights indicate the current round. By default, each 25-minute session leads to a 5-minute break. Every fourth completed round gives you a 15-minute break. Breaks start automatically. You start each new session yourself. Ending early saves elapsed time without counting a full round. The clock keeps running during sleep and after quitting. Pause before stepping away. Sounds only play while the app is open.

Optional check-ins appear every five minutes during focus. Click the checkmark within 30 seconds to respond. You can control sound and whip effects separately.

All 18 practice questions include Chinese and English explanations. Missed questions come first. The app works offline and does not inspect other apps. It saves progress in macOS user preferences, separately from the web edition. AI exercises, XP and achievements are available in the web edition.

### Chat and library

Click Claude and open **Chat → Chat → Preview**. The bubble fades away and the panel keeps the latest reply. Try asking about “stopping distance” offline. Keyword search checks your notes first, then the built-in exercises. When nothing matches, Claude picks a local line.

- **Timing** controls bubbles and optional system speech. Read aloud is off by default and needs sound enabled in the header. Automatic encouragement has a 10-minute minimum interval by default. Choose 5, 10, 15, 30 or 60 minutes, or Manual only. Pausing, taking a break, hiding Claude or using the timer alone stops encouragement. Questions and previews reset the interval. Timer sounds and check-ins are independent.
- **Library** accepts one line or note per row. Type directly or append UTF-8 `.txt` or `.md` files, then click **Save library**. Chinese and English lines are separate. Both languages share the knowledge base. Each section holds up to 256 KiB. Back up the plain text file at `~/Library/Application Support/HumanTrainer/library.json`. Keep keys out of this file.
- **API** supports OpenAI-compatible Chat Completions and Anthropic Messages. Enter the full HTTPS endpoint including the path, model ID and API key. Enable **Use language model** and click **Save**. Local loopback services can use HTTP and omit the key. The app stores keys in macOS Keychain. **Clear** removes the saved key and configuration.
- Model access is off by default. Each request includes a role prompt and the current question. No chat history is sent. **Include matches when asking** adds up to two matching excerpts of at most 400 characters each. **Generate nudges with AI** sends a fixed prompt without notes or training goals. Both options are off by default. Provider charges may apply. API errors fall back to local replies.

## 构建 / Build

在 macOS 上安装 Xcode 命令行工具和 Node.js，从仓库根目录运行以下命令。脚本先运行测试，再为当前架构打包。应用采用本地签名，未经过 Apple 公证。

On macOS, install Xcode Command Line Tools and Node.js, then run the following from the repository root. This tests and builds for the current architecture. The app is ad hoc signed and has no Apple notarization.

```sh
node macos/mock-test.cjs  # 本机模拟接口 / Loopback test with dummy credentials
./macos/build.sh
open dist/HumanTrainer-Mac.zip
```

代码使用 MIT。角色插图仅供非商业使用。Code is MIT licensed. Character art is for noncommercial use only. [素材署名 / Art credits](../assets/CREDITS.md)
