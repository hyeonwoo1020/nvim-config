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

function Get-NvimCommandOutput {
    param([string]$Command, [string[]]$Arguments = @())
    $executable = Get-Command $Command -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $executable) { return $null }
    try {
        $output = & $executable.Source @Arguments 2>$null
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

function Get-NvimPythonVersion {
    $python = Get-Command python.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $version = $null
    # Do not invoke the Windows Store placeholder when Python is not installed.
    if ($python -and $python.Source -notmatch '\\Microsoft\\WindowsApps\\') {
        $version = Get-NvimVersion (Get-NvimCommandOutput 'python.exe' @('--version'))
        if ($version -and $version -ge [version]'3.10.0') { return $version }
    }
    $launcherVersion = Get-NvimVersion (Get-NvimCommandOutput 'py.exe' @('-3', '--version'))
    if ($launcherVersion) { return $launcherVersion }
    return $version
}

function Get-NvimDependencyState {
    $specs = @(
        @{ Name = 'Git'; Command = 'git.exe'; Minimum = '2.19.0'; Requirement = '>=2.19' }
        @{ Name = 'Neovim'; Command = 'nvim.exe'; Minimum = '0.11.3'; Requirement = '>=0.11.3, LuaJIT' }
        @{ Name = 'ripgrep'; Command = 'rg.exe'; Minimum = '0.0.0'; Requirement = 'available' }
        @{ Name = 'Node.js'; Command = 'node.exe'; Minimum = '22.0.0'; Requirement = '>=22, LTS' }
        @{ Name = 'npm'; Command = 'npm.cmd'; Minimum = '7.0.0'; Requirement = '>=7' }
        @{ Name = 'Python 3'; Command = 'python.exe'; Minimum = '3.10.0'; Requirement = '>=3.10' }
    )

    foreach ($spec in $specs) {
        if ($spec.Name -eq 'Python 3') {
            $version = Get-NvimPythonVersion
            $ready = $null -ne $version -and $version -ge [version]$spec.Minimum
        } else {
            $output = Get-NvimCommandOutput $spec.Command @('--version')
            $version = Get-NvimVersion $output
            $ready = $null -ne $version -and $version -ge [version]$spec.Minimum
            if ($spec.Name -eq 'Neovim') { $ready = $ready -and $output -match 'LuaJIT' }
            if ($spec.Name -eq 'Node.js') {
                $lts = Get-NvimCommandOutput 'node.exe' @('-p', 'Boolean(process.release.lts)')
                $ready = $ready -and $lts -eq 'true'
            }
        }
        [pscustomobject]@{
            Name = $spec.Name
            Ready = $ready
            Version = if ($version) { $version.ToString() } else { 'not found or version unavailable' }
            Requirement = $spec.Requirement
            Required = $true
        }
    }

    foreach ($command in @('powershell.exe', 'tar.exe', 'curl.exe', 'clip.exe')) {
        [pscustomobject]@{
            Name = $command
            Ready = [bool](Get-Command $command -CommandType Application -ErrorAction SilentlyContinue)
            Version = 'Windows utility'
            Requirement = 'available'
            Required = $true
        }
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
}

function Test-NvimDependencies {
    if ($env:OS -ne 'Windows_NT') { throw 'This script requires Windows 10/11.' }
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'A 64-bit Windows installation is required.' }

    $failed = $false
    foreach ($item in @(Get-NvimDependencyState)) {
        $label = if ($item.Ready) { 'OK' } elseif ($item.Required) { 'MISSING/OLD' } else { 'OPTIONAL' }
        Write-Host ('[{0}] {1}: {2} (requires {3})' -f $label, $item.Name, $item.Version, $item.Requirement)
        if (-not $item.Ready -and $item.Required) { $failed = $true }
        if (-not $item.Ready -and -not $item.Required) {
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
