[CmdletBinding()]
param(
    [string]$SourcePath = ".env",
    [string]$DestinationPath = ".env.production",
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$repositoryRoot = Split-Path -Parent $PSScriptRoot

function Resolve-RepositoryPath([string]$Path) {
    if ([System.IO.Path]::IsPathRooted($Path)) {
        return $Path
    }

    return Join-Path $repositoryRoot $Path
}

$sourceFile = Resolve-RepositoryPath $SourcePath
$destinationFile = Resolve-RepositoryPath $DestinationPath
$exampleFile = Join-Path $repositoryRoot ".env.example"

if ((Test-Path -LiteralPath $destinationFile) -and -not $Force) {
    throw "Destination already exists. Review it first, or rerun with -Force to replace it."
}

$values = [ordered]@{}
$assignmentPattern = '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$'

foreach ($line in Get-Content -LiteralPath $exampleFile) {
    if ($line -match $assignmentPattern) {
        $values[$Matches[1]] = $Matches[2].Trim()
    }
}

$values["OCR_DOCKER_NETWORK"] = "postgres_archon-network"
$values["OCR_BIND_ADDRESS"] = "127.0.0.1"
$values["OCR_HOST_PORT"] = "8001"

$importedFromSource = Test-Path -LiteralPath $sourceFile
if ($importedFromSource) {
    foreach ($line in Get-Content -LiteralPath $sourceFile) {
        if ($line -match $assignmentPattern -and $values.Contains($Matches[1])) {
            $sourceValue = $Matches[2].Trim()
            if ($sourceValue.Length -gt 0) {
                $values[$Matches[1]] = $sourceValue
            }
        }
    }
}

$output = foreach ($key in $values.Keys) {
    "{0}={1}" -f $key, $values[$key]
}

$encoding = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllLines($destinationFile, [string[]]$output, $encoding)

if ($importedFromSource) {
    Write-Output "Created .env.production with supported OCR settings imported from .env. Other keys were skipped."
} else {
    Write-Output "Created .env.production from .env.example defaults; no .env source file was present."
}
