# 贡献说明

感谢你愿意帮助改进 DbVisualizer 中文化补丁。

## 翻译规则

- 优先翻译短文本、菜单项、按钮、标题、标签和常见弹窗。
- 不要直接提交粗糙机翻，尤其是长段说明和复杂 HTML。
- 保留 `{0}`、`{1}`、HTML 标签、转义字符和换行续写格式。
- SQL、JDBC、DDL、DML、JOIN、WHERE 等技术术语按常见中文技术表达保留或半保留。
- 如果不确定某条文案出现在哪里，可以先保留英文。

## 文件说明

- `translations/actions.zh-CN.csv`：菜单、右键菜单、工具栏动作。
- `translations/texts.zh-CN.properties`：弹窗、标签、按钮、提示等资源文案。
- `translations/term-dictionary.zh-CN.csv`：用于生成候选翻译的术语词典。

## 本地验证

关闭 DbVisualizer 后运行：

```powershell
.\scripts\Install-DbVisualizerZhPatch.ps1 -DbVisHome E:\DbVisualizer\DbVisualizer26
```

回退：

```powershell
.\scripts\Restore-DbVisualizerJar.ps1 -DbVisHome E:\DbVisualizer\DbVisualizer26
```

提交前请确认仓库里没有 `dbvis.jar`、安装包、备份文件或 DbVisualizer 官方原始资源文件。

