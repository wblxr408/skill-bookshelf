<#
.SYNOPSIS
    Fast read-only Win32 full-drive directory, large-file, and cache-pattern scanner for Windows PowerShell 5.1.
.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File .\scan_disk_fast.ps1 -RootPath "C:\" -OutputDir "C:\temp\audit"
#>
param(
    [string]$RootPath = "C:\",
    [Parameter(Mandatory = $true)]
    [string]$OutputDir,
    [string]$UserProfilePath = $env:USERPROFILE,
    [int]$MaxParallelism = 6
)

$ErrorActionPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

$csCode = @'
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
using System.Threading.Tasks;

public class Win32DiskAuditor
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
    const uint FILE_ATTRIBUTE_SPARSE_FILE = 0x200;
    const uint FILE_ATTRIBUTE_REPARSE_POINT = 0x400;
    const uint FILE_ATTRIBUTE_COMPRESSED = 0x800;
    const uint FILE_ATTRIBUTE_OFFLINE = 0x1000;
    const uint FILE_ATTRIBUTE_RECALL_ON_OPEN = 0x40000;
    const uint FILE_ATTRIBUTE_RECALL_ON_DATA_ACCESS = 0x400000;

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr FindFirstFileExW(
        string lpFileName, int fInfoLevelId, out WIN32_FIND_DATAW lpFindFileData,
        int fSearchOp, IntPtr lpSearchFilter, int dwAdditionalFlags);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool FindNextFileW(IntPtr hFindFile, out WIN32_FIND_DATAW lpFindFileData);

    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool FindClose(IntPtr hFindFile);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern uint GetCompressedFileSizeW(string lpFileName, out uint lpFileSizeHigh);

    static long GetDiskSize(string longFilePath, long logicalSize, uint attrs)
    {
        if ((attrs & (FILE_ATTRIBUTE_OFFLINE | FILE_ATTRIBUTE_RECALL_ON_DATA_ACCESS | FILE_ATTRIBUTE_RECALL_ON_OPEN)) != 0)
            return 0;
        if ((attrs & (FILE_ATTRIBUTE_SPARSE_FILE | FILE_ATTRIBUTE_COMPRESSED)) != 0 && logicalSize >= 1024 * 1024)
        {
            uint high;
            uint low = GetCompressedFileSizeW(longFilePath, out high);
            int err = Marshal.GetLastWin32Error();
            if (!(low == 0xFFFFFFFF && err != 0))
                return ((long)high << 32) | low;
        }
        return logicalSize;
    }

    static DateTime FileTimeToUtc(uint low, uint high)
    {
        long ft = ((long)high << 32) | low;
        if (ft <= 0) return DateTime.MinValue;
        try { return DateTime.FromFileTimeUtc(ft); } catch { return DateTime.MinValue; }
    }

    public class DirStat
    {
        public string Path;
        public int Depth;
        public long OwnLogical;
        public long OwnDisk;
        public long TotalLogical;
        public long TotalDisk;
        public long FileCount;
        public long DirCount;
        public long AccessDenied;
        public DateTime NewestWrite;
        public DateTime OldestWrite;
    }

    public class FileRec
    {
        public string Path;
        public long Logical;
        public long Disk;
        public DateTime LastWrite;
        public DateTime Creation;
        public string Ext;
    }

    public ConcurrentBag<DirStat> RecordedDirs = new ConcurrentBag<DirStat>();
    public ConcurrentBag<FileRec> LargeFiles = new ConcurrentBag<FileRec>();
    public ConcurrentBag<DirStat> PatternDirs = new ConcurrentBag<DirStat>();
    public ConcurrentBag<FileRec> SpecialFiles = new ConcurrentBag<FileRec>();
    public long TotalScannedFiles = 0;
    public long TotalScannedDirs = 0;
    public long TotalAccessDenied = 0;
    public string UserHomePrefix = "";

    static readonly HashSet<string> PatternNames = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
    {
        "node_modules", ".venv", "venv", "__pycache__", ".pytest_cache", ".mypy_cache", ".ruff_cache",
        ".next", ".nuxt", ".turbo", ".vite", ".parcel-cache", ".gradle", ".m2", "target",
        "Cache", "Code Cache", "GPUCache", "DawnCache", "DawnWebGPUCache", "DawnGraphiteCache",
        "ShaderCache", "GrShaderCache", "GraphiteDawnCache", "Service Worker", "Crashpad",
        "IndexedDB", "blob_storage", "Temp", "tmp", "logs", "Logs", "CachedData", "CachedExtensions",
        "CachedExtensionVSIXs", "Cache_Data", "WebStorage", "Local Storage", "Session Storage",
        "packages", "wheels", "http-cache", "tarballs", "pkg", "pip", "uv", "npm-cache", "pnpm-store",
        "worktrees", "brain", "transcripts", "sessions", "checkpoints", "history", "backups", "Backups"
    };

    static readonly HashSet<string> SpecialExts = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
    {
        ".vhdx", ".vhd", ".vmdk", ".vdi", ".qcow2", ".iso", ".wim", ".esd", ".img",
        ".gguf", ".safetensors", ".ckpt", ".pth", ".pt", ".onnx", ".h5",
        ".dmp", ".hdmp", ".mdmp", ".msi", ".msix", ".appx", ".cab", ".bak", ".old",
        ".zip", ".7z", ".rar", ".tar", ".gz", ".tgz", ".xz", ".whl", ".vsix", ".exe"
    };

    private bool ShouldRecordDir(string path, int depth, long totalDisk, long totalLogical)
    {
        if (depth <= 2) return true;
        bool inHome = !string.IsNullOrEmpty(UserHomePrefix) && path.StartsWith(UserHomePrefix, StringComparison.OrdinalIgnoreCase);
        if (depth == 3 && (totalDisk >= 10L * 1024 * 1024 || totalLogical >= 10L * 1024 * 1024 || inHome))
            return true;
        if (inHome)
        {
            if (depth <= 4) return true;
            if ((totalDisk >= 20L * 1024 * 1024 || totalLogical >= 20L * 1024 * 1024) && depth <= 7) return true;
        }
        else
        {
            if ((totalDisk >= 50L * 1024 * 1024 || totalLogical >= 50L * 1024 * 1024) && depth <= 5) return true;
            if (totalDisk >= 250L * 1024 * 1024 && depth <= 8) return true;
        }
        return false;
    }

    public DirStat ScanRoot(string rootPath, string userHome, int maxParallel)
    {
        UserHomePrefix = userHome ?? "";
        string cleanRoot = rootPath.TrimEnd('\\') + @"\";
        var root = new DirStat { Path = cleanRoot, Depth = 0, NewestWrite = DateTime.MinValue, OldestWrite = DateTime.MaxValue };
        var topDirs = new List<string>();
        string search = @"\\?\" + cleanRoot + "*";
        WIN32_FIND_DATAW data;
        IntPtr h = FindFirstFileExW(search, 1, out data, 0, IntPtr.Zero, 2);
        if (h != INVALID_HANDLE_VALUE)
        {
            try
            {
                do
                {
                    string name = data.cFileName;
                    if (name == "." || name == "..") continue;
                    string full = cleanRoot + name;
                    if ((data.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) != 0)
                    {
                        if ((data.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) != 0) continue;
                        topDirs.Add(full);
                    }
                    else
                    {
                        Interlocked.Increment(ref TotalScannedFiles);
                        long logical = ((long)data.nFileSizeHigh << 32) | data.nFileSizeLow;
                        long disk = GetDiskSize(@"\\?\" + full, logical, data.dwFileAttributes);
                        root.OwnLogical += logical;
                        root.OwnDisk += disk;
                        root.FileCount++;
                        if (disk >= 50L * 1024 * 1024 || logical >= 100L * 1024 * 1024)
                        {
                            LargeFiles.Add(new FileRec
                            {
                                Path = full, Logical = logical, Disk = disk,
                                LastWrite = FileTimeToUtc(data.ftLastWriteTimeLow, data.ftLastWriteTimeHigh).ToLocalTime(),
                                Creation = FileTimeToUtc(data.ftCreationTimeLow, data.ftCreationTimeHigh).ToLocalTime(),
                                Ext = Path.GetExtension(name)
                            });
                        }
                    }
                } while (FindNextFileW(h, out data));
            }
            finally { FindClose(h); }
        }

        root.TotalLogical = root.OwnLogical;
        root.TotalDisk = root.OwnDisk;

        var childStats = new ConcurrentBag<DirStat>();
        Parallel.ForEach(topDirs, new ParallelOptions { MaxDegreeOfParallelism = maxParallel }, sub =>
        {
            childStats.Add(ScanRecursive(sub, 1, false));
        });

        foreach (var cs in childStats)
        {
            root.TotalLogical += cs.TotalLogical;
            root.TotalDisk += cs.TotalDisk;
            root.FileCount += cs.FileCount;
            root.DirCount += cs.DirCount + 1;
            root.AccessDenied += cs.AccessDenied;
            if (cs.NewestWrite > root.NewestWrite) root.NewestWrite = cs.NewestWrite;
            if (cs.OldestWrite < root.OldestWrite) root.OldestWrite = cs.OldestWrite;
        }
        RecordedDirs.Add(root);
        return root;
    }

    private DirStat ScanRecursive(string path, int depth, bool insidePattern)
    {
        Interlocked.Increment(ref TotalScannedDirs);
        var stat = new DirStat { Path = path, Depth = depth, NewestWrite = DateTime.MinValue, OldestWrite = DateTime.MaxValue };
        string dirName = Path.GetFileName(path.TrimEnd('\\'));
        bool isPattern = !insidePattern && depth >= 2 && PatternNames.Contains(dirName);
        bool isNonWin = !path.StartsWith(@"C:\Windows", StringComparison.OrdinalIgnoreCase) && !path.StartsWith(@"C:\Program Files", StringComparison.OrdinalIgnoreCase);

        string search = @"\\?\" + path.TrimEnd('\\') + @"\*";
        WIN32_FIND_DATAW data;
        IntPtr h = FindFirstFileExW(search, 1, out data, 0, IntPtr.Zero, 2);
        if (h == INVALID_HANDLE_VALUE)
        {
            stat.AccessDenied++;
            Interlocked.Increment(ref TotalAccessDenied);
            return stat;
        }

        var subDirs = new List<string>();
        try
        {
            do
            {
                string name = data.cFileName;
                if (name == "." || name == "..") continue;
                string full = path + @"\" + name;
                if ((data.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) != 0)
                {
                    if ((data.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) != 0) continue;
                    subDirs.Add(full);
                }
                else
                {
                    Interlocked.Increment(ref TotalScannedFiles);
                    long logical = ((long)data.nFileSizeHigh << 32) | data.nFileSizeLow;
                    long disk = GetDiskSize(@"\\?\" + full, logical, data.dwFileAttributes);
                    stat.OwnLogical += logical;
                    stat.OwnDisk += disk;
                    stat.FileCount++;

                    DateTime lw = FileTimeToUtc(data.ftLastWriteTimeLow, data.ftLastWriteTimeHigh);
                    if (lw > stat.NewestWrite) stat.NewestWrite = lw;
                    if (lw < stat.OldestWrite) stat.OldestWrite = lw;

                    if (disk >= 50L * 1024 * 1024 || logical >= 100L * 1024 * 1024)
                    {
                        LargeFiles.Add(new FileRec
                        {
                            Path = full, Logical = logical, Disk = disk,
                            LastWrite = lw.ToLocalTime(),
                            Creation = FileTimeToUtc(data.ftCreationTimeLow, data.ftCreationTimeHigh).ToLocalTime(),
                            Ext = Path.GetExtension(name)
                        });
                    }
                    else if (isNonWin && disk >= 10L * 1024 * 1024)
                    {
                        string ext = Path.GetExtension(name);
                        if (SpecialExts.Contains(ext))
                        {
                            SpecialFiles.Add(new FileRec
                            {
                                Path = full, Logical = logical, Disk = disk,
                                LastWrite = lw.ToLocalTime(),
                                Creation = FileTimeToUtc(data.ftCreationTimeLow, data.ftCreationTimeHigh).ToLocalTime(),
                                Ext = ext
                            });
                        }
                    }
                }
            } while (FindNextFileW(h, out data));
        }
        finally { FindClose(h); }

        stat.TotalLogical = stat.OwnLogical;
        stat.TotalDisk = stat.OwnDisk;

        foreach (string sub in subDirs)
        {
            stat.DirCount++;
            var child = ScanRecursive(sub, depth + 1, insidePattern || isPattern);
            stat.TotalLogical += child.TotalLogical;
            stat.TotalDisk += child.TotalDisk;
            stat.FileCount += child.FileCount;
            stat.DirCount += child.DirCount;
            stat.AccessDenied += child.AccessDenied;
            if (child.NewestWrite > stat.NewestWrite) stat.NewestWrite = child.NewestWrite;
            if (child.OldestWrite < stat.OldestWrite) stat.OldestWrite = child.OldestWrite;
        }

        if (ShouldRecordDir(path, depth, stat.TotalDisk, stat.TotalLogical))
            RecordedDirs.Add(stat);
        if (isPattern && (stat.TotalDisk >= 5L * 1024 * 1024 || stat.TotalLogical >= 5L * 1024 * 1024))
            PatternDirs.Add(stat);
        return stat;
    }
}
'@

if (-not ('Win32DiskAuditor' -as [type])) {
    Add-Type -TypeDefinition $csCode -Language CSharp
}

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$scanner = New-Object Win32DiskAuditor
$rootStat = $scanner.ScanRoot($RootPath, $UserProfilePath, $MaxParallelism)
$sw.Stop()

Write-Host ("Win32 Scan finished in {0:N1}s | Files: {1:N0} | Dirs: {2:N0} | AccessDenied: {3:N0}" -f $sw.Elapsed.TotalSeconds, $scanner.TotalScannedFiles, $scanner.TotalScannedDirs, $scanner.TotalAccessDenied)
Write-Host ("Root Total Logical: {0:N2} GB | Total Disk: {1:N2} GB" -f ($rootStat.TotalLogical / 1GB), ($rootStat.TotalDisk / 1GB))

$scanner.RecordedDirs | Select-Object Path, Depth,
    @{N='DiskMB';E={[math]::Round($_.TotalDisk / 1MB, 2)}},
    @{N='LogicalMB';E={[math]::Round($_.TotalLogical / 1MB, 2)}},
    @{N='OwnDiskMB';E={[math]::Round($_.OwnDisk / 1MB, 2)}},
    FileCount, DirCount, AccessDenied,
    @{N='NewestWrite';E={if($_.NewestWrite -eq [DateTime]::MinValue){''}else{$_.NewestWrite.ToLocalTime().ToString('yyyy-MM-dd')}}},
    @{N='OldestWrite';E={if($_.OldestWrite -eq [DateTime]::MaxValue){''}else{$_.OldestWrite.ToLocalTime().ToString('yyyy-MM-dd')}}} |
    Sort-Object { [double]$_.DiskMB } -Descending | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'dirs.csv')

$scanner.LargeFiles | Select-Object Path,
    @{N='DiskMB';E={[math]::Round($_.Disk / 1MB, 2)}},
    @{N='LogicalMB';E={[math]::Round($_.Logical / 1MB, 2)}},
    Ext, @{N='LastWrite';E={$_.LastWrite.ToString('yyyy-MM-dd')}}, @{N='Created';E={$_.Creation.ToString('yyyy-MM-dd')}} |
    Sort-Object { [double]$_.DiskMB } -Descending | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'large_files.csv')

$scanner.PatternDirs | Select-Object Path, Depth,
    @{N='DiskMB';E={[math]::Round($_.TotalDisk / 1MB, 2)}},
    @{N='LogicalMB';E={[math]::Round($_.TotalLogical / 1MB, 2)}},
    FileCount,
    @{N='NewestWrite';E={if($_.NewestWrite -eq [DateTime]::MinValue){''}else{$_.NewestWrite.ToLocalTime().ToString('yyyy-MM-dd')}}} |
    Sort-Object { [double]$_.DiskMB } -Descending | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'pattern_dirs.csv')

$scanner.SpecialFiles | Select-Object Path,
    @{N='DiskMB';E={[math]::Round($_.Disk / 1MB, 2)}},
    @{N='LogicalMB';E={[math]::Round($_.Logical / 1MB, 2)}},
    Ext, @{N='LastWrite';E={$_.LastWrite.ToString('yyyy-MM-dd')}} |
    Sort-Object { [double]$_.DiskMB } -Descending | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'special_files.csv')

Write-Host "=== Top-Level Directories (Depth 1) ==="
$scanner.RecordedDirs | Where-Object { $_.Depth -eq 1 } | Sort-Object TotalDisk -Descending |
    Select-Object Path, @{N='DiskGB';E={[math]::Round($_.TotalDisk / 1GB, 2)}}, FileCount, AccessDenied,
    @{N='Newest';E={if($_.NewestWrite -eq [DateTime]::MinValue){''}else{$_.NewestWrite.ToLocalTime().ToString('yyyy-MM-dd')}}} |
    Format-Table -AutoSize
