<#
.SYNOPSIS
    Builds the solution and runs the unit tests of Dummy Drive Mirror Maker.

.DESCRIPTION
    1. Checks that every main-project source file is registered in the .vbproj.
    2. Builds 'Source\Dummy Drive Mirror Maker.sln' with the MSBuild of the newest Visual Studio
       (located with vswhere.exe), restoring packages.
    3. Runs the MSTest project with 'dotnet test --no-build'.

    The output reports the real results. A step that fails stops the script with a non-zero exit code.

.PARAMETER RepositoryRoot
    The root directory of the repository. Defaults to four levels above this script.

.PARAMETER Configuration
    Build configuration. Default: Debug.

.PARAMETER NoPause
    Do not wait for a key at the end (for agents and CI).
#>
[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Join-Path -Path $PSScriptRoot -ChildPath '..\..\..\..'),
    [ValidateSet('Debug', 'Release')]
    [string]$Configuration = 'Debug',
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'

function Complete-Script([int]$exitCode) {
    if (-not $NoPause) {
        Write-Host ''
        Write-Host 'Press any key to exit...'
        [void][System.Console]::ReadKey($true)
    }
    exit $exitCode
}

function Write-Step([string]$text) {
    Write-Host ''
    Write-Host "=== $text ===" -ForegroundColor Cyan
}

try {
    $root = (Resolve-Path -LiteralPath $RepositoryRoot).ProviderPath
    $solution = Join-Path -Path $root -ChildPath 'Source\Dummy Drive Mirror Maker.sln'
    $testProject = Join-Path -Path $root -ChildPath 'Source\Dummy Drive Mirror Maker.Tests\Dummy Drive Mirror Maker.Tests.vbproj'

    foreach ($path in @($solution, $testProject)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "File not found: '$path'."
        }
    }

    # 1. Project registration.
    Write-Step 'Checking .vbproj registration'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path -Path $PSScriptRoot -ChildPath 'Test-VbprojRegistration.ps1') -RepositoryRoot $root -NoPause
    if ($LASTEXITCODE -ne 0) {
        throw 'Some source files are not registered in the .vbproj.'
    }

    # 2. Build.
    Write-Step "Building ($Configuration)"
    $vswhere = Join-Path -Path ${env:ProgramFiles(x86)} -ChildPath 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path -LiteralPath $vswhere -PathType Leaf)) {
        throw "vswhere.exe not found: '$vswhere'. Is Visual Studio installed?"
    }
    $msbuild = & $vswhere -latest -prerelease -products * -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1
    if ([string]::IsNullOrWhiteSpace($msbuild)) {
        throw 'MSBuild.exe not found by vswhere.'
    }

    & $msbuild $solution /restore /m /nologo /verbosity:minimal "/p:Configuration=$Configuration"
    if ($LASTEXITCODE -ne 0) {
        throw "Build failed (exit code $LASTEXITCODE)."
    }

    # 3. Tests.
    Write-Step 'Running unit tests'
    & dotnet test $testProject --no-build --configuration $Configuration --nologo
    if ($LASTEXITCODE -ne 0) {
        throw "Some tests failed (exit code $LASTEXITCODE)."
    }

    Write-Host ''
    Write-Host 'OK: build and tests succeeded.' -ForegroundColor Green
    Complete-Script 0
}
catch {
    Write-Host ''
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Complete-Script 1
}
