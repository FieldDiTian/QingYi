<div align="center">
  <img src="Docs/Images/Icon.png" width="144" alt="叩文 Kouwen">
  <h1>叩文 · Kouwen</h1>
  <p>在 Mac 触控板上用力点按英文单词，查看语境释义和整句译文。<br>
  Force Click an English word on your Mac to see its meaning in context and a Chinese translation.</p>

[![GitHub Release](https://img.shields.io/github/v/release/FieldDiTian/QingYi?label=Download&color=007d77)](https://github.com/FieldDiTian/QingYi/releases/latest)
[![macOS](https://img.shields.io/badge/macOS-26%2B-293954)](Docs/Guide.md)

[下载最新版 · Download](https://github.com/FieldDiTian/QingYi/releases/latest)　·　[使用指南 · Guide](Docs/Guide.md)　·　[历史版本 · Releases](https://github.com/FieldDiTian/QingYi/releases)

</div>

## 开始使用 · Get started

下载 Release 中的 **Kouwen** 安装包，解压后将 **叩文.app** 放进应用程序目录。打开后，在英文单词上用力点按，无需选字。点星标保存双语例句，从菜单栏打开单词本。

从轻译升级时，先退出旧版。叩文沿用原来的设置、单词本和钥匙串。需要 Apple 芯片、macOS 26+ 和支持用力点按的触控板。发布包使用开发者签名，未经 Apple 公证，系统可能阻止启动。

Quit QingYi before upgrading. Unzip the release and move 叩文.app to Applications. Requires Apple silicon, macOS 26+ and a Force Touch trackpad. This development-signed build is not notarized.

## 翻译与隐私 · Translation and privacy

默认在本机用 Apple Intelligence 翻译，必要时回退到 Apple 翻译。可选云端模型或自定义接口。启用云端服务后，查词会发送词条和附近原文，截图留在本机。可在设置中关闭自动保存历史记录。

Translation runs locally by default. Optional cloud providers receive the term and source context. Screenshots stay on the Mac. You can disable local history.

## 项目结构 · Repository

| 目录 | 内容 |
| --- | --- |
| [Sources](Sources) | 菜单栏应用、取词、翻译和共享数据 · App, lookup, translation and storage |
| [Scripts](Scripts) | 构建、图标生成、签名和打包 · Build, icon, signing and packaging |
| [Tests](Tests) | 回归测试、样例和诊断工具 · Tests, fixtures and diagnostics |
| [Docs](Docs) | [使用指南](Docs/Guide.md) · [开发指南](Docs/Development.md) · [版本记录](CHANGELOG.md) |

「叩文」取意于[《礼记·学记》](https://zh.wikisource.org/zh-hans/禮記/學記)中以叩钟比喻问答的段落。
