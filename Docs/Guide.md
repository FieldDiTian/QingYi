# 叩文 · Kouwen

![叩文设置](Images/settings-preview.png)

## 安装 · Installation

解压后将叩文.app 拖入应用程序。需要 Apple 芯片、macOS 26 或以上、支持用力点按的触控板和已下载的英中语言包。本地构建使用开发者签名，未经 Apple 公证，系统可能阻止打开。也可用 Xcode 27 工具链运行 `./Scripts/install.sh` 本地构建。

Unzip and move the app to Applications. Requires Apple silicon, macOS 26+, a Force Touch trackpad and downloaded English and Simplified Chinese translation languages. Tested on macOS 27.2.1. The local build is development signed and not notarized. Gatekeeper may block it. To build locally with Xcode 27, run `./Scripts/install.sh`. Use `./Scripts/package.sh` to create a release ZIP.

By default, Apple Intelligence translates the full sentence first. Chinese tokenization and a second model call align the marked English span with its contextual meaning. Apple Translation is a fallback. Acronyms may be ambiguous or misread. An isolated LFJ remained undefined in testing. ASIDE was interpreted as an English word.


打开 `~/Applications/叩文.app`。菜单栏出现对话气泡后，在英文上单指用力点按。无需选字或快捷键。点扬声器朗读，点外部、滚动或按 Esc 关闭。菜单可退出或进入触控板设置。「设置 → 查词 → 登录时启动叩文」默认关闭。开启后，下次登录 macOS 时会自动启动。如果系统提示需要批准，请打开「系统设置 → 通用 → 登录项与扩展」。

Open `~/Applications/叩文.app`. Force Click an English word. The speaker reads it aloud. Click away, scroll or press Esc to close. Use the menu bar bubble to quit. Launch at Login is off by default. Enable it in Settings → 查词. If macOS requests approval, open System Settings → General → Login Items & Extensions.

## 单词本与翻译引擎 · Vocabulary and engines

菜单栏 → 单词本可搜索词条、语境释义和双语例句。相同词条与原句再次查询时会更新记录。设置中可以关闭自动保存，仍可在翻译卡片点星标手动收藏。清除未收藏记录会保留星标。记录存放于本机 `~/Library/Application Support/QingYi/History.sqlite`，未单独加密。

Settings → 翻译引擎 selects Apple Intelligence (default), Apple 翻译 (local language pack only), a cloud preset or a custom Chat Completions endpoint. Select the provider, paste its API key and click 完成. The model ID is editable. Keys are stored separately in macOS Keychain. Cloud requests send the term and source context to the selected provider and may incur API charges. No screenshot or history is sent. The local notebook saves successful translations by default. Turn off automatic saving for manual starring only.

预设包含 OpenAI、Claude、Gemini、DeepSeek、通义千问、Kimi、智谱 GLM、豆包、腾讯混元、MiniMax、Grok、Mistral 和 OpenRouter。模型下拉框可直接输入其他模型 ID。通义和 Kimi 请选择与密钥一致的区域。豆包可填写已开通的推理接入点 ID。

自定义接口支持 OpenAI Chat Completions 格式。可填 HTTPS 基础地址（含版本路径）或完整 /chat/completions 地址。例：本机 Ollama 可填 `http://127.0.0.1:11434/v1` 和已安装的指令模型名。仅本机允许 HTTP 和空密钥。切换到其他地址需重新填写密钥。模型必须能按指令输出 meaning 和 translation 两个 JSON 字段。

Custom endpoints use non-streaming Chat Completions with Bearer authentication. Only loopback addresses allow HTTP and optional authentication. A saved custom key is bound to the normalized URL. Switching providers does not send an API request.

OpenAI 使用 Responses API，Claude 使用 Messages API。选择云端服务后，查词会将词条和原文上下文发送给该服务商，可能产生费用。使用相应平台的 API 密钥，可修改模型 ID。密钥保存在钥匙串，切换引擎不清除密钥。删除当前密钥会切回本地。网络错误不会自动切换到其他云端服务。

## 系统设置 / System settings

通过菜单栏「版本与下载…」打开最新发布页。菜单栏提供三种模式，选择会保存。仅叩文会临时关闭系统单指查询和数据检测器，切到仅系统查询、同时显示或从菜单正常退出时恢复。若意外退出，请在“触控板 → 光标与点按”手动恢复单指查询。三指拖移和触觉反馈保持原设置。

Choose Kouwen only, Native only, or Both from the menu bar. Kouwen only temporarily disables the global Force Click lookup preference, including data detectors. Switching modes or quitting normally restores it. After a crash, restore it in Trackpad settings. Both places the translation beside the detected lookup window or estimates its bounds when unavailable. Very small screens may still show overlap.

安装更新后可能需要重新授权屏幕录制。Recheck Screen Recording after updating. Run `cat Sources/Lookup/Layout.swift Tests/layout-test.txt | swift -` to test positioning.

### 首次使用与设置 · Setup

首次打开叩文时可在引导中允许屏幕取词。如果跳过，第一次需要 OCR 时会申请一次。拒绝后不会每次查词都弹窗。打开菜单栏的「设置…」可检查状态并进入系统设置。系统要求时请退出并重新打开叩文。安装签名变化可能使旧授权失效。

The welcome window and Settings show the current access state. The first lookup requiring OCR requests access once if setup was skipped. Only a local crop goes through a pipe to the OCR worker. Local builds prefer Apple Development signing. Keep the same signing identity across updates.

### 仅叩文 · Kouwen only

部分应用可能在系统查词关闭后仍弹出原生面板。启用辅助功能后，叩文尝试通过 AXCancel 关闭指针附近、词条与当前查询完全匹配的原生查询浮窗。无法确认词条时会保留原窗。仅系统和双窗模式不执行此操作。

With Accessibility permission, Kouwen only mode checks for a nearby native popover whose web content matches the word. It leaves unrecognized popovers alone. Apps with different accessibility trees can still show two panels.
