# DbVisualizer 中文化补丁

这是一个面向 DbVisualizer 26.x 的本地中文化补丁工具。项目不包含 DbVisualizer 官方文件，也不分发修改后的 `dbvis.jar`；它只提供翻译表和脚本，由用户在自己本机已安装的 DbVisualizer 上生成本地补丁。

> 当前项目处于 alpha 阶段，已覆盖主要菜单和一批高频配置界面。仍会有部分英文，欢迎按实际界面继续补翻译。

## 当前状态

- 已验证 DbVisualizer 26.1.1 使用 `dbvis-actions.xml` 定义菜单/动作文本。
- 已验证 `dbvis-texts.properties` 通过 Java `ResourceBundle` 加载，补充 `dbvis-texts_zh_CN.properties` 后可以作为中文资源候选。
- 当前翻译范围是第四版：覆盖 `dbvis-actions.xml` 中 790 个菜单、右键菜单、工具栏动作和常用入口；同时补充 668 条 `dbvis-texts_zh_CN.properties` 文案，包含弹窗、标签、按钮、导入向导、元数据缓存、检查更新、部分 AI 面板、导出设置、连接属性、SQL 格式化、SSH 配置和工具属性分类。

## 使用方式

先关闭 DbVisualizer，然后在 PowerShell 中进入本仓库目录，并运行：

```powershell
.\scripts\Install-DbVisualizerZhPatch.ps1 -DbVisHome E:\DbVisualizer\DbVisualizer26
```

如果只想预览会改多少项：

```powershell
.\scripts\Install-DbVisualizerZhPatch.ps1 -DbVisHome E:\DbVisualizer\DbVisualizer26 -WhatIfOnly
```

回退到安装补丁前的 `dbvis.jar`：

```powershell
.\scripts\Restore-DbVisualizerJar.ps1 -DbVisHome E:\DbVisualizer\DbVisualizer26
```

如果你的 DbVisualizer 安装在其他目录，请把 `-DbVisHome` 改成自己的安装目录，例如 `D:\Apps\DbVisualizer`。

## 开源注意

开源时不要提交任何 DbVisualizer 安装包、`dbvis.jar`、官方 `dbvis-actions.xml` 或完整英文资源文件。仓库只应该包含：

- 翻译表
- 补丁脚本
- 说明文档
- 用户自己运行后生成的本地备份不要提交

## 免责声明

本项目与 DbVis Software AB 或 DbVisualizer 官方无关。请在遵守 DbVisualizer 软件许可的前提下使用本工具。本项目不提供、不包含、不支持任何破解、绕过授权或许可证生成能力。

## 目录

- `translations/actions.zh-CN.csv`：按 action id 翻译菜单/按钮/动作文本。
- `translations/term-dictionary.zh-CN.csv`：用于从安装包自动生成动作翻译的术语词典。
- `translations/texts.zh-CN.properties`：按资源 key 翻译弹窗、标题、标签等文本。
- `scripts/Update-ActionTranslations.ps1`：从本机 `dbvis.jar` 抽取 action 文案，并根据术语词典更新翻译表。
- `scripts/Update-TextTranslations.ps1`：从本机 `dbvis.jar` 抽取文本资源并生成候选翻译。注意：候选内容需要人工筛选，避免中英混排的粗糙机翻直接进入正式包。
- `scripts/Install-DbVisualizerZhPatch.ps1`：安装中文化补丁。
- `scripts/Restore-DbVisualizerJar.ps1`：从最近备份恢复。

## 翻译原则

- 优先翻译短文本、菜单项、按钮、标题、标签和常见弹窗。
- 对长段说明、复杂 HTML、带续行符的文案先保留英文，等人工确认后再补。
- 必须保留 `{0}`、`{1}`、HTML 标签、转义字符和换行续写格式。
- 不追求一次性全量机翻，先保证界面可用、稳定、可回退。
