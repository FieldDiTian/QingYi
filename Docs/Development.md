# 开发指南 · Development

从仓库根目录运行以下命令。Run from the repository root.

```sh
./Scripts/build.sh
./Tests/run.sh
./Scripts/package.sh
```

构建产物写入 .build，发布包写入 dist。打包需要有效的 Apple Development 签名。

## 实现 / Implementation

监听器仅处理鼠标和触摸事件。借鉴 [Peek](https://github.com/Udhay-Adithya/peek/tree/337053e50642b399126f2b77ecaa8f40c0d6be6e/App/Peek/Triggers) 的双信号设计，私有 MultitouchSupport 默认设备单指压力偏移 52，阈值 350，按下后 500 ms 内移动不超过 8 点。Finder 不触发。系统升级后要复测。原始压力不等于系统第二级事件。

The event listener combines a click and raw pressure from the default device. This private API can change. The translation worker exits on dismissal. It reads up to 160 UTF-16 units per side via AX or captures a local 1240 × 160 point region in memory for single-line Vision OCR. Apple Translation and Foundation Models run locally. Screen images stay local. Only explicitly selected cloud engines send text to an API. No model runs inside the listener.

优先用 Apple Intelligence 翻译整句，再对齐重压词义。模型不可用或输出失败时才使用英中语言包。OCR 可能截断跨行原文，识别失败时不弹窗。仅在本机 macOS 27.2.1 验证。

## 构建和验证 / Build and test

- `./Scripts/install.sh` 退出旧版本后重新编译并安装至用户应用目录。Quit first, then rebuild and install.
- `./.build/listen --test` 检查时间和位移。Timing and movement tests.
- `./.build/listen --diagnose` 打印按下坐标及压力，勿与安装版同时运行。Logs pressure and click coordinates.
- `./.build/listen --replay` 在当前鼠标位置模拟一次按下和一组压力样本。Simulates pressure, not a physical gesture.
- `./.build/worker 520 154 --show` 指定屏幕坐标显示翻译。Omit --show to print raw extraction.
- `bash Tests/Tools/matrix.sh` 会打开样例、临时截取主屏，用 Vision 定位 account 再测试取词。空坐标表示无结果。测试定位与 OCR 有相关性，不能作为独立准确率。The fixture matrix tests coordinates only, using Vision to locate the target.

## 发布 · Releases

`Scripts/Version.env` 是安装和打包共用的版本号来源。更新 VERSION 和 BUILD 后运行 `./Tests/run.sh` 和 `./Scripts/package.sh`，核对 dist 中的安装包与 SHA256SUMS。将对应提交标为 `v$VERSION`，在 GitHub Releases 上传这两个文件并附上更新记录。不要覆盖旧版本。

Update VERSION and BUILD in `Scripts/Version.env`. Run the tests and package script, tag the matching commit, then publish the versioned ZIP and SHA256SUMS as release assets. The app opens the latest release page on request. It does not install updates automatically.
