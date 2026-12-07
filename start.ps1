$ErrorActionPreference = "SilentlyContinue"

# Refresh PATH in case Godot was just installed
$env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")

function Find-GodotExe {
    if ($env:GODOT_EXE -and (Test-Path $env:GODOT_EXE)) {
        return $env:GODOT_EXE
    }

    foreach ($cmdName in @("godot", "godot4")) {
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
        $found = Get-ChildItem -Path $root -Recurse -Depth 4 -Filter "*Godot*.exe" -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notlike "*console*" } |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 1
        if ($found) { return $found.FullName }
    }

    return $null
}

$godotExe = Find-GodotExe
if (-not $godotExe) {
    Write-Host "未自动找到 Godot 可执行文件。" -ForegroundColor Yellow
    Write-Host "请通过以下任一方式启动："
    Write-Host "  1. 从开始菜单打开 Godot，导入 $PSScriptRoot\project.godot"
    Write-Host "  2. 设置环境变量 `$env:GODOT_EXE = '你的Godot.exe路径' 后重新运行 .\start.ps1"
    exit 1
}

$cacheFile = Join-Path $PSScriptRoot ".godot\global_script_class_cache.cfg"
if (-not (Test-Path $cacheFile)) {
    Write-Host "首次运行，正在导入资源与注册脚本类..." -ForegroundColor Cyan
    & $godotExe --headless --path $PSScriptRoot --import | Out-Null
}

Write-Host "正在使用 Godot 启动项目: $godotExe" -ForegroundColor Green
Start-Process -FilePath $godotExe -ArgumentList "--path", "`"$PSScriptRoot`""
