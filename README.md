# 轻译 · QingYi

Force Click an English word to see its Chinese meaning and the translated sentence. No selection or API key required.

[Download for Apple silicon](https://github.com/FieldDiTian/QingYi/releases/latest) · [下载轻译](https://github.com/FieldDiTian/QingYi/releases/latest)

![QingYi in Safari](preview.png)

## 安装 · Installation

解压后将轻译.app 拖入应用程序。需要 Apple 芯片、macOS 26 或以上、支持用力点按的触控板和已下载的英中语言包。发布包使用临时签名，未经 Apple 公证，系统可能阻止打开。也可用 Xcode 27 工具链运行 `./install.sh` 本地构建。

Unzip and move the app to Applications. Requires Apple silicon, macOS 26+, a Force Touch trackpad and downloaded English and Simplified Chinese translation languages. Tested on macOS 27.2.1. The build is ad hoc signed and not notarized. Gatekeeper may block it. To build locally with Xcode 27, run `./install.sh`. Use `./package.sh` to create a release ZIP.

Apple Translation handles words and sentences. Apple Intelligence adds context when available. Acronyms may be ambiguous or misread. An isolated LFJ remained undefined in testing. ASIDE was interpreted as an English word.


打开 `~/Applications/轻译.app`。菜单栏出现对话气泡后，在英文上单指用力点按。无需选字或快捷键。点扬声器朗读，点外部、滚动或按 Esc 关闭。菜单可退出或进入触控板设置。没有安装登录项。

Open `~/Applications/轻译.app`. Force Click an English word. The speaker reads it aloud. Click away, scroll or press Esc to close. Use the menu bar bubble to quit. Launch manually after login.

## 系统设置 / System settings

系统设置 → 触控板 → 光标与点按，保持用力点按与触觉反馈开启。如遇双弹窗，可把查询与数据检测器改为“关闭”，日期和地址等系统检测也会受影响。退出轻译不会更改系统设置。要恢复，退出后将这项改回“单指用力点按”。若系统询问权限，输入监控用于按下检测，辅助功能用于文本定位，屏幕录制用于局部 OCR。

System Settings → Trackpad → Point & Click. Leave Force Click and haptic feedback on. To avoid two popups, turn off Look up & data detectors. This also affects date and address gestures. To restore, quit and select Force Click with One Finger. Input Monitoring, Accessibility and Screen Recording may be required.

## 实现 / Implementation

监听器仅处理鼠标和触摸事件。借鉴 [Peek](https://github.com/Udhay-Adithya/peek/tree/337053e50642b399126f2b77ecaa8f40c0d6be6e/App/Peek/Triggers) 的双信号设计，私有 MultitouchSupport 默认设备单指压力偏移 52，阈值 350，按下后 500 ms 内移动不超过 8 点。Finder 不触发。系统升级后要复测。原始压力不等于系统第二级事件。

The event listener combines a click and raw pressure from the default device. This private API can change. The translation worker exits on dismissal. It reads up to 160 UTF-16 units per side via AX or captures a local 1240 × 160 point region in memory for single-line Vision OCR. Apple Translation and Foundation Models run locally. No clipboard access, external API or stored lookup history. No model runs inside the listener.

需要本机英中语言包。本机模型可用时补充语境释义。OCR 可能截断跨行原文，识别失败时不弹窗。仅在本机 macOS 27.2.1 验证。

## 构建和验证 / Build and test

- `./install.sh` 退出旧版本后重新编译并安装至用户应用目录。Quit first, then rebuild and install.
- `./listen --test` 检查时间和位移。Timing and movement tests.
- `./listen --diagnose` 打印按下坐标及压力，勿与安装版同时运行。Logs pressure and click coordinates.
- `./listen --replay` 在当前鼠标位置模拟一次按下和一组压力样本。Simulates pressure, not a physical gesture.
- `./worker 520 154 --show` 指定屏幕坐标显示翻译。Omit --show to print raw extraction.
- `bash matrix.sh` 会打开样例、临时截取主屏，用 Vision 定位 account 再测试取词。空坐标表示无结果。测试定位与 OCR 有相关性，不能作为独立准确率。The fixture matrix tests coordinates only, using Vision to locate the target.
