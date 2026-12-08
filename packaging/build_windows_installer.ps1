param(
    [string]$AppVersion = "1.0.0",
    [switch]$SkipInstaller,
    [switch]$AutoInstallDeps,
    [switch]$IconOnly
)

$ErrorActionPreference = "Stop"

# Refresh PATH in case tools were just installed
$env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$BuildRoot = Join-Path $RepoRoot "build"
$StagingDir = Join-Path $BuildRoot "windows\staging"
$PortableDir = Join-Path $BuildRoot "portable"
$InstallerOutDir = Join-Path $BuildRoot "installer"
$IconPngPath = Join-Path $RepoRoot "assets\textures\icon.png"
$IconIcoPath = Join-Path $BuildRoot "app_icon.ico"
$ExportExeName = "DefendEarth.exe"
$ExportExePath = Join-Path $StagingDir $ExportExeName
$PresetName = "Windows Desktop"
$PresetsFile = Join-Path $RepoRoot "export_presets.cfg"
$IssTemplate = Join-Path $PSScriptRoot "installer.iss"

function Write-Step([string]$Msg) {
    Write-Host ""
    Write-Host "=== $Msg ===" -ForegroundColor Cyan
}

function Find-GodotConsoleExe {
    $candidates = @()
    if ($env:GODOT_EXE -and (Test-Path $env:GODOT_EXE)) {
        $dir = Split-Path $env:GODOT_EXE -Parent
        $consoleSibling = Get-ChildItem -Path $dir -Filter "*console*.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($consoleSibling) { return $consoleSibling.FullName }
        return $env:GODOT_EXE
    }

    foreach ($cmdName in @("godot-console", "godot4-console", "godot", "godot4")) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }

    $searchRoots = @(
        "$env:LOCALAPPDATA\Microsoft\WinGet",
        "$env:LOCALAPPDATA\Programs",
        "$env:ProgramFiles",
        "${env:ProgramFiles(x86)}",
        "C:\Godot",
        "D:\Godot",
        "$env:USERPROFILE\Downloads",
        "$env:USERPROFILE\Desktop"
    )

    foreach ($root in $searchRoots) {
        if (-not $root -or -not (Test-Path $root)) { continue }
        $consoleFound = Get-ChildItem -Path $root -Recurse -Depth 4 -Filter "*Godot*console*.exe" -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 1
        if ($consoleFound) { return $consoleFound.FullName }

        $guiFound = Get-ChildItem -Path $root -Recurse -Depth 4 -Filter "*Godot*.exe" -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 1
        if ($guiFound) { $candidates += $guiFound.FullName }
    }

    if ($candidates.Count -gt 0) { return $candidates[0] }
    return $null
}

function Find-RceditExe {
    $cmd = Get-Command "rcedit-x64.exe", "rcedit.exe", "rcedit" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }

    $localTools = @(
        (Join-Path $RepoRoot "tools\rcedit-x64.exe"),
        (Join-Path $RepoRoot "tools\rcedit.exe"),
        "$env:LOCALAPPDATA\Godot\rcedit-x64.exe"
    )
    foreach ($p in $localTools) {
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Find-IsccExe {
    $cmd = Get-Command "ISCC.exe", "iscc" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }

    $roots = @(
        "${env:ProgramFiles(x86)}\Inno Setup 6",
        "$env:ProgramFiles\Inno Setup 6",
        "$env:LOCALAPPDATA\Programs\Inno Setup 6"
    )
    foreach ($r in $roots) {
        $p = Join-Path $r "ISCC.exe"
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Convert-PngToIco {
    param(
        [string]$SourcePng,
        [string]$TargetIco
    )

    $helperCode = @'
param([string]$Src, [string]$Dst)
Add-Type -AssemblyName System.Drawing
$srcImg = [System.Drawing.Image]::FromFile($Src)
try {
    $sizes = @(16, 32, 48, 64, 256)
    $entries = New-Object System.Collections.Generic.List[object]

    foreach ($sz in $sizes) {
        $bmp = New-Object System.Drawing.Bitmap($sz, $sz, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            try {
                $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
                $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
                $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
                $g.DrawImage($srcImg, 0, 0, $sz, $sz)
            } finally {
                $g.Dispose()
            }

            $rect = New-Object System.Drawing.Rectangle(0, 0, $sz, $sz)
            $bmpData = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
            try {
                $stride = $bmpData.Stride
                $raw = New-Object byte[] ($stride * $sz)
                [System.Runtime.InteropServices.Marshal]::Copy($bmpData.Scan0, $raw, 0, $raw.Length)
            } finally {
                $bmp.UnlockBits($bmpData)
            }

            $maskStride = [int]([Math]::Ceiling($sz / 32.0) * 4)
            $xorSize = $sz * $sz * 4
            $maskSize = $maskStride * $sz
            $ms = New-Object System.IO.MemoryStream
            $bw = New-Object System.IO.BinaryWriter($ms)

            # BITMAPINFOHEADER (40 bytes)
            $bw.Write([int32]40)
            $bw.Write([int32]$sz)
            $bw.Write([int32]($sz * 2))
            $bw.Write([int16]1)
            $bw.Write([int16]32)
            $bw.Write([int32]0)
            $bw.Write([int32]($xorSize + $maskSize))
            $bw.Write([int32]0)
            $bw.Write([int32]0)
            $bw.Write([int32]0)
            $bw.Write([int32]0)

            # XOR pixel data (bottom-up BGRA)
            for ($y = $sz - 1; $y -ge 0; $y--) {
                $bw.Write($raw, $y * $stride, $sz * 4)
            }

            # AND mask (bottom-up 1bpp)
            for ($y = $sz - 1; $y -ge 0; $y--) {
                $rowBytes = New-Object byte[] $maskStride
                $rowOff = $y * $stride
                for ($x = 0; $x -lt $sz; $x++) {
                    $alpha = $raw[$rowOff + ($x * 4) + 3]
                    if ($alpha -lt 128) {
                        $byteIdx = [int][Math]::Floor($x / 8)
                        $bitIdx = 7 - ($x % 8)
                        $rowBytes[$byteIdx] = $rowBytes[$byteIdx] -bor (1 -shl $bitIdx)
                    }
                }
                $bw.Write($rowBytes)
            }

            $bw.Flush()
            $entries.Add([pscustomobject]@{
                Size = $sz
                Bytes = $ms.ToArray()
            })
            $bw.Dispose()
            $ms.Dispose()
        } finally {
            $bmp.Dispose()
        }
    }

    $fs = [System.IO.File]::Create($Dst)
    try {
        $outBw = New-Object System.IO.BinaryWriter($fs)
        # ICONDIR (6 bytes)
        $outBw.Write([uint16]0)
        $outBw.Write([uint16]1)
        $outBw.Write([uint16]$entries.Count)

        $offset = 6 + (16 * $entries.Count)
        foreach ($e in $entries) {
            $dim = if ($e.Size -ge 256) { [byte]0 } else { [byte]$e.Size }
            $outBw.Write($dim)
            $outBw.Write($dim)
            $outBw.Write([byte]0)
            $outBw.Write([byte]0)
            $outBw.Write([uint16]1)
            $outBw.Write([uint16]32)
            $outBw.Write([uint32]$e.Bytes.Length)
            $outBw.Write([uint32]$offset)
            $offset += $e.Bytes.Length
        }
        foreach ($e in $entries) {
            $outBw.Write($e.Bytes)
        }
        $outBw.Flush()
    } finally {
        $fs.Dispose()
    }

    # Verify generated ICO can be loaded by Windows
    $testIcon = New-Object System.Drawing.Icon($Dst)
    $testIcon.Dispose()
} finally {
    $srcImg.Dispose()
}
'@

    $parentDir = Split-Path $TargetIco -Parent
    if (-not (Test-Path $parentDir)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }

    $canLoadDrawing = $false
    try {
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop
        $null = [System.Drawing.Bitmap]
        $canLoadDrawing = $true
    } catch {
        $canLoadDrawing = $false
    }

    if ($canLoadDrawing) {
        $sb = [ScriptBlock]::Create($helperCode)
        & $sb $SourcePng $TargetIco
    } else {
        $tempPs1 = Join-Path ([System.IO.Path]::GetTempPath()) ("make_ico_{0}.ps1" -f ([guid]::NewGuid().ToString("N")))
        try {
            Set-Content -Path $tempPs1 -Value $helperCode -Encoding UTF8
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $tempPs1 $SourcePng $TargetIco
            if ($LASTEXITCODE -ne 0) {
                throw "图标生成失败 (exit=$LASTEXITCODE)"
            }
        } finally {
            Remove-Item $tempPs1 -Force -ErrorAction SilentlyContinue
        }
    }
}

function Confirm-OrAutoInstall([string]$PromptText) {
    if ($AutoInstallDeps) { return $true }
    $ans = Read-Host "$PromptText [Y/n]"
    return ([string]::IsNullOrWhiteSpace($ans) -or $ans.Trim().ToLowerInvariant() -in @("y", "yes"))
}

function Ensure-GodotExportTemplates {
    param(
        [string]$TemplateVer,
        [string]$ReleaseTag
    )

    $appDataTemplates = Join-Path $env:APPDATA "Godot\export_templates\$TemplateVer"
    $repoTemplates = Join-Path $RepoRoot "export_templates\$TemplateVer"
    $requiredFile = "windows_release_x86_64.exe"

    if (Test-Path (Join-Path $appDataTemplates $requiredFile)) {
        Write-Host "已检测到 Godot 导出模板: $appDataTemplates" -ForegroundColor Green
        return
    }

    if (Test-Path (Join-Path $repoTemplates $requiredFile)) {
        Write-Host "在仓库目录检测到导出模板，正在同步到 Godot 用户目录..." -ForegroundColor Yellow
        New-Item -ItemType Directory -Path $appDataTemplates -Force | Out-Null
        Copy-Item -Path (Join-Path $repoTemplates "*") -Destination $appDataTemplates -Recurse -Force
        return
    }

    Write-Host "未检测到 Godot $TemplateVer 导出模板 ($appDataTemplates)。" -ForegroundColor Yellow
    $downloadUrl = "https://github.com/godotengine/godot/releases/download/$ReleaseTag/Godot_v${ReleaseTag}_export_templates.tpz"
    Write-Host "官方模板下载地址: $downloadUrl"

    if (-not (Confirm-OrAutoInstall "是否自动下载并安装 Godot $TemplateVer 官方导出模板？")) {
        throw "缺少导出模板。请打开 Godot 编辑器 -> Editor -> Manage Export Templates... 下载安装后再重试。"
    }

    $tempZip = Join-Path ([System.IO.Path]::GetTempPath()) "Godot_v${ReleaseTag}_export_templates.zip"
    $tempExtract = Join-Path ([System.IO.Path]::GetTempPath()) ("godot_tpl_{0}" -f ([guid]::NewGuid().ToString("N")))
    try {
        Write-Host "正在下载导出模板（体积较大，请稍候）..." -ForegroundColor Cyan
        Invoke-WebRequest -Uri $downloadUrl -OutFile $tempZip -UseBasicParsing
        Write-Host "正在解压模板到: $appDataTemplates" -ForegroundColor Cyan
        Expand-Archive -Path $tempZip -DestinationPath $tempExtract -Force
        $innerDir = Join-Path $tempExtract "templates"
        $copyFrom = if (Test-Path $innerDir) { $innerDir } else { $tempExtract }
        New-Item -ItemType Directory -Path $appDataTemplates -Force | Out-Null
        Copy-Item -Path (Join-Path $copyFrom "*") -Destination $appDataTemplates -Recurse -Force
    } finally {
        Remove-Item $tempZip -Force -ErrorAction SilentlyContinue
        Remove-Item $tempExtract -Recurse -Force -ErrorAction SilentlyContinue
    }

    if (-not (Test-Path (Join-Path $appDataTemplates $requiredFile))) {
        throw "导出模板安装未包含 $requiredFile，请改用 Godot 编辑器内 Manage Export Templates 下载。"
    }
    Write-Host "导出模板安装完成。" -ForegroundColor Green
}

function Ensure-WindowsExportPreset {
    param(
        [string]$PresetName,
        [string]$ExportPathRel,
        [string]$Version
    )

    $rceditPath = Find-RceditExe
    $modifyRes = if ($rceditPath) { "true" } else { "false" }
    $iconEntry = if ($rceditPath) { "res://assets/textures/icon.png" } else { "" }

    $newPresetBlock = @"
[preset.NEXT_IDX]

name="$PresetName"
platform="Windows Desktop"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="$ExportPathRel"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false
script_export_mode=2
script_encryption_key=""

[preset.NEXT_IDX.options]

custom_template/debug=""
custom_template/release=""
debug/export_console_wrapper=0
binary_format/embed_pck=true
texture_format/bptc=true
texture_format/s3tc=true
texture_format/etc=false
texture_format/etc2=false
binary_format/architecture="x86_64"
codesign/enable=false
application/modify_resources=$modifyRes
application/icon="$iconEntry"
application/file_version="$Version"
application/product_version="$Version"
application/company_name="SoloTowerDefense"
application/product_name="保卫地球 (Defend Earth)"
application/file_description="保卫地球 (Defend Earth) 塔防游戏"
"@

    if (-not (Test-Path $PresetsFile)) {
        $content = $newPresetBlock.Replace("NEXT_IDX", "0")
        [System.IO.File]::WriteAllText($PresetsFile, $content, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "已生成默认 Windows 导出预设: $PresetsFile" -ForegroundColor Green
        return
    }

    $existing = Get-Content -Path $PresetsFile -Raw -Encoding UTF8
    if ($existing -match ('name="' + [regex]::Escape($PresetName) + '"')) {
        Write-Host "已检测到现有导出预设 `"$PresetName`": $PresetsFile" -ForegroundColor Green
        return
    }

    $matches = [regex]::Matches($existing, '\[preset\.(\d+)\]')
    $nextIdx = 0
    foreach ($m in $matches) {
        $idx = [int]$m.Groups[1].Value
        if ($idx -ge $nextIdx) { $nextIdx = $idx + 1 }
    }
    $appendContent = "`r`n" + $newPresetBlock.Replace("NEXT_IDX", $nextIdx.ToString())
    [System.IO.File]::AppendAllText($PresetsFile, $appendContent, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "已向现有 export_presets.cfg 追加 preset.$nextIdx ($PresetName)" -ForegroundColor Green
}

# 0. Icon-only mode (useful for quick validation)
if ($IconOnly) {
    Write-Step "生成并校验 Windows 应用图标 (.ico)"
    if (-not (Test-Path $IconPngPath)) { throw "未找到图标源文件: $IconPngPath" }
    Convert-PngToIco -SourcePng $IconPngPath -TargetIco $IconIcoPath
    Write-Host "图标已生成并通过校验: $IconIcoPath" -ForegroundColor Green
    exit 0
}

# 1. Locate Godot
Write-Step "1/6 查找本机 Godot 引擎"
$godotExe = Find-GodotConsoleExe
if (-not $godotExe) {
    throw "未找到 Godot 可执行文件。请先安装 Godot 4.7+，或设置环境变量 `$env:GODOT_EXE 后重试。"
}
Write-Host "使用 Godot: $godotExe" -ForegroundColor Green

$rawVer = (& $godotExe --headless --version 2>&1 | Select-Object -First 1).ToString().Trim()
if ($rawVer -notmatch '^(\d+\.\d+(?:\.\d+)?)\.([a-zA-Z0-9_-]+)') {
    throw "无法解析 Godot 版本号: $rawVer"
}
$verNum = $Matches[1]
$verStatus = $Matches[2]
$templateVer = "$verNum.$verStatus"
$releaseTag = "$verNum-$verStatus"
Write-Host "检测到引擎版本: $templateVer"

# 2. Check Export Templates
Write-Step "2/6 检查 Godot 导出模板"
Ensure-GodotExportTemplates -TemplateVer $templateVer -ReleaseTag $releaseTag

# 3. Ensure import cache & export preset
Write-Step "3/6 检查资源导入缓存与导出预设"
$cacheFile = Join-Path $RepoRoot ".godot\global_script_class_cache.cfg"
if (-not (Test-Path $cacheFile)) {
    Write-Host "首次构建，正在导入项目资源与脚本类..." -ForegroundColor Yellow
    & $godotExe --headless --path $RepoRoot --import
    if ($LASTEXITCODE -ne 0) { throw "Godot 资源导入失败 (exit=$LASTEXITCODE)" }
}

Ensure-WindowsExportPreset -PresetName $PresetName -ExportPathRel "build/windows/staging/$ExportExeName" -Version $AppVersion

# 4. Prepare build directories & icon
Write-Step "4/6 生成应用图标并导出游戏主体 (.exe)"
if (Test-Path $StagingDir) {
    Remove-Item $StagingDir -Recurse -Force
}
New-Item -ItemType Directory -Path $StagingDir -Force | Out-Null
New-Item -ItemType Directory -Path $PortableDir -Force | Out-Null
New-Item -ItemType Directory -Path $InstallerOutDir -Force | Out-Null

if (Test-Path $IconPngPath) {
    Convert-PngToIco -SourcePng $IconPngPath -TargetIco $IconIcoPath
    Copy-Item -Path $IconIcoPath -Destination (Join-Path $StagingDir "app_icon.ico") -Force
    Write-Host "已生成游戏图标: $IconIcoPath" -ForegroundColor Green
}

& $godotExe --headless --path $RepoRoot --export-release $PresetName $ExportExePath
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $ExportExePath)) {
    throw "Godot 导出失败 (exit=$LASTEXITCODE)。请检查导出模板与预设配置。"
}
Write-Host "游戏可执行程序已导出: $ExportExePath" -ForegroundColor Green

# 5. Build portable zip
Write-Step "5/6 生成绿色免安装压缩包 (.zip)"
$portableZipPath = Join-Path $PortableDir "DefendEarth_Portable_v$AppVersion.zip"
if (Test-Path $portableZipPath) { Remove-Item $portableZipPath -Force }
Compress-Archive -Path (Join-Path $StagingDir "*") -DestinationPath $portableZipPath -CompressionLevel Optimal
Write-Host "绿色版压缩包已生成: $portableZipPath" -ForegroundColor Green

if ($SkipInstaller) {
    Write-Host ""
    Write-Host "已按 -SkipInstaller 跳过安装程序编译，全部完成！" -ForegroundColor Green
    exit 0
}

# 6. Compile Windows Setup.exe using Inno Setup 6
Write-Step "6/6 编译 Windows 安装包 (Setup.exe)"
$isccExe = Find-IsccExe
if (-not $isccExe) {
    Write-Host "未检测到 Inno Setup 6 (ISCC.exe)。" -ForegroundColor Yellow
    $winget = Get-Command "winget" -ErrorAction SilentlyContinue
    if ($winget -and (Confirm-OrAutoInstall "是否通过 winget 自动安装 Inno Setup 6 (JRSoftware.InnoSetup)？")) {
        & $winget.Source install --id JRSoftware.InnoSetup -e --accept-source-agreements --accept-package-agreements
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
        $isccExe = Find-IsccExe
    }
}

if (-not $isccExe) {
    Write-Host "未能自动定位 Inno Setup 6。" -ForegroundColor Red
    Write-Host "绿色版压缩包已成功生成于: $portableZipPath" -ForegroundColor Yellow
    Write-Host "如需生成 Setup.exe 安装包，请安装 Inno Setup 6 后重新运行本脚本："
    Write-Host "  winget install JRSoftware.InnoSetup"
    exit 1
}

$innoDir = Split-Path $isccExe -Parent
$zhIslPath = Join-Path $innoDir "Languages\ChineseSimplified.isl"
$useZhIsl = if (Test-Path $zhIslPath) { 1 } else { 0 }
$setupBaseName = "DefendEarth_Setup_v$AppVersion"
$setupExePath = Join-Path $InstallerOutDir "$setupBaseName.exe"

Write-Host "使用 Inno Setup: $isccExe (UseChineseIsl=$useZhIsl)" -ForegroundColor Cyan
& $isccExe `
    "/DAppVersion=$AppVersion" `
    "/DSourceDir=$StagingDir" `
    "/DOutputDir=$InstallerOutDir" `
    "/DOutputBaseFilename=$setupBaseName" `
    "/DAppIconFile=$IconIcoPath" `
    "/DUseChineseIsl=$useZhIsl" `
    $IssTemplate

if ($LASTEXITCODE -ne 0 -or -not (Test-Path $setupExePath)) {
    throw "Inno Setup 编译失败 (exit=$LASTEXITCODE)"
}

$setupSizeMb = [Math]::Round((Get-Item $setupExePath).Length / 1MB, 2)
$zipSizeMb = [Math]::Round((Get-Item $portableZipPath).Length / 1MB, 2)

Write-Host ""
Write-Host "==========================================" -ForegroundColor Green
Write-Host " 打包完成！可直接分发以下任意产物：" -ForegroundColor Green
Write-Host "  1. Windows 安装包 : $setupExePath ($setupSizeMb MB)" -ForegroundColor Green
Write-Host "  2. 绿色免安装版   : $portableZipPath ($zipSizeMb MB)" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
