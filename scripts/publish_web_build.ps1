$ErrorActionPreference = 'Stop'

$repositoryRoot = Split-Path -Parent $PSScriptRoot
$buildDirectory = Join-Path $repositoryRoot 'build\web'
if (-not (Test-Path -LiteralPath $buildDirectory -PathType Container)) {
  throw "Flutter web build directory not found: $buildDirectory"
}

Get-ChildItem -LiteralPath $buildDirectory -Force | ForEach-Object {
  Copy-Item -LiteralPath $_.FullName -Destination $repositoryRoot -Recurse -Force
}
