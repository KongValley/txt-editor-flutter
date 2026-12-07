# TXT 编辑器（Android & Windows PC / Flutter）

一款同时面向 Android 手机与 Windows PC 桌面的纯文本（`.txt`）编辑器，基于 Flutter 3 + Material 3 与原生平台通道（Android Kotlin / Windows Win32 C++）构建。

## 核心特性

- **双端原生文件与编码集成**
  - **Android 手机端**：通过 Storage Access Framework (`ACTION_OPEN_DOCUMENT` / `ACTION_CREATE_DOCUMENT`) 原位读写本地或云盘文件，支持从微信/QQ/文件管理器直接打开或分享进入编辑器。
  - **Windows PC 端**：调用原生资源管理器文件打开/保存对话框（`IFileOpenDialog` / `IFileSaveDialog`），支持**拖拽 `.txt` 文件到窗口打开**、命令行参数/双击打开、`Ctrl` 快捷键与在资源管理器中定位文件。
  - **多编码与换行符支持**：自动识别并手动切换 `UTF-8`、`UTF-8 BOM`、`GB18030 / GBK`、`UTF-16 LE`、`UTF-16 BE`、`Big5 繁体`、`Shift-JIS`、`ISO-8859-1`（Android 通过 JVM Charset，Windows 通过 Win32 代码页 `54936 / 936 / 950 / 932` 原生转换），支持“按编码重新解码”与“转换保存编码”及 `LF / CRLF / CR`。
- **一键排版与繁转简（TXT 小说整理）**
  - **繁体一键转简体（基于 OpenCC）**：支持通用繁转简、台湾繁体转大陆简体（含用词习惯）、香港繁体转简体三种标准，支持工具栏一键转换、选中文本转换、`Ctrl+Shift+T` 快捷键、或在“一键排版”中同步执行，并支持随时撤销。
  - 内置“小说阅读（推荐）/ 紧凑小说 / 修复硬断行 / 顶格空行纯文本”预设，支持统一首行缩进（`　　`）、清理多余空行与网页零宽字符、自动识别章节标题顶格并在章前留空、可选智能合并错误硬断行与英文省略号规范，并支持仅排版选中文本与一键撤销。
- **移动端 & 桌面端专属交互**
  - **PC 桌面工具栏与快捷键**：`Ctrl+N` 新建、`Ctrl+O` 打开、`Ctrl+S` 保存、`Ctrl+Shift+S` 另存为、`Ctrl+Z / Y` 撤销重做、`Ctrl+F` 查找、`Ctrl+H` 查找替换、`Ctrl+Shift+F` 一键排版、`Ctrl+G` 跳转行、`Ctrl++ / -` 缩放字号、`Tab / Shift+Tab` 缩进。
  - **手机键盘上方快捷栏**：撤销/重做、Tab 缩进/反缩进、单字微调 `◀`/`▶`、行首/行尾、成对符号插入与选中包裹（`“”`、`「」`、`（）`、`()`、`[]`、`{}`）、一键排版与收起键盘。
  - 查找与替换面板：支持实时高亮、匹配计数、大小写敏感、全词匹配、正则表达式（含 `$1` 捕获组替换）、上一处/下一处跳转。
  - 编辑/阅读模式切换、同步行号栏、自动换行/横向滚动、5 套护眼配色主题与自动草稿恢复。

## 常用命令

```bash
flutter pub get
flutter analyze
flutter test
flutter build windows --debug
flutter build apk --debug
```
