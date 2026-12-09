---
name: windows-disk-deep-clean
description: >-
  Windows 系统盘（默认 C 盘）只读深度清查与分梯队授权瘦身全流程技能。
  在用户要求深度清理 C 盘/磁盘瘦身、排查 AI 重复写入文件、清查老旧记录、卸载不常用软件与残留、去重重复大文件或生成可审阅清理报告时触发。
  强制遵循“先只读审计出报告 → 用户逐项勾选授权 → 分梯队执行 + 管理员脚本交付 + 红线复验”两阶段闭环，并内置 Windows PowerShell 5.1 语法防坑铁律与可复用 Win32 高速扫描脚本。
---

# Windows 系统盘深度清查与分梯队瘦身

## 适用场景与触发条件

- **触发**：用户要求对 C 盘或指定 Windows 盘符进行深度清查、彻底瘦身、定位不明空间占用、排查 AI 工具（Codex/Antigravity/Claude/Cursor/Pi-Harness/Agnes 等）重复写入与历史膨胀、识别不常用软件与卸载残留、精确去重或清理微信/飞书/QQ/Docker/Conda/WSL 冗余。
- **不触发**：仅清理单个项目目录、普通代码重构、或非 Windows 系统。

---

## 核心铁律（不可违背）

1. **两阶段严格门禁（先审后删）**
   - **阶段一（深度清查）100% 只读**：严禁在用户明确授权前删除、移动、修改任何文件、注册表项、Docker 资源或已装软件。
   - **阶段二（授权执行）严格按勾选范围执行**：仅清理用户明确批准的梯队/条目；对用户声明的“保留软件/账号/文件”建立白名单并在脚本中显式排除。
2. **红线绝对保护**
   - 任何阶段不得删除红线对象（见 [分类口径与红线清单](./references/classification-and-redlines.md)），包括但不限于：个人知识库主库及运行时（如 `basic-memory`、`AppData\Roaming\uv\tools\basic-memory`）、后台服务正在加载的 SQLite/模型、Windows 安全补丁占位目录（如 `C:\inetpub`）、`C:\Windows\Installer`、`C:\ProgramData\Package Cache`（手动删）、`.ssh`、当前对话所在目录、用户个人源码/笔记/简历原件。
   - 动多账号应用（飞书/QQ/微信）或本地服务模型前，**必须先做配置/元数据取证**，禁止靠文件名或日期猜测保留哪一个。
3. **不重复计数原则**
   - 报告中每个文件/目录只能归入**一个主梯队**，总可释放空间必须严格去重核算；交叉关联项仅文字备注，不重复累加。
4. **Windows PowerShell 5.1 语法与工程铁律**
   - 写任何 `.ps1` 前必须遵守 [PowerShell 5.1 语法与防坑规范](./references/powershell-51-pitfalls.md)：
     - 禁止 `&&`/`||`、禁止用保留自动变量 `$args` 当函数参数、禁止给 `Start-Process -ArgumentList` 传空字符串或 `$null`；
     - 含中文的 `.ps1` 必须保存为 **UTF-8 with BOM** 且首部加 `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8`；
     - 大目录扫描必须用本技能自带的 Win32 `FindFirstFileExW` 脚本，禁止对百万级文件用 `Get-ChildItem -Recurse` 盲扫，且必须跳过 `ReparsePoint` 与 OneDrive 云端占位文件；
     - 涉及第三方卸载器/CLI（如 `nipkg.exe`、`winsdksetup.exe`）必须先查 `--help`/`help <subcmd>` 或注册表 `UninstallString` 原文，禁止凭记忆编造参数；
     - **交付给用户运行的任何脚本（尤其是管理员脚本）前，必须先跑 `[System.Management.Automation.Language.Parser]::ParseFile` 确认 0 语法错误。**
5. **严禁绕过权限边界**
   - 非管理员会话中遇到 `AccessDenied` 或需 UAC 的系统级卸载/VHDX 压缩，记录到清单并统一生成经过 AST 校验的管理员脚本 `admin_cleanup.ps1` 交由用户右键“以管理员身份运行”，绝不尝试提权绕过。

---

## 执行流程

### 阶段一：全盘只读深度清查与报告交付

1. **环境与盘符摸底**
   - 查看所有盘符（确认是否有 D/E 盘及已迁往非系统盘的软件）、`C:\` 根目录（含隐藏系统文件 `pagefile.sys`/`hiberfil.sys`）、当前是否管理员、回收站及个人知识库/重要服务（如 `basic-memory` / 计划任务中的后台守护服务）。
2. **并行只读采集（复用 `scripts/` 下脚本，输出统一落盘到本次对话 `scratch/`）**
   - 运行全盘 Win32 扫描：[scan_disk_fast.ps1](./scripts/scan_disk_fast.ps1)（产出 `dirs.csv`、`large_files.csv`、`pattern_dirs.csv`、`special_files.csv`）。
   - 运行软件与真实使用频次采集：[audit_apps_and_usage.ps1](./scripts/audit_apps_and_usage.ps1)（产出 `installed_apps.csv`、`appx_packages.csv`、`app_usage_switched.csv`、`startup_and_services.csv`、`docker_summary.txt`、`wsl_info.txt`）。
   - 运行用户区精确去重与旧文件扫描：[scan_duplicates_fast.ps1](./scripts/scan_duplicates_fast.ps1)（产出 `exact_duplicates.csv`、`backup_pattern_files.csv`、`old_large_user_files.csv`）。
3. **热点深钻与取证**
   - 基于上述 CSV 逐一钻取 Top 空间大户（`AppData`、`anaconda3`/Python、`Docker`、`.codex`/`.gemini`/`.claude`/`.cache`、`Documents`、通讯软件目录、`Program Files`/`ProgramData`、`WSL`）。
   - 对 AI 工具专项核查：历史会话/可视化/生图、多份物理拷贝 Skills、多套无头 Chromium、AI 路径 Bug 目录（如 `C:\mnt`、`C:\wsl.localhost`）、更新器残包 `*-updater`、项目内可重建 `target`/`node_modules`/`.venv`。
   - 对软件专项核查：用 `AppSwitched` 切换次数 + 最新修改日期 + 非系统盘目录交叉比对，区分“僵尸卸载残留”与“已装但极少使用/重复安装软件”。
4. **严格按固定结构输出清查报告**
   - 必须完全遵循 [标准清查报告模板](./references/report-template.md) 的 **七大章节 + 四级风险梯队 + 红线清单 + Mermaid 图表 + 原始 CSV 附件索引**。
   - 输出报告后**停止并等待用户审阅勾选**，明确提示需要用户拍板的保留边界。

---

### 阶段二：按用户授权分梯队执行、提权脚本与复验

仅在用户明确回复授权范围后启动：

1. **执行前精准取证（防误删门禁）**
   - **多账号软件**：按 [分类口径与红线清单](./references/classification-and-redlines.md) 核验飞书账号哈希↔租户域名映射、QQ 主副号活跃日期、微信主副号路径。
   - **Docker 时间窗口**：用 `docker inspect` 核对容器 `StartedAt`/`FinishedAt` 与镜像 `CreatedAt`，精准构造保留 ID 集合。
   - **重复合集目录**：对声称“去重/整理版”的下载包，先与原笔记目录做 SHA-256 比对，仅删经哈希证实重复的文件，保住唯一文件。
   - **运行中进程**：检查锁定缓存的进程，明确不强杀用户指定保留的活跃 IDE/AI 宿主。
2. **分梯队顺序执行（保证每梯队释放空间可精确核算）**
   - 依次执行第一梯队 → 第二梯队 → 第三、四梯队（优先调用官方 CLI 清理如 `uv cache clean`、`conda clean --all -y`、`npm cache clean --force`、`go clean -cache -modcache`、`dotnet nuget locals all --clear`、`pip cache purge`、`Remove-AppxPackage`，大目录删除使用 `cmd /c rd /s /q` 提速并记录逐项释放 MB 与 `DELETED / PARTIAL/LOCKED` 状态）。
   - 全程写入分梯队日志文件（`cleanup_tier*.log`）。
3. **生成并校验管理员提权脚本（如存在需 UAC 的系统级项）**
   - 汇总全部需管理员权限的官方卸载器命令（已通过注册表与 `help` 实测校验参数）、无卸载器的 `Program Files`/`ProgramData` 残留以及 Docker/WSL `.vhdx` 的 `wsl --shutdown` + `diskpart compact vdisk` 流程，生成 `admin_cleanup.ps1`。
   - 强制保存为 **UTF-8 with BOM** 并执行 AST 语法解析校验，确认 `AST Parse Errors: 0` 后再提供一行管理员执行命令。
4. **最终核验与交付（截止条件）**
   - 复测 `Get-PSDrive` 前后精确占用与释放 GB；
   - 抽检关键大去重项确实已留一删余；
   - 对全部红线与用户声明保留项逐条 `Test-Path` 复验，确保 **100% 完好**；
   - 输出清晰战果总表、各梯队日志链接、红线复验结果与管理员脚本执行指引。
