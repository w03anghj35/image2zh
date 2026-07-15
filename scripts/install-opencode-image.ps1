$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $PSCommandPath
$sourcePs1 = Join-Path $scriptDir "opencode-image.ps1"
$sourceCmd = Join-Path $scriptDir "opencode-image.cmd"

$bin = Join-Path $env:USERPROFILE "bin"
New-Item -ItemType Directory -Force -Path $bin | Out-Null

$targetPs1 = Join-Path $bin "opencode-image.ps1"
$targetCmd = Join-Path $bin "opencode-image.cmd"

Copy-Item -LiteralPath $sourcePs1 -Destination $targetPs1 -Force
Copy-Item -LiteralPath $sourceCmd -Destination $targetCmd -Force

$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (-not $userPath) { $userPath = "" }
$parts = @($userPath -split ";" | Where-Object { $_ })
$normalized = $parts | ForEach-Object { $_.TrimEnd("\").ToLowerInvariant() }
if ($normalized -notcontains $bin.TrimEnd("\").ToLowerInvariant()) {
  $parts += $bin
  [Environment]::SetEnvironmentVariable("Path", ($parts -join ";"), "User")
}

Write-Output "Installed opencode-image to $targetCmd"
Write-Output "Set OPENCODE_IMAGE_BASE_URL and OPENCODE_IMAGE_API_KEY if needed, then restart opencode desktop."
