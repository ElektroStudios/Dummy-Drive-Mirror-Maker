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
    if ([System.Environment]::OSVersion.Platform -ne [System.PlatformID]::Win32NT) {
        throw 'Full verification requires Windows (.NET Framework 4.8, WinForms and native filesystem tests).'
    }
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
    & (Join-Path -Path $PSScriptRoot -ChildPath 'Test-VbprojRegistration.ps1') -RepositoryRoot $root -NoPause
    if ($LASTEXITCODE -ne 0) {
        throw 'Some source files are not registered in the .vbproj.'
    }

    # 2. Build.
    Write-Step "Building ($Configuration)"
    $dotnet = Get-Command -Name 'dotnet.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($null -eq $dotnet) { throw 'The .NET SDK (dotnet.exe) was not found on PATH.' }
    $msbuildCommand = Get-Command -Name 'MSBuild.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($null -ne $msbuildCommand) {
        $msbuild = $msbuildCommand.Source
    } else {
        $vswhere = Join-Path -Path ${env:ProgramFiles(x86)} -ChildPath 'Microsoft Visual Studio\Installer\vswhere.exe'
        if (-not (Test-Path -LiteralPath $vswhere -PathType Leaf)) {
            throw "MSBuild.exe is not on PATH and vswhere.exe was not found: '$vswhere'."
        }
        $candidates = @(& $vswhere -latest -prerelease -products '*' -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe')
        if ($LASTEXITCODE -ne 0) { throw "vswhere failed (exit code $LASTEXITCODE)." }
        $msbuild = $candidates | Select-Object -First 1
        if ([string]::IsNullOrWhiteSpace($msbuild) -or -not (Test-Path -LiteralPath $msbuild -PathType Leaf)) {
            throw 'MSBuild.exe not found by vswhere.'
        }
    }

    & $msbuild $solution /restore /m /nologo /verbosity:minimal "/p:Configuration=$Configuration"
    if ($LASTEXITCODE -ne 0) {
        throw "Build failed (exit code $LASTEXITCODE)."
    }

    # 3. Tests.
    Write-Step 'Running unit tests'
    # Use a unique results directory to prevent a stale TRX file from proving success.
    $resultsDir = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('DDMM-tests-' + [Guid]::NewGuid().ToString('N'))
    [void][System.IO.Directory]::CreateDirectory($resultsDir)
    $dotnetPath = $dotnet.Source
    & $dotnetPath test $testProject --no-build --configuration $Configuration --nologo --logger 'trx;LogFileName=verification.trx' --results-directory $resultsDir
    $testExit = $LASTEXITCODE
    Write-Host "Test results: $resultsDir"
    if ($testExit -ne 0) { throw "Test command failed (exit code $testExit)." }
    $trxPath = Join-Path -Path $resultsDir -ChildPath 'verification.trx'
    if (-not (Test-Path -LiteralPath $trxPath -PathType Leaf)) { throw 'No TRX test result was produced.' }
    [xml]$trx = Get-Content -LiteralPath $trxPath -Raw
    $counters = $trx.SelectSingleNode("//*[local-name()='ResultSummary']/*[local-name()='Counters']")
    if ($null -eq $counters) { throw 'The TRX file contains no test counters.' }
    $total = [int]$counters.GetAttribute('total')
    $executed = [int]$counters.GetAttribute('executed')
    $passed = [int]$counters.GetAttribute('passed')
    $failed = [int]$counters.GetAttribute('failed') + [int]$counters.GetAttribute('error') + [int]$counters.GetAttribute('timeout') + [int]$counters.GetAttribute('aborted')
    $inconclusive = [int]$counters.GetAttribute('inconclusive')
    $notExecuted = [int]$counters.GetAttribute('notExecuted') + [int]$counters.GetAttribute('notRunnable')
    Write-Host "Tests: total=$total, executed=$executed, passed=$passed, failed=$failed, inconclusive=$inconclusive, not executed=$notExecuted."
    if ($total -le 0 -or $executed -le 0) {
        throw 'No test was executed.'
    }
    if ($failed -gt 0) {
        throw "$failed test(s) failed, errored, timed out or were aborted."
    }
    if (($inconclusive + $notExecuted) -gt 0) {
        throw "$($inconclusive + $notExecuted) test(s) ended inconclusive or were not executed (symbolic-link tests need Developer Mode or elevation). Verification is incomplete."
    }
    if ($passed -ne $total) {
        throw "Only $passed of $total discovered tests passed."
    }
    Write-Host ''
    Write-Host 'OK: build and all reported tests succeeded.' -ForegroundColor Green
    Complete-Script 0
}
catch {
    Write-Host ''
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Complete-Script 1
}
