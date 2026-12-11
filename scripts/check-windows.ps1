#Requires -Version 5.1
<#
.SYNOPSIS
Checks the external dependencies used by this Neovim configuration.
.EXAMPLE
./scripts/check-windows.ps1
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-NvimCommandPath {
    param([string]$Command)
    $executable = Get-Command $Command -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($executable) { return $executable.Source }

    # Match Telescope's fallback for terminals opened before ripgrep was installed.
    if ($Command -eq 'rg.exe' -and $env:LOCALAPPDATA) {
        $winget = Join-Path $env:LOCALAPPDATA 'Microsoft/WinGet'
        $link = Join-Path $winget 'Links/rg.exe'
        if (Test-Path -LiteralPath $link -PathType Leaf) { return $link }
        $packages = Get-ChildItem -LiteralPath (Join-Path $winget 'Packages') -Directory -Filter 'BurntSushi.ripgrep.*' -ErrorAction SilentlyContinue
        foreach ($package in $packages) {
            $candidate = Get-ChildItem -LiteralPath $package.FullName -File -Filter rg.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($candidate) { return $candidate.FullName }
        }
    }
    return $null
}

function Test-NvimCommand {
    param([string]$Command)
    return $null -ne (Get-NvimCommandPath $Command)
}

function Get-NvimCommandOutput {
    param([string]$Command, [string[]]$Arguments = @())
    $executable = Get-NvimCommandPath $Command
    if (-not $executable) { return $null }
    try {
        $output = & $executable @Arguments 2>$null
        if ($LASTEXITCODE -eq 0) { return ($output -join "`n").Trim() }
    } catch {
        return $null
    }
    return $null
}

function Get-NvimVersion {
    param([AllowNull()][string]$Text)
    if ($Text -match '(\d+\.\d+\.\d+)') { return [version]$Matches[1] }
    return $null
}

function Get-NvimDependencyState {
    $specs = @(
        @{ Name = 'Git'; Command = 'git.exe'; Minimum = '2.19.0'; Requirement = '>=2.19' }
        @{ Name = 'Neovim'; Command = 'nvim.exe'; Minimum = '0.11.3'; Requirement = '>=0.11.3, LuaJIT' }
        @{ Name = 'ripgrep'; Command = 'rg.exe'; Minimum = '0.0.0'; Requirement = 'available' }
        # TypeScript Language Server 6.1.0 declares node >=22.22.2.
        @{ Name = 'Node.js'; Command = 'node.exe'; Minimum = '22.22.2'; Requirement = '>=22.22.2 (TypeScript LSP)' }
        @{ Name = 'npm'; Command = 'npm.cmd'; Minimum = ''; Requirement = 'available (Mason npm packages)' }
    )

    foreach ($spec in $specs) {
        $output = Get-NvimCommandOutput $spec.Command @('--version')
        $version = Get-NvimVersion $output
        $ready = $null -ne $version
        if ($spec.Minimum) { $ready = $ready -and $version -ge [version]$spec.Minimum }
        if ($spec.Name -eq 'Neovim') { $ready = $ready -and $output -match 'LuaJIT' }
        [pscustomobject]@{
            Name = $spec.Name
            Ready = $ready
            Version = if ($version) { $version.ToString() } else { 'not found or version unavailable' }
            Requirement = $spec.Requirement
            Required = $true
        }
    }

    # Mason uses PowerShell for the ZIP assets of clangd, LemMinX and LuaLS on Windows.
    $shell = if (Test-NvimCommand 'pwsh.exe') { 'pwsh.exe' } elseif (Test-NvimCommand 'powershell.exe') { 'powershell.exe' } else { $null }
    $capabilities = ''
    if ($shell) {
        $probe = 'if (Get-Command Microsoft.PowerShell.Archive\Expand-Archive -ErrorAction SilentlyContinue) { Write-Output zip }; if (Get-Command Invoke-WebRequest -ErrorAction SilentlyContinue) { Write-Output download }'
        $capabilities = [string](Get-NvimCommandOutput $shell @('-NoProfile', '-NonInteractive', '-Command', $probe))
    }
    [pscustomobject]@{
        Name = 'ZIP extraction (Mason)'
        Ready = $capabilities -match '(?m)^zip$'
        Version = if ($shell) { $shell } else { 'unavailable' }
        Requirement = 'PowerShell with Expand-Archive'
        Required = $true
    }
    $downloader = if (Test-NvimCommand 'curl.exe') { 'curl.exe' } elseif (Test-NvimCommand 'wget.exe') { 'wget.exe' } elseif ($capabilities -match '(?m)^download$') { 'Invoke-WebRequest' } else { $null }
    [pscustomobject]@{
        Name = 'Download (Mason)'
        Ready = [bool]$downloader
        Version = if ($downloader) { $downloader } else { 'unavailable' }
        Requirement = 'curl, wget or PowerShell Invoke-WebRequest'
        Required = $true
    }

    $sdks = Get-NvimCommandOutput 'dotnet.exe' @('--list-sdks')
    $sdkVersions = @([regex]::Matches([string]$sdks, '(?m)^(\S+)\s+\[') | ForEach-Object { $_.Groups[1].Value })
    [pscustomobject]@{
        Name = '.NET SDK (C#)'
        Ready = $sdks -match '(?m)^10\.0\.\d+\s+\['
        Version = if ($sdkVersions.Count) { $sdkVersions -join ', ' } else { 'not found or SDK unavailable' }
        Requirement = '10.0 SDK'
        Required = $false
    }

    $clipboard = if (Test-NvimCommand 'win32yank.exe') { 'win32yank' } elseif ((Test-NvimCommand 'putclip.exe') -and (Test-NvimCommand 'getclip.exe')) { 'putclip/getclip' } elseif ((Test-NvimCommand 'clip.exe') -and (Test-NvimCommand 'powershell.exe')) { 'clip + powershell' } else { $null }
    [pscustomobject]@{
        Name = 'System clipboard'
        Ready = [bool]$clipboard
        Version = if ($clipboard) { $clipboard } else { 'local provider not detected' }
        Requirement = 'optional; see :checkhealth vim.provider'
        Required = $false
    }
}

function Test-NvimDependencies {
    if ($env:OS -ne 'Windows_NT') { throw 'This script requires Windows 10/11.' }
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'A 64-bit Windows installation is required.' }

    $failed = $false
    foreach ($item in @(Get-NvimDependencyState)) {
        $label = if ($item.Ready) { 'OK' } elseif ($item.Required) { 'MISSING/OLD' } else { 'OPTIONAL' }
        Write-Host ('[{0}] {1}: {2} (requires {3})' -f $label, $item.Name, $item.Version, $item.Requirement)
        if (-not $item.Ready -and $item.Required) { $failed = $true }
        if (-not $item.Ready -and $item.Name -eq '.NET SDK (C#)') {
            Write-Host 'C# LSP will be disabled.'
        }
    }
    if ($failed) {
        Write-Host 'Dependency check failed. Install or update the reported requirements, then run this check again.'
        return $false
    }
    Write-Host 'All required Neovim dependencies are available.'
    return $true
}

if ($MyInvocation.InvocationName -ne '.') {
    try {
        if (Test-NvimDependencies) { exit 0 }
        exit 1
    } catch {
        [Console]::Error.WriteLine($_.Exception.Message)
        exit 1
    }
}
