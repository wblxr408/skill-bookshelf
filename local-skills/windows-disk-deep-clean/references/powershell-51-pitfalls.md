# Windows PowerShell 5.1 语法与工程防坑铁律

本清单沉淀自真实 C 盘深度清查与清理执行中的坑点，**所有生成的 `.ps1` 脚本与单行命令必须严格遵守**。

---

## 1. 语法与参数陷阱（高频报错源）

| 陷阱 | 错误写法 | 正确写法 | 原因 |
| :--- | :--- | :--- | :--- |
| **保留自动变量 `$args` 撞名** | `function Run-Uninstaller($name, $exe, $args)` | 使用 `param([string]$Name, [string]$Exe, [string]$ArgStr = "")` | `$args` 是 PowerShell 内置自动变量，用作函数形参会被静默覆盖，传给 `-ArgumentList` 时变成 `$null` 触发参数验证失败 |
| **`Start-Process -ArgumentList` 空值报错** | `Start-Process $exe -ArgumentList ""` | `if ([string]::IsNullOrWhiteSpace($ArgStr)) { Start-Process -FilePath $Exe -PassThru -Wait } else { Start-Process -FilePath $Exe -ArgumentList $ArgStr -PassThru -Wait }` | PowerShell 5.1 不允许 `-ArgumentList` 为空字符串或 `$null` |
| **Bash 链式操作符** | `cmd1 && cmd2 \|\| cmd3` | 用 `;` 分隔并检查 `$LASTEXITCODE` 或 `$?` | PowerShell 5.1 不支持 `&&` / `\|\|` |
| **中文脚本乱码 / 解析错误** | 无 BOM 的 UTF-8 直接写中文 `.ps1` | 强制以 **UTF-8 with BOM** 保存，并在脚本顶部设置 `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8` | PowerShell 5.1 默认按系统本地代码页（GBK/CP936）读取无 BOM 脚本，导致中文字符串或引号错位 |
| **`-LiteralPath` 配 `-Include` 失效** | `Get-ChildItem -LiteralPath $dir -Recurse -Include *.vhdx` | 用 `-Path "$dir\*"` 或改为 `Where-Object { $_.Extension -in @('.vhdx','.vhd') }` | `-LiteralPath` 下 `-Include` 会被静默忽略，导致返回全部文件 |
| **特殊字符路径（`[` `]` 括号）** | `Test-Path $p` / `Remove-Item $p` | 全程使用 `-LiteralPath`（如 `Test-Path -LiteralPath $p`、`Get-FileHash -LiteralPath $p`） | 微信/下载文件常含 `[1]` 等方括号，不用 `-LiteralPath` 会被当成通配符而漏匹配或误删 |
| **`wsl.exe` 输出含 UTF-16LE 空字节** | 直接把 `wsl --list` 重定向和 UTF-8 混写到同一文本 | 单独捕获并用 `$out -replace "\0", ""` 清洗 | `wsl.exe` 默认输出 UTF-16LE，混入日志会让工具把日志误判为二进制文件 |
| **CSV 数值按字符串排序/求和** | `Sort-Object DiskMB` 或 `Measure-Object DiskMB -Sum` | `Sort-Object { [double]$_.DiskMB }`、`Measure-Object { [double]$_.DiskMB } -Sum` | `Import-Csv` 读出的所有列都是 `String`，直接排序会按字典序且 `Measure-Object` 对字符串可能返回 0 |

---

## 2. 性能与文件系统安全铁律

1. **禁止用 `Get-ChildItem -Recurse` 扫描百万级全盘目录**
   - PowerShell 5.1 `Get-ChildItem` 包装开销巨大且容易穿越符号链接。
   - 全盘测绘与大范围去重**必须**使用 C# P/Invoke `FindFirstFileExW`（`FindExInfoBasic = 1` + `FIND_FIRST_EX_LARGE_FETCH = 2`），单次内核调用批量取回文件名、属性、大小与时间戳，速度提升 **20–50 倍**。
2. **必须跳过重解析点与 OneDrive 云端占位文件**
   - 目录属性含 `FILE_ATTRIBUTE_REPARSE_POINT (0x400)` 时**严禁递归进入**（避免 `Documents and Settings`/`All Users`/`Application Data` 死循环或重复统计）。
   - 文件属性含 `FILE_ATTRIBUTE_OFFLINE (0x1000)`、`FILE_ATTRIBUTE_RECALL_ON_OPEN (0x40000)`、`FILE_ATTRIBUTE_RECALL_ON_DATA_ACCESS (0x400000)` 时，本地占用记为 `0` 且**不要调用 `GetCompressedFileSizeW` 或打开文件算哈希**（避免触发 OneDrive 强行云端回拉下载）。
   - 仅当文件具 `SPARSE_FILE (0x200)` / `COMPRESSED (0x800)` 且体积 `>= 1 MB` 时才调用 `GetCompressedFileSizeW` 获取真实物理占用。
3. **长路径支持**：Win32 / .NET 调用统一加 `\\?\` 前缀，避免 `node_modules` 超过 260 字符 `MAX_PATH` 报错。
4. **高速删除巨型碎片目录**：对含数万小文件的缓存目录（`uv\cache`、`pnpm`、`node_modules`、`conda envs`），优先用 `cmd /c rd /s /q "`"$p`""`，若残留锁文件再回退 `Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue`。

---

## 3. 第三方 CLI 卸载器与交付前强制校验

1. **禁止凭记忆编造卸载参数**：
   - 先从注册表 `Uninstall` 键读取真实 `UninstallString`；
   - 对包管理器类 CLI（如 `nipkg.exe`、`conda`、`winget`、`choco`），**必须先执行 `<cli> help <subcmd>` 实测确认合法参数**（例如 NI Package Manager 全量卸载正确语法为 `nipkg.exe remove --force-essential --force-locked --allow-uninstall -y`，而非 `--all-packages`）。
2. **交付任何用户执行的 `.ps1` 前，必跑 AST 语法校验**：
   ```powershell
   $tokens = $null; $errs = $null
   [void][System.Management.Automation.Language.Parser]::ParseFile($scriptPath, [ref]$tokens, [ref]$errs)
   if ($errs.Count -gt 0) { $errs | ForEach-Object { Write-Error $_.Message }; exit 1 }
   ```
   确认 `AST Parse Errors: 0` 且文件为 UTF-8 BOM 后，才允许交付给用户。
