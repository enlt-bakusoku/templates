#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if ($env:OS -ne 'Windows_NT') {
    throw 'Run this script in Windows PowerShell or PowerShell on Windows.'
}

$miseCommand = Get-Command mise -CommandType Application -ErrorAction SilentlyContinue
$defaultMise = Join-Path $env:USERPROFILE '.local\bin\mise.exe'
if ($miseCommand) {
    $miseBin = $miseCommand.Source
} elseif (Test-Path $defaultMise) {
    $miseBin = $defaultMise
} else {
    # Official installer: current user only, no administrator rights required.
    $installer = Join-Path ([IO.Path]::GetTempPath()) ([IO.Path]::GetRandomFileName() + '.ps1')
    $previousInstallPath = $env:MISE_INSTALL_PATH
    try {
        $env:MISE_INSTALL_PATH = $defaultMise
        Invoke-WebRequest -UseBasicParsing 'https://mise.run/powershell' -OutFile $installer
        & $installer
        if (-not (Test-Path $defaultMise)) { throw 'mise installation failed.' }
    } finally {
        $env:MISE_INSTALL_PATH = $previousInstallPath
        Remove-Item $installer -Force -ErrorAction SilentlyContinue
    }
    $miseBin = $defaultMise
}

function Invoke-Mise {
    param([Parameter(Mandatory = $true)][string[]]$MiseArguments)
    # Pass an explicit array: PowerShell consumes a bare -- in function calls.
    & $miseBin @MiseArguments
    if ($LASTEXITCODE -ne 0) { throw "mise failed (exit $LASTEXITCODE): $MiseArguments" }
}

Push-Location $env:USERPROFILE
try {
    Invoke-Mise -MiseArguments @('use', '--global', 'node@24', 'java@temurin-21', 'pnpm@10.34.9')

    # Use the all-hosts profile of the PowerShell edition running this script.
    $profilePath = $PROFILE.CurrentUserAllHosts
    $activation = "(& '" + $miseBin.Replace("'", "''") + "' activate pwsh) | Out-String | Invoke-Expression"
    New-Item -ItemType Directory -Force (Split-Path $profilePath) | Out-Null
    if (-not (Test-Path $profilePath)) {
        New-Item -ItemType File $profilePath | Out-Null
    }
    if (-not (Select-String -Path $profilePath -SimpleMatch -Pattern $activation -Quiet)) {
        Add-Content -Path $profilePath -Value "`n# bakusoku: mise development tools`n$activation" -Encoding UTF8
    }

    Invoke-Mise -MiseArguments @('--version')
    Invoke-Mise -MiseArguments @('exec', '--', 'node', '--version')
    Invoke-Mise -MiseArguments @('exec', '--', 'java', '-version')
    Invoke-Mise -MiseArguments @('exec', '--', 'pnpm', '--version')
    Write-Host 'Setup complete. Open a new PowerShell terminal and restart your editor.'
} finally {
    Pop-Location
}
