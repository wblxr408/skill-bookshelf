# C 盘全盘深度瘦身清查报告（标准输出模板）

> 生成报告时必须严格保留以下 **七大章节结构、四级风险色标、去重核算表与红线保护段**，确保每次盘点结构一致、便于横向对比与勾选决策。

---

## 顶部声明（必需）

```markdown
# <盘符> 盘全盘深度瘦身清查报告（只读审计清单）

> [!IMPORTANT]
> **本次清查 100% 为只读扫描，未删除或修改你的任何个人文件与软件。**
> 所有条目均已按风险等级、真实体积、最后修改时间及使用频次（来自 Windows `FeatureUsage\AppSwitched` 真实切换记录）逐一列明，**全部交由你审阅后再决定删留**。
```

---

## 一、全盘空间总览与去重核算

1. **基础元数据**：审计时间、磁盘总容量 / 已用（占比）/ 剩余（含其余盘符余量）、Win32 扫描文件数/目录数/已定位空间占比。
2. **1.1 顶层空间结构表**：列 `路径 | 实际占用 | 文件数 | 最新修改 | 核心去向说明`。
3. **Mermaid `xychart-beta` 柱状图**：展示 Top 10–12 空间占用大户（GB）。
4. **1.2 去重后总瘦身潜力评估表**：严格无重复计数，列 `瘦身梯队 | 风险级别 | 去重后可释放估算 | 典型内容`，覆盖 🟢 第一梯队、🟡 第二梯队、🟠 第三梯队、🔵 第四梯队 及 理论合计。

---

## 二、🔴 红线保护清单（绝对禁止误删）

使用 `> [!CAUTION]` 警示块，逐条列出本机不可误删的核心保护项（知识库、活跃后台服务数据库与当前配置加载模型、Windows 安全占位目录 `C:\inetpub`、`C:\Windows\Installer`、`C:\ProgramData\Package Cache`、密钥/配置、当前对话目录、个人核心笔记/源码）。

---

## 三、🟢 第一梯队：几乎零风险、闭眼可删的纯垃圾与缓存（合计 ~XX GB）

按 4 个固定子节分组，均使用编号表格（`编号 | 路径 | 占用 | 文件数/最新修改 | 建议清理方式/说明`）：
- **3.1 开发包管理器与编译缓存**（`uv`/`pnpm`/`conda pkgs`/`npm`/`vscode-cpptools`/`go`/`nuget`/`pip`/`.m2`/`.gradle`/`Pub`/`electron`/`triton` 等）
- **3.2 浏览器 / 编辑器 / 通讯软件纯缓存、日志与崩溃转储**（Edge/Chrome Service Worker & Cache、`Temp`、VS Code WebStorage/Crashpad、微信/QQ/飞书/VPN 日志与缓存、回收站、Windows 旧日志）
- **3.3 软件更新器死安装包与多版本旧壳**（NVIDIA OTA、`AppData\Local\*-updater`、GitHubDesktop/飞书/Google 更新缓存、`Downloads` 已装安装包与残缺下载、驱动解压包、网盘临时垃圾）
- **3.4 AI 路径 Bug 垃圾、历史回滚副本与根目录散落残留**（`codex-primary-runtime.previous-*`、旧版 daemon、`C:\mnt`、`C:\wsl.localhost`、根目录空壳目录、用户目录散落 `.backup`/`.bak`/临时日志）

---

## 四、🟡 第二梯队：AI 重复/历史写入、Docker、构建产物、沉睡环境与精确重复（合计 ~XX GB）

使用 `> [!TIP]` 说明核心瘦身价值，按 5 个固定子节展开：
- **4.1 Docker Desktop 虚拟盘深度拆解**（`docker_data.vhdx` 实占、运行/停止容器数、镜像总体积与近 7 天活跃 vs 历史镜像列举、Build Cache、Local Volumes，并强调清理后必须 `compact vdisk` 缩盘）
- **4.2 AI Agent 重复写入与历史沉淀全量清查**（分小节列出各 AI 宿主会话/镜像/可视化/草稿工作区/历史图片、多目录物理拷贝 Skills、多套无头 Chromium、一次性 AI 实验与模型缓存）
- **4.3 项目内巨型可重建构建产物 & WSL 安装介质**（表格列出 Rust `target`、`node_modules`、陈旧 `.venv`、`C:\WSL\installation-media` 与旧备份）
- **4.4 沉睡多环境（如 Anaconda `envs`）**（使用 `> [!WARNING]` 列出所有长期未改环境、体积、最新修改日期及重复 CUDA/PyTorch 特征）
- **4.5 精确重复文件大户清查**（基于 SHA-256 扫描：总重复组数与净浪费 GB，扣除已归入他处后逐项列出高价值独立重复大户与双边路径）

---

## 五、🟠 第三梯队：不常用软件、重复安装与卸载未清干净的残留（合计 ~XX GB）

- **5.1 已卸载或长期僵尸化的软件残留目录**（表格：`路径 | 占用 | 最新修改 | 残留/僵尸判定依据`）
- **5.2 已安装但极少使用 / 重复安装 / 过时课程软件清单**（表格：`软件名称 | 路径与占用 | Windows 真实使用证据 (AppSwitched) | 建议判断`，含重叠 AI 矩阵、旧版 SDK、预装软件、Store 冗余 UWP 及多余开机自启项）

---

## 六、🔵 第四梯队：系统底层大户与个人通讯/备份瘦身策略（额外可腾 ~XX GB）

使用统一编号表（`编号 | 对象与位置 | 当前占用 | 为什么肿大 & 安全瘦身方案 | 预计可释放`），覆盖：
- `pagefile.sys`（附实测峰值对比）、`hiberfil.sys`、`WinSxS` & `DriverStore`、微信/飞书/QQ 聊天大包与多账号治理、`WSL ext4.vhdx` 压缩、个人大归档迁移建议。

---

## 七、推荐分阶段执行路线图 & 原始明细数据附件索引

1. **阶段 A / 阶段 B / 阶段 C** 阶梯化行动建议与预计各阶段收益。
2. **📎 附：完整原始明细数据文件**：全部以可点击 `file:///` Markdown 链接列出本次扫描生成的 `dirs.csv`、`large_files.csv`、`exact_duplicates.csv`、`backup_pattern_files.csv`、`old_large_user_files.csv`、`pattern_dirs.csv`、`installed_apps.csv`、`app_usage_switched.csv`、`appx_packages.csv`、`docker_images.txt`、`docker_containers.txt`、`services.csv`。
