# Windows 系统盘深度清查与分梯队瘦身 · 书橱整理说明

原作者/分发来源：王博 / wblxr408。

- [王博 / wblxr408](https://github.com/wblxr408/skill-bookshelf)

## 安装与使用

单项包携带清单中的共享依赖。解压后运行 `python install.py --dest "~/.agents/skills" --only=windows-disk-deep-clean`。同名默认拒绝覆盖；显式 `--replace` 时先备份。Claude Code 将目标换为 `~/.claude/skills`；Codex 可通过 Junction 链接或目标 `~/.codex/skills` 使用。

运行条件：Windows 10/11 + Windows PowerShell 5.1+（全盘 Win32 扫描及软件/重复文件审计脚本仅需普通权限；系统级软件卸载与 Docker/WSL VHDX 压缩由生成的管理员脚本经 UAC 提权执行）。

## 特点与边界

- **两阶段强门禁**：先 100% 只读全盘清查输出固定 7 章四级风险报告，用户明确勾选授权后再按梯队执行。
- **内置 PowerShell 5.1 语法防坑规范**：涵盖保留自动变量 `$args`、空 `-ArgumentList`、UTF-8 BOM、Win32 `FindFirstFileExW` 跳过符号链接/OneDrive 云端占位、第三方 CLI 参数实测及 AST 交付校验。
- **红线保护与取证**：内置知识库、活跃服务数据库/模型、`C:\inetpub`、`C:\Windows\Installer` 保护红线，以及飞书/QQ/微信多账号与 Docker 活跃镜像取证规则。

## 许可

MIT（王博 / wblxr408 个人原创工作流技能）。
