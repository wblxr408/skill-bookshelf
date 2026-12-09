# 四级分类口径、专项取证规则与红线保护清单

## 一、四级风险梯队分类口径（严格不重复计数）

- **🟢 第一梯队（几乎零风险纯垃圾与缓存）**
  - 开发包/编译缓存：`AppData\Local\uv\cache`、`AppData\Local\pnpm\store` & `pnpm-cache`、`anaconda3\pkgs`、`npm-cache`/`.npm`、`vscode-cpptools`、`go\pkg` & `go-build`、`.nuget\packages`、`AppData\Local\pip`、`.m2`/`.gradle`、`Pub\Cache`、`electron`/`node-gyp`/`electron-builder`、`.triton\cache`。
  - 浏览器/编辑器/通讯缓存与日志：Edge/Chrome `Service Worker`/`Cache`/`Code Cache`、`AppData\Local\Temp`、VS Code `WebStorage`/`Crashpad`/`CachedExtensionVSIXs`/`CachedData`、微信 `xwechat\log` & `cache`、QQ/QQEX `Partitions`/`Service Worker`/`Code Cache`、企微 `upgrade`、Codex UWP `web` 缓存、VPN 纯日志、`CrashDumps`、回收站。
  - 更新器死包与旧壳：`ProgramData\NVIDIA Corporation\NVIDIA App\UpdateFramework`、`AppData\Local\*-updater`、Squirrel 旧版 `app-*` & `packages`、`LarkShell\update`、`GoogleUpdater`、`Downloads` 已安装 `.exe`/`.msi` 及 `.crdownload` 残缺包、驱动解压残包、`BaiduNetdiskTmp` 重复临时文件。
  - AI 路径 Bug 与回滚幽灵：`codex-primary-runtime.previous-*`、旧版 daemon releases、`C:\mnt`、`C:\wsl.localhost`、根目录空壳残留与散落 `.bak`/`.backup` 副本。

- **🟡 第二梯队（AI 重复写入 / Docker / 构建产物 / 沉睡环境 / 精确重复）**
  - Docker 虚拟盘（`docker_data.vhdx`）中超期未运行镜像、停止容器、Build Cache 与无主卷（清理后需管理员 `compact vdisk` 缩盘）。
  - AI 历史沉淀：跨工具镜像会话（如 `Pi-Harness\universal-sessions`）、`.codex\archived_sessions` / `visualizations` / `sessions` / `generated_images` / `artifacts` / `skill-runtimes` / `config.json` 未引用的旧模型副本、`Documents\Codex` 一次性草稿工作区、`.gemini\antigravity\brain` 历史截图/AI 生图/大型 scratch、冗余无头 Chromium（`ms-playwright`/`puppeteer`/`hyperframes\chrome`/`.edge-debug-profile`）、物理重复的 AI Skills。
  - 项目巨型可重建构建产物：`src-tauri\target`、`target`、`node_modules`、长期未动 `.venv`、`C:\WSL\installation-media` 与旧版 WSL 备份。
  - 沉睡多环境：长期未修改且重复安装重型依赖（如多套 CUDA PyTorch）的 `anaconda3\envs\*`。
  - 精确重复大户：SHA-256 校验通过的 SDK 双份、比赛/交付包内部重复、重复上传课程包、聊天软件重复大视频/文档。

- **🟠 第三梯队（不常用软件、重复安装与卸载残留）**
  - **已卸载/僵尸残留**：注册表已无主程序或最新修改时间超 6–12 个月且 `AppSwitched` 极低/为 0 的 `AppData`/`Users\<user>\.*` 目录。
  - **已装不常用/重复软件**：结合 `installed_apps.csv`、`appx_packages.csv`、`FeatureUsage\AppSwitched` 切换次数、非系统盘（如 `D:\`）已有安装对照、开机自启与后台服务列表综合判定。

- **🔵 第四梯队（系统底层与个人大文件瘦身/迁移）**
  - `pagefile.sys`（对比 `Win32_PageFileUsage.PeakUsage`）、`hiberfil.sys`、`WinSxS` (`DISM /StartComponentCleanup`)、`DriverStore`、微信/飞书/QQ 聊天大包与多账号治理、`WSL ext4.vhdx` 压缩、个人大归档迁移建议。

---

## 二、关键专项取证规则（执行前必做，严禁猜测）

1. **飞书多账号识别（`AppData\Roaming\LarkShell`）**
   - 根目录 `Remote_Feature_<UserID>` 的数字 `<UserID>` 做小写 MD5，即对应 `aha\users\<md5>` 与 `sdk_storage\<md5>` 目录名。
   - 扫描每个 `<md5>` 目录下的 `Preferences`/`.ldb`/`.log` 提取 `https://<tenant>.feishu.cn` 租户域名 + 最新修改时间，与用户声明保留的认证组织（如用户指定的认证组织对应 `<org>.feishu.cn`）精确核对后，再删除其余 `<md5>` 目录及对应 `Remote_Feature_<UserID>`。
2. **QQ / QQEX 多账号识别**
   - 核对 `Documents\Tencent Files\<QQ号>` 与 `AppData\Roaming\QQEX\users\<ID>` 下最新文件写入时间与体积，明确识别正在使用的主号后再清理旧副号；主号内仅做 SHA-256 精确去重。
3. **微信精确去重（`xwechat_files`）**
   - 按文件大小初筛 + `Get-FileHash -LiteralPath -Algorithm SHA256` 精确分组；同组内排序优先保留**主账号目录下、无 `(1)/(2)/副本` 后缀、最早写入**的那 1 份，仅删除其余字节完全一致的副本；不同大小的同名前缀版本包（如 `V14(1)` vs `V14(2)`）不按精确重复误删，仅在报告中提示。
4. **AI 本地服务模型核验（如 `.codex\services\engineering-memory`）**
   - 必须先读取 `config.json` 确认 `memory_reranker_path`、`memory_embedding_path`、`checkpoint_tokenizer` 实际指向的目录，**只允许删除未被 `config.json` 引用的冗余转换中间版/原始下载副本**。
5. **Docker 近 N 天活跃保留判定**
   - 通过 `docker inspect` 读取每个容器的 `State.Status`、`State.StartedAt`、`State.FinishedAt` 及 `Image` ID，再结合 `docker images --no-trunc` 的 `CreatedAt`，凡在窗口内运行过或新建的容器/镜像均加入保留白名单，其余清理并执行 `docker builder prune -af` + `docker volume prune -f`。
6. **课程/资料合集去重安全规则**
   - 对类似 `Downloads\xxx_去重上传版` 的目录，先与目标正本目录（如 `大三笔记`）逐文件比对大小 + SHA-256，**只删哈希匹配存在的重复文件**，自动保留任何在正本中缺失的唯一文件。

---

## 三、🔴 红线保护清单（默认强制保护）

| 红线对象 | 保护原因 |
| :--- | :--- |
| `C:\Users\<user>\basic-memory` & `.\.basic-memory` | 个人工程记忆主库 |
| `AppData\Roaming\uv\tools\*`（尤其 `basic-memory`） | `uv` 工具虚拟环境与守护服务依赖（仅可清 `AppData\Local\uv\cache`） |
| 活跃 AI 宿主核心状态（如 `.codex\thread_history_1.sqlite`、`config.toml`、`auth.json`、`engineering-memory\state.sqlite` 及 `config.json` 加载模型） | 删除将破坏登录态、对话索引或后台记忆服务 |
| `C:\inetpub`（所有者 `NT AUTHORITY\SYSTEM`） | Windows 11 安全更新 CVE-2025-21204 缓解目录，微软要求勿删 |
| `C:\Windows\Installer` & `C:\ProgramData\Package Cache` | MSI 卸载/修复依赖，禁止手动强删，只能经正常卸载程序回收 |
| `.ssh`、`NTUSER.DAT*`、`.gitconfig`、活跃主配置文件（如 `.claude.json`、`.wslconfig`） | 系统/密钥/主配置（仅删带 `.bak`/`.backup` 后缀的历史副本） |
| 当前正在运行本任务的 AI 对话目录（如 `.gemini\antigravity\brain\<current-id>`） | 避免删除当前报告、日志与脚本本身 |
| 用户个人源码、学习笔记、简历原件 | 只允许清理其下可重建构建目录（`target`/`node_modules`/`.venv`）或经 SHA-256 证实的重复副本 |
