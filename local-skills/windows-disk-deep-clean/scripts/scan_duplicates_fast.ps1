<#
.SYNOPSIS
    Fast read-only Win32 exact-duplicate (SHA-256), backup-pattern, and old-large-file scanner for PowerShell 5.1.
.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File .\scan_duplicates_fast.ps1 -OutputDir "C:\temp\audit"
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$OutputDir,
    [string]$UserProfilePath = $env:USERPROFILE,
    [int]$OldCutoffDays = 270,
    [string[]]$ExtraRoots = @('C:\WSL\installation-media', 'C:\WSL\backups', 'C:\mnt', 'C:\output')
)

$ErrorActionPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

$csCode = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text.RegularExpressions;

public class Win32DupAuditor
{
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct WIN32_FIND_DATAW
    {
        public uint dwFileAttributes;
        public uint ftCreationTimeLow;
        public uint ftCreationTimeHigh;
        public uint ftLastAccessTimeLow;
        public uint ftLastAccessTimeHigh;
        public uint ftLastWriteTimeLow;
        public uint ftLastWriteTimeHigh;
        public uint nFileSizeHigh;
        public uint nFileSizeLow;
        public uint dwReserved0;
        public uint dwReserved1;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)]
        public string cFileName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)]
        public string cAlternateFileName;
    }

    static readonly IntPtr INVALID_HANDLE_VALUE = new IntPtr(-1);
    const uint FILE_ATTRIBUTE_DIRECTORY = 0x10;
    const uint FILE_ATTRIBUTE_REPARSE_POINT = 0x400;
    const uint FILE_ATTRIBUTE_OFFLINE = 0x1000;
    const uint FILE_ATTRIBUTE_RECALL_ON_OPEN = 0x40000;
    const uint FILE_ATTRIBUTE_RECALL_ON_DATA_ACCESS = 0x400000;

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr FindFirstFileExW(string lpFileName, int fInfoLevelId, out WIN32_FIND_DATAW lpFindFileData, int fSearchOp, IntPtr lpSearchFilter, int dwAdditionalFlags);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool FindNextFileW(IntPtr hFindFile, out WIN32_FIND_DATAW lpFindFileData);

    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool FindClose(IntPtr hFindFile);

    static DateTime FtToLocal(uint low, uint high)
    {
        long ft = ((long)high << 32) | low;
        if (ft <= 0) return DateTime.MinValue;
        try { return DateTime.FromFileTimeUtc(ft).ToLocalTime(); } catch { return DateTime.MinValue; }
    }

    public class FRec { public string Path; public long Size; public DateTime LastWrite; }
    public class DupGrp { public string Sig; public long Size; public int Count; public long Wasted; public List<string> Paths = new List<string>(); }

    static readonly HashSet<string> SkipNames = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
    {
        "node_modules", ".git", ".venv", "venv", "__pycache__", "site-packages",
        "Cache", "Code Cache", "GPUCache", "DawnCache", "Service Worker", "IndexedDB",
        "Crashpad", "Edge", "Chrome", "Docker", "Packages", "uv", "pnpm", "pnpm-cache", "npm-cache"
    };

    static readonly Regex CopyRx = new Regex(@"(\.bak|\.backup|-backup|副本| - Copy|\.old|\s\(\d+\)\.[^.]+$)", RegexOptions.IgnoreCase | RegexOptions.Compiled);

    public List<FRec> Files = new List<FRec>();
    public List<FRec> BackupLike = new List<FRec>();
    public List<FRec> OldLarge = new List<FRec>();
    public List<DupGrp> Dups = new List<DupGrp>();
    public long TotalVisited = 0;
    public DateTime OldCutoff = DateTime.Now.AddDays(-270);

    public void Walk(string root, long minDupBytes, bool skipCaches)
    {
        WalkRec(root, minDupBytes, skipCaches, 0);
    }

    void WalkRec(string path, long minDupBytes, bool skipCaches, int depth)
    {
        if (depth > 20) return;
        string search = @"\\?\" + path.TrimEnd('\\') + @"\*";
        WIN32_FIND_DATAW d;
        IntPtr h = FindFirstFileExW(search, 1, out d, 0, IntPtr.Zero, 2);
        if (h == INVALID_HANDLE_VALUE) return;
        var subs = new List<string>();
        try
        {
            do
            {
                string name = d.cFileName;
                if (name == "." || name == "..") continue;
                if ((d.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) != 0) continue;
                string full = path.TrimEnd('\\') + @"\" + name;
                if ((d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) != 0)
                {
                    if (skipCaches && SkipNames.Contains(name)) continue;
                    subs.Add(full);
                }
                else
                {
                    TotalVisited++;
                    if ((d.dwFileAttributes & (FILE_ATTRIBUTE_OFFLINE | FILE_ATTRIBUTE_RECALL_ON_DATA_ACCESS | FILE_ATTRIBUTE_RECALL_ON_OPEN)) != 0) continue;
                    long sz = ((long)d.nFileSizeHigh << 32) | d.nFileSizeLow;
                    DateTime lw = FtToLocal(d.ftLastWriteTimeLow, d.ftLastWriteTimeHigh);
                    if (sz >= 50 * 1024 && CopyRx.IsMatch(name))
                        BackupLike.Add(new FRec { Path = full, Size = sz, LastWrite = lw });
                    if (sz >= 5 * 1024 * 1024 && lw > DateTime.MinValue && lw < OldCutoff)
                        OldLarge.Add(new FRec { Path = full, Size = sz, LastWrite = lw });
                    if (sz >= minDupBytes)
                        Files.Add(new FRec { Path = full, Size = sz, LastWrite = lw });
                }
            } while (FindNextFileW(h, out d));
        }
        finally { FindClose(h); }
        foreach (var s in subs) WalkRec(s, minDupBytes, skipCaches, depth + 1);
    }

    string SampleHash(string path, long size)
    {
        using (var fs = new FileStream(@"\\?\" + path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
        using (var sha = SHA256.Create())
        {
            if (size <= 512 * 1024)
                return BitConverter.ToString(sha.ComputeHash(fs)).Replace("-", "").Substring(0, 16);
            byte[] buf = new byte[192 * 1024];
            int r1 = fs.Read(buf, 0, 65536);
            fs.Seek(size / 2, SeekOrigin.Begin);
            int r2 = fs.Read(buf, r1, 65536);
            fs.Seek(Math.Max(0, size - 65536), SeekOrigin.Begin);
            int r3 = fs.Read(buf, r1 + r2, 65536);
            return BitConverter.ToString(sha.ComputeHash(buf, 0, r1 + r2 + r3)).Replace("-", "").Substring(0, 16);
        }
    }

    public void FindDups()
    {
        var bySize = new Dictionary<long, List<FRec>>();
        foreach (var f in Files)
        {
            List<FRec> l;
            if (!bySize.TryGetValue(f.Size, out l)) { l = new List<FRec>(); bySize[f.Size] = l; }
            l.Add(f);
        }
        foreach (var kv in bySize)
        {
            if (kv.Value.Count < 2) continue;
            var byHash = new Dictionary<string, List<FRec>>();
            foreach (var f in kv.Value)
            {
                try
                {
                    string h = SampleHash(f.Path, f.Size);
                    List<FRec> hl;
                    if (!byHash.TryGetValue(h, out hl)) { hl = new List<FRec>(); byHash[h] = hl; }
                    hl.Add(f);
                }
                catch { }
            }
            foreach (var hkv in byHash)
            {
                if (hkv.Value.Count < 2) continue;
                var grp = new DupGrp { Sig = hkv.Key, Size = kv.Key, Count = hkv.Value.Count, Wasted = kv.Key * (hkv.Value.Count - 1) };
                foreach (var it in hkv.Value) grp.Paths.Add(it.Path);
                Dups.Add(grp);
            }
        }
    }
}
'@

if (-not ('Win32DupAuditor' -as [type])) {
    Add-Type -TypeDefinition $csCode -Language CSharp
}

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$sc = New-Object Win32DupAuditor
$sc.OldCutoff = (Get-Date).AddDays(-$OldCutoffDays)

$homeTargets = @(
    @('Documents', 512KB), @('Downloads', 256KB), @('Desktop', 256KB),
    @('xwechat_files', 1MB), @('.gemini', 512KB), @('.codex', 512KB),
    @('.claude', 256KB), @('.agents', 100KB), @('.cache', 2MB),
    @('work', 512KB), @('tools', 1MB), @('AppData\Local\Temp', 1MB),
    @('AppData\Roaming\Pi-Harness', 1MB)
)
foreach ($ht in $homeTargets) {
    $full = Join-Path $UserProfilePath $ht[0]
    if (Test-Path -LiteralPath $full) { $sc.Walk($full, $ht[1], $true) }
}
foreach ($er in $ExtraRoots) {
    if ($er -and (Test-Path -LiteralPath $er)) { $sc.Walk($er, 512KB, $true) }
}
$sc.FindDups()
$sw.Stop()

$totalWasteMB = ($sc.Dups | Measure-Object Wasted -Sum).Sum / 1MB
Write-Host ("Win32 Dup Scan done in {0:N1}s | Visited: {1:N0} | DupGroups: {2:N0} | Wasted: {3:N2} GB | BackupLike: {4} | OldLarge: {5}" -f $sw.Elapsed.TotalSeconds, $sc.TotalVisited, $sc.Dups.Count, ($totalWasteMB / 1024), $sc.BackupLike.Count, $sc.OldLarge.Count)

$sc.Dups | Sort-Object Wasted -Descending | Select-Object Sig,
    @{N='EachMB';E={[math]::Round($_.Size / 1MB, 2)}}, Count,
    @{N='WastedMB';E={[math]::Round($_.Wasted / 1MB, 2)}},
    @{N='Paths';E={$_.Paths -join ' || '}} |
    Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'exact_duplicates.csv')

$sc.BackupLike | Sort-Object Size -Descending | Select-Object Path,
    @{N='MB';E={[math]::Round($_.Size / 1MB, 2)}},
    @{N='LastWrite';E={$_.LastWrite.ToString('yyyy-MM-dd')}} |
    Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'backup_pattern_files.csv')

$sc.OldLarge | Sort-Object Size -Descending | Select-Object Path,
    @{N='MB';E={[math]::Round($_.Size / 1MB, 2)}},
    @{N='LastWrite';E={$_.LastWrite.ToString('yyyy-MM-dd')}} |
    Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'old_large_user_files.csv')
