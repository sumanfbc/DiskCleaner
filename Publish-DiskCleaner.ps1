#Requires -Version 5.1

<#
.SYNOPSIS
    Publishes DiskCleaner to GitHub and PowerShell Gallery.

.DESCRIPTION
    Automates the release process:
    1. Bumps version number
    2. Commits changes to git
    3. Pushes to GitHub
    4. Publishes to PowerShell Gallery

.PARAMETER BumpType
    Version bump type: Major, Minor, or Patch
    - Major: 1.0.0 -> 2.0.0 (breaking changes)
    - Minor: 1.0.0 -> 1.1.0 (new features)
    - Patch: 1.0.0 -> 1.0.1 (bug fixes)

.PARAMETER CommitMessage
    Custom commit message. If not provided, uses default.

.PARAMETER NuGetApiKey
    PowerShell Gallery API key. Uses $env:PsgApi if not provided.

.EXAMPLE
    .\Publish-DiskCleaner.ps1 -BumpType Patch
    Bumps patch version and publishes.

.EXAMPLE
    .\Publish-DiskCleaner.ps1 -BumpType Minor -CommitMessage "Add new feature"
    Bumps minor version with custom message.
#>

param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('Major', 'Minor', 'Patch')]
    [string]$BumpType,

    [string]$CommitMessage,

    [string]$NuGetApiKey = $env:PsgApi
)

$ErrorActionPreference = 'Stop'
$ModulePath = $PSScriptRoot
$ManifestPath = Join-Path $ModulePath 'DiskCleaner.psd1'

# Check if API key is available
if (-not $NuGetApiKey) {
    throw "NuGet API key not provided. Set `$env:PsgApi or use -NuGetApiKey parameter."
}

# Get current version
$manifest = Import-PowerShellDataFile $ManifestPath
$currentVersion = [version]$manifest.ModuleVersion

Write-Host "`n=== DiskCleaner Publisher ===" -ForegroundColor Cyan
Write-Host "Current version: $currentVersion" -ForegroundColor Yellow

# Calculate new version
$newVersion = switch ($BumpType) {
    'Major' { [version]::new($currentVersion.Major + 1, 0, 0) }
    'Minor' { [version]::new($currentVersion.Major, $currentVersion.Minor + 1, 0) }
    'Patch' { [version]::new($currentVersion.Major, $currentVersion.Minor, $currentVersion.Build + 1) }
}

Write-Host "New version: $newVersion" -ForegroundColor Green

# Update manifest version
$manifestContent = Get-Content $ManifestPath -Raw
$manifestContent = $manifestContent -replace "ModuleVersion\s*=\s*'$currentVersion'", "ModuleVersion     = '$newVersion'"
Set-Content $ManifestPath $manifestContent -NoNewline

Write-Host "`n[1/4] Version updated in manifest" -ForegroundColor Green

# Default commit message
if (-not $CommitMessage) {
    $CommitMessage = "Release v$newVersion"
}

# Git operations
Write-Host "[2/4] Committing to git..." -ForegroundColor Cyan
Set-Location $ModulePath
git add .
git commit -m $CommitMessage

Write-Host "[3/4] Pushing to GitHub..." -ForegroundColor Cyan
git push

Write-Host "[4/4] Publishing to PowerShell Gallery..." -ForegroundColor Cyan
Publish-Module -Path $ModulePath -NuGetApiKey $NuGetApiKey

Write-Host "`n=== Published Successfully! ===" -ForegroundColor Green
Write-Host "Version: $newVersion"
Write-Host "GitHub:  https://github.com/sumanfbc/DiskCleaner"
Write-Host "Gallery: https://www.powershellgallery.com/packages/DiskCleaner/$newVersion"
Write-Host ""
