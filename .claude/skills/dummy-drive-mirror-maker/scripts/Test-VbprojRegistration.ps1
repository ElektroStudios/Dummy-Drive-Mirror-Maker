<#
.SYNOPSIS
    Verifies that every .vb file of the main (old-style) project is registered in its .vbproj, and vice versa.

.DESCRIPTION
    The main project 'Dummy Drive Mirror Maker.vbproj' lists its source files explicitly
    (<Compile Include="...">). A new .vb file that is not registered compiles in SDK-style scratch
    builds but is silently missing in Visual Studio / MSBuild, so this check is mandatory after
    adding, renaming or deleting source files.

    Static check of literal Compile Include entries, not MSBuild evaluation.
    Exit code 0: all literal registrations match. Exit code 1: differences (listed).
    Exit code 2: check could not be completed (e.g. unsupported dynamic entries).

.PARAMETER RepositoryRoot
    The root directory of the repository. Defaults to four levels above this script
    (the selected skill directory under .agents/skills or .claude/skills).

.PARAMETER NoPause
    Do not wait for a key at the end (for agents and CI).
#>
[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Join-Path -Path $PSScriptRoot -ChildPath '../../../..'),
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
    $projectDir = Join-Path -Path $root -ChildPath 'Source/Dummy Drive Mirror Maker'
    $projectFile = Join-Path -Path $projectDir -ChildPath 'Dummy Drive Mirror Maker.vbproj'

    if (-not (Test-Path -LiteralPath $projectFile -PathType Leaf)) {
        throw "Project file not found: '$projectFile'."
    }

    # Registered files: normalize slash styles and dot segments. Do not pretend to evaluate
    # MSBuild properties, conditions, wildcards or external source registrations.
    [xml]$project = Get-Content -LiteralPath $projectFile -Raw -Encoding UTF8
    $registered = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $separator = [System.IO.Path]::DirectorySeparatorChar
    $projectDir = [System.IO.Path]::GetFullPath($projectDir)
    $projectPrefix = $projectDir.TrimEnd([char[]]@('/', '\')) + $separator
    $duplicates = New-Object 'System.Collections.Generic.List[string]'
    foreach ($node in $project.SelectNodes("//*[local-name()='Compile']")) {
        if (-not $node.HasAttribute('Include')) { throw 'Unsupported non-Include Compile item; use an evaluated MSBuild check.' }
        $include = $node.GetAttribute('Include')
        if ([string]::IsNullOrWhiteSpace($include) -or $include -match '[*?;$@%]' -or $node.HasAttribute('Condition') -or $node.HasAttribute('Exclude') -or $node.ParentNode.HasAttribute('Condition')) {
            throw "Unsupported dynamic or conditional Compile item: '$include'. Use an evaluated MSBuild check."
        }
        $normalized = $include.Replace('\', [string]$separator).Replace('/', [string]$separator)
        $full = [System.IO.Path]::GetFullPath((Join-Path -Path $projectDir -ChildPath $normalized))
        if (-not $full.StartsWith($projectPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "External Compile item requires manual verification: '$include'."
        }
        $relative = $full.Substring($projectPrefix.Length).Replace('\', '/')
        if (-not $registered.Add($relative)) { $duplicates.Add($relative) }
    }

    # Ignore build output only relative to the project, not the names of ancestor folders.
    $onDisk = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    Get-ChildItem -LiteralPath $projectDir -Filter '*.vb' -File -Recurse -Force |
        ForEach-Object {
            $relative = $_.FullName.Substring($projectPrefix.Length).Replace('\', '/')
            if ($relative -notmatch '(^|/)(bin|obj)(/|$)') {
                [void]$onDisk.Add($relative)
            }
        }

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

    if ($duplicates.Count -gt 0) {
        Write-Host 'Duplicate Compile Include entries:' -ForegroundColor Red
        $duplicates | Sort-Object -Unique | ForEach-Object { Write-Host "  $_" }
    }

    if (($missing.Count -eq 0) -and ($stale.Count -eq 0) -and ($duplicates.Count -eq 0)) {
        Write-Host "OK: the $($onDisk.Count) source files are registered." -ForegroundColor Green
        Complete-Script 0
    }
    Complete-Script 1
}
catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Complete-Script 2
}
