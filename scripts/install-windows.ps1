#Requires -Version 5.1
<#
.SYNOPSIS
Installs the external dependencies used by this Neovim configuration.
.EXAMPLE
powershell -ExecutionPolicy Bypass -File .\scripts\install-windows.ps1
.EXAMPLE
.\scripts\install-windows.ps1 -Check
.EXAMPLE
.\scripts\install-windows.ps1 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param([switch]$Check)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Update-NvimSessionPath {
    $paths = @(
        [Environment]::GetEnvironmentVariable('Path', 'Machine')
        [Environment]::GetEnvironmentVariable('Path', 'User')
        $env:PATH
    ) -join ';'
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $unique = foreach ($path in ($paths -split ';')) {
        if ($path -and $seen.Add($path)) { $path }
    }
    $env:PATH = $unique -join ';'
}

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
        @{ Name = 'Git'; Package = 'Git.Git'; Command = 'git.exe'; Minimum = '2.19.0'; Target = '' }
        @{ Name = 'Neovim'; Package = 'Neovim.Neovim'; Command = 'nvim.exe'; Minimum = '0.11.3'; Target = '0.12.6' }
        @{ Name = 'ripgrep'; Package = 'BurntSushi.ripgrep.MSVC'; Command = 'rg.exe'; Minimum = '0.0.0'; Target = '' }
        @{ Name = 'Node.js LTS + npm'; Package = 'OpenJS.NodeJS.LTS'; Command = 'node.exe'; Minimum = '22.0.0'; Target = '' }
        @{ Name = 'Python 3'; Package = 'Python.Python.3.14'; Command = 'python.exe'; Minimum = '3.10.0'; Target = '' }
        @{ Name = '.NET 10 SDK'; Package = 'Microsoft.DotNet.SDK.10'; Command = 'dotnet.exe'; Minimum = '10.0.0'; Target = '' }
    )

    foreach ($spec in $specs) {
        $version = $null
        $ready = $false
        if ($spec.Name -eq 'Python 3') {
            $version = Get-NvimPythonVersion
            $ready = $null -ne $version -and $version -ge [version]$spec.Minimum
        } elseif ($spec.Name -eq '.NET 10 SDK') {
            $sdks = Get-NvimCommandOutput 'dotnet.exe' @('--list-sdks')
            if ($sdks -match '(?m)^(10\.0\.\d+)\s+\[') {
                $version = [version]$Matches[1]
                $ready = $true
            }
        } else {
            $output = Get-NvimCommandOutput $spec.Command @('--version')
            $version = Get-NvimVersion $output
            $ready = $null -ne $version -and $version -ge [version]$spec.Minimum
            if ($spec.Name -eq 'Neovim') { $ready = $ready -and $output -match 'LuaJIT' }
            if ($spec.Name -eq 'Node.js LTS + npm') {
                $lts = Get-NvimCommandOutput 'node.exe' @('-p', 'Boolean(process.release.lts)')
                $npm = Get-NvimVersion (Get-NvimCommandOutput 'npm.cmd' @('--version'))
                $ready = $ready -and $lts -eq 'true' -and $null -ne $npm -and $npm -ge [version]'7.0.0'
            }
        }
        [pscustomobject]@{
            Name = $spec.Name
            Package = $spec.Package
            Target = $spec.Target
            Ready = $ready
            Version = if ($version) { $version.ToString() } else { 'missing' }
        }
    }

    foreach ($command in @('powershell.exe', 'tar.exe', 'curl.exe', 'clip.exe')) {
        [pscustomobject]@{
            Name = $command
            Package = ''
            Target = ''
            Ready = [bool](Get-Command $command -CommandType Application -ErrorAction SilentlyContinue)
            Version = 'Windows built-in'
        }
    }
}

function Install-NvimWinget {
    # Microsoft's supported bootstrap; changes are scoped to the current user.
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    Install-PackageProvider -Name NuGet -Scope CurrentUser -Force | Out-Null
    Install-Module -Name Microsoft.WinGet.Client -Scope CurrentUser -Repository PSGallery -Force -AllowClobber
    Import-Module Microsoft.WinGet.Client -Force
    Repair-WinGetPackageManager
    Update-NvimSessionPath
    if (-not (Get-Command winget.exe -CommandType Application -ErrorAction SilentlyContinue)) {
        throw 'WinGet bootstrap failed. Install Microsoft App Installer and run this script again.'
    }
}

function Invoke-NvimDependencySetup {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param([switch]$Check)

    if ($env:OS -ne 'Windows_NT') { throw 'This script requires Windows 10/11.' }
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'A 64-bit Windows installation is required.' }
    $originalPath = $env:PATH
    try {
        Update-NvimSessionPath
        $state = @(Get-NvimDependencyState)
        foreach ($item in $state) {
            $label = if ($item.Ready) { 'OK' } else { 'MISSING/OLD' }
            Write-Host ('[{0}] {1}: {2}' -f $label, $item.Name, $item.Version)
        }
        $missing = @($state | Where-Object { -not $_.Ready })
        if ($Check) {
            if ($missing.Count) { throw 'Some requirements are missing or too old. Run this script without -Check to install them.' }
            Write-Host 'All Neovim dependencies are available.'
            return
        }

        $builtins = @($missing | Where-Object { -not $_.Package })
        if ($builtins.Count) {
            throw ('Required Windows utilities are missing: ' + (($builtins | ForEach-Object Name) -join ', '))
        }
        if ($missing.Count -and -not (Get-Command winget.exe -CommandType Application -ErrorAction SilentlyContinue)) {
            if ($PSCmdlet.ShouldProcess('Current user', 'Install WinGet through Microsoft.WinGet.Client')) {
                Install-NvimWinget
            }
        }

        foreach ($item in $missing) {
            $description = 'Install/upgrade ' + $item.Package
            if ($item.Target) { $description += ' ' + $item.Target }
            if (-not $PSCmdlet.ShouldProcess($item.Name, $description)) { continue }
            $arguments = @(
                'install', '--id', $item.Package, '--exact', '--source', 'winget',
                '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity'
            )
            if ($item.Target) { $arguments += @('--version', $item.Target) }
            & winget.exe @arguments
            $installExit = $LASTEXITCODE
            Update-NvimSessionPath
            $installed = Get-NvimDependencyState | Where-Object Name -eq $item.Name
            if (-not $installed.Ready) {
                throw ('Requirement is still unavailable after installing {0} (exit {1}). Check the WinGet output and PATH.' -f $item.Package, $installExit)
            }
            Write-Host ('[OK] {0}: {1}' -f $installed.Name, $installed.Version)
        }
        if ($WhatIfPreference) { return }
        if (@(Get-NvimDependencyState | Where-Object { -not $_.Ready }).Count) {
            throw 'Dependency verification failed.'
        }
        Write-Host 'Dependencies ready. Open a new terminal and start nvim to receive installer PATH changes.'
        Write-Host 'lazy.nvim and Mason install the configured plugins and language servers when you start editing.'
    } finally {
        if ($Check -or $WhatIfPreference) { $env:PATH = $originalPath }
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    try {
        Invoke-NvimDependencySetup -Check:$Check -WhatIf:$WhatIfPreference
    } catch {
        [Console]::Error.WriteLine($_.Exception.Message)
        exit 1
    }
}
