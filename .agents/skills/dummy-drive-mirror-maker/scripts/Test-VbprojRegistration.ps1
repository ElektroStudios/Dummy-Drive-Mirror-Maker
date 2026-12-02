<#
.SYNOPSIS
    Verifies that every .vb file of the main (old-style) project is registered in its .vbproj, and vice versa.

.DESCRIPTION
    The main project 'Dummy Drive Mirror Maker.vbproj' lists its source files explicitly
    (<Compile Include="...">). A new .vb file that is not registered compiles in SDK-style scratch
    builds but is silently missing in Visual Studio / MSBuild, so this check is mandatory after
    adding, renaming or deleting source files.

    Exit code 0: everything is registered. Exit code 1: there are differences (listed).

.PARAMETER RepositoryRoot
    The root directory of the repository. Defaults to four levels above this script
    (.claude\skills\dummy-drive-mirror-maker\scripts).

.PARAMETER NoPause
    Do not wait for a key at the end (for agents and CI).
#>
[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Join-Path -Path $PSScriptRoot -ChildPath '..\..\..\..'),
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

try {
    $root = (Resolve-Path -LiteralPath $RepositoryRoot).ProviderPath
    $projectDir = Join-Path -Path $root -ChildPath 'Source\Dummy Drive Mirror Maker'
    $projectFile = Join-Path -Path $projectDir -ChildPath 'Dummy Drive Mirror Maker.vbproj'

    if (-not (Test-Path -LiteralPath $projectFile -PathType Leaf)) {
        throw "Project file not found: '$projectFile'."
    }

    # Registered files (relative paths, as written in the project).
    [xml]$project = Get-Content -LiteralPath $projectFile -Raw -Encoding UTF8
    $registered = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($node in $project.SelectNodes("//*[local-name()='Compile']")) {
        [void]$registered.Add($node.GetAttribute('Include'))
    }

    # Files on disk (relative paths), excluding build output.
    $onDisk = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $prefixLength = $projectDir.TrimEnd('\').Length + 1
    Get-ChildItem -LiteralPath $projectDir -Filter '*.vb' -File -Recurse |
        Where-Object { $_.FullName -notmatch '\\(bin|obj)\\' } |
        ForEach-Object { [void]$onDisk.Add($_.FullName.Substring($prefixLength)) }

    $missing = @($onDisk | Where-Object { -not $registered.Contains($_) } | Sort-Object)
    $stale = @($registered | Where-Object { -not $onDisk.Contains($_) } | Sort-Object)

    if ($missing.Count -gt 0) {
        Write-Host 'Files NOT registered in the .vbproj (add a <Compile Include> entry; forms need <SubType>Form</SubType>):' -ForegroundColor Red
        $missing | ForEach-Object { Write-Host "  $_" }
    }
    if ($stale.Count -gt 0) {
        Write-Host 'Entries in the .vbproj whose file does not exist:' -ForegroundColor Red
        $stale | ForEach-Object { Write-Host "  $_" }
    }

    if (($missing.Count -eq 0) -and ($stale.Count -eq 0)) {
        Write-Host "OK: the $($onDisk.Count) source files are registered." -ForegroundColor Green
        Complete-Script 0
    }
    Complete-Script 1
}
catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Complete-Script 2
}
