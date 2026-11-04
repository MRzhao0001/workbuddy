<#
  memory-sync.ps1  —  WorkBuddy 记忆仓库同步脚本
  位置：%USERPROFILE%\.workbuddy\memory-sync.ps1

  用法：
    .\memory-sync.ps1 push              收集各工作区 memory + 提交（有远端则推送）
    .\memory-sync.ps1 push -Message "x" 自定义提交信息
    .\memory-sync.ps1 pull              从仓库还原到本机各工作区
    .\memory-sync.ps1 pull -Force       工作区目录不存在时也创建并还原
    .\memory-sync.ps1 status            查看仓库状态

  说明：
    用户级记忆（MEMORY.md / memory\ / skills\）本身就在仓库根目录，
    直接由 git 跟踪，无需拷贝。
    只有分散在 WorkBuddy\<工作区>\.workbuddy\memory 的日志需要「收集」，
    统一镜像到仓库的 workspaces\<工作区名>\ 下。
#>
[CmdletBinding()]
param(
    [ValidateSet('push', 'pull', 'status')]
    [string]$Mode = 'push',

    [string]$Message = '',

    [switch]$Force
)

$ErrorActionPreference = 'Stop'

$Root         = Split-Path -Parent $MyInvocation.MyCommand.Path
$WorkspaceSrc = Join-Path $env:USERPROFILE 'WorkBuddy'
$RepoWs       = Join-Path $Root 'workspaces'

function Write-Step([string]$Text) {
    Write-Host ""
    Write-Host "==> $Text" -ForegroundColor Cyan
}

# robocopy 镜像；返回码 < 8 视为成功
function Sync-Dir {
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Target
    )
    if (-not (Test-Path -LiteralPath $Source)) { return }
    New-Item -ItemType Directory -Force -Path $Target | Out-Null
    robocopy $Source $Target /MIR /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
    $code = $LASTEXITCODE
    $global:LASTEXITCODE = 0
    if ($code -ge 8) {
        throw "robocopy failed ($code): $Source -> $Target"
    }
}

function Has-Remote {
    $r = git -C $Root remote
    return [bool]$r
}

# ---------------------------------------------------------------- push
function Invoke-Push {
    Write-Step "收集各工作区 memory -> workspaces\"
    $count = 0
    if (Test-Path -LiteralPath $WorkspaceSrc) {
        Get-ChildItem -LiteralPath $WorkspaceSrc -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            $src = Join-Path $_.FullName '.workbuddy\memory'
            if (Test-Path -LiteralPath $src) {
                $dst = Join-Path $RepoWs $_.Name
                Sync-Dir -Source $src -Target $dst
                $n = @(Get-ChildItem -LiteralPath $src -File -ErrorAction SilentlyContinue).Count
                Write-Host ("    {0}  ({1} files)" -f $_.Name, $n)
                $count++
            }
        }
    }
    if ($count -eq 0) { Write-Host "    (no workspace memory found)" -ForegroundColor Yellow }

    Write-Step "提交到 Git"
    git -C $Root add -A
    $changes = git -C $Root status --porcelain
    if (-not $changes) {
        Write-Host "    无变化，跳过提交。" -ForegroundColor Yellow
    }
    else {
        if ([string]::IsNullOrWhiteSpace($Message)) {
            $Message = "memory: sync " + (Get-Date -Format 'yyyy-MM-dd HH:mm')
        }
        git -C $Root commit -q -m $Message
        if ($LASTEXITCODE -ne 0) { throw "git commit failed" }
        Write-Host "    已提交: $Message"
        $stat = git -C $Root show --stat --oneline HEAD | Select-Object -Skip 1
        $stat | ForEach-Object { Write-Host "    $_" }
    }

    if (Has-Remote) {
        Write-Step "推送到远端"
        git -C $Root push -q
        if ($LASTEXITCODE -ne 0) { throw "git push failed（检查网络 / 凭据 / 分支上游）" }
        Write-Host "    推送完成。"
    }
    else {
        Write-Host ""
        Write-Host "    未配置远端，仅本地提交（已有版本历史，可随时补远端）。" -ForegroundColor Yellow
    }
}

# ---------------------------------------------------------------- pull
function Invoke-Pull {
    if (Has-Remote) {
        Write-Step "拉取远端最新"
        git -C $Root pull -q --ff-only
        if ($LASTEXITCODE -ne 0) { throw "git pull failed（本地有分叉？先 commit 或 stash）" }
    }

    Write-Step "还原到各工作区"
    if (-not (Test-Path -LiteralPath $RepoWs)) {
        Write-Host "    仓库内没有 workspaces\，无事可做。" -ForegroundColor Yellow
        return
    }
    foreach ($d in Get-ChildItem -LiteralPath $RepoWs -Directory) {
        $wsDir = Join-Path $WorkspaceSrc $d.Name
        if (-not (Test-Path -LiteralPath $wsDir) -and -not $Force) {
            Write-Host ("    跳过 {0}（本机无此工作区，加 -Force 可创建）" -f $d.Name) -ForegroundColor Yellow
            continue
        }
        $dst = Join-Path $wsDir '.workbuddy\memory'
        Sync-Dir -Source $d.FullName -Target $dst
        Write-Host ("    还原 {0}" -f $d.Name)
    }
    Write-Host ""
    Write-Host "    提示：用户级记忆（MEMORY.md / memory\ / skills\）已由 git 直接还原到仓库根目录。" -ForegroundColor Green
}

# -------------------------------------------------------------- status
function Invoke-Status {
    Write-Step "仓库: $Root"
    $branch = git -C $Root rev-parse --abbrev-ref HEAD
    Write-Host "    分支: $branch"
    Write-Host ("    远端: " + $(if (Has-Remote) { (git -C $Root remote get-url origin) } else { "(未配置)" }))

    Write-Step "未提交变更"
    $s = git -C $Root status --short
    if ($s) { $s | ForEach-Object { Write-Host "    $_" } } else { Write-Host "    (clean)" -ForegroundColor Green }

    Write-Step "最近提交"
    git -C $Root log --oneline -8 | ForEach-Object { Write-Host "    $_" }

    Write-Step "跟踪的文件数"
    $files = git -C $Root ls-files
    Write-Host ("    {0} files" -f @($files).Count)
}

switch ($Mode) {
    'push' { Invoke-Push }
    'pull' { Invoke-Pull }
    'status' { Invoke-Status }
}
