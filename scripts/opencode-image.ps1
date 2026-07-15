param(
  [Parameter(Mandatory = $true, Position = 0)]
  [string]$Prompt,

  [Parameter(Position = 1)]
  [string]$Output = "",

  [string]$Model = "gpt-image-2",
  [string]$Size = "1024x1024",
  [string]$BaseUrl = "",
  [string]$ApiKey = ""
)

$ErrorActionPreference = "Stop"

if (-not $BaseUrl) { $BaseUrl = $env:OPENCODE_IMAGE_BASE_URL }
if (-not $BaseUrl) { $BaseUrl = $env:CODEX_GPT_IMAGE_BASE_URL }
if (-not $BaseUrl) { $BaseUrl = "http://127.0.0.1:15721/v1" }
$BaseUrl = $BaseUrl.TrimEnd("/")

if (-not $ApiKey) { $ApiKey = $env:OPENCODE_IMAGE_API_KEY }
if (-not $ApiKey) { $ApiKey = $env:CODEX_GPT_IMAGE_API_KEY }
if (-not $ApiKey) { $ApiKey = $env:OPENAI_API_KEY }
if (-not $ApiKey -and $BaseUrl -match '^https?://(127\.0\.0\.1|localhost)(:\d+)?/') {
  $ApiKey = "PROXY_MANAGED"
}

if (-not $ApiKey) {
  Write-Error "Missing API key. Set OPENCODE_IMAGE_API_KEY, CODEX_GPT_IMAGE_API_KEY, or OPENAI_API_KEY first."
}

if (-not $Output) {
  $codexHome = $env:CODEX_HOME
  if (-not $codexHome) { $codexHome = Join-Path $HOME ".codex" }
  $outDir = Join-Path $codexHome "generated_images"
  New-Item -ItemType Directory -Force -Path $outDir | Out-Null
  $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
  $safeName = ($Prompt -replace '[\\/:*?""<>|]', '' -replace '\s+', '-').Trim('-')
  if ($safeName.Length -gt 40) { $safeName = $safeName.Substring(0, 40) }
  if (-not $safeName) { $safeName = "image" }
  $Output = Join-Path $outDir "$safeName-$stamp.png"
}

$outputPath = [System.IO.Path]::GetFullPath($Output)
$outputDir = Split-Path -Parent $outputPath
if ($outputDir -and -not (Test-Path -LiteralPath $outputDir)) {
  New-Item -ItemType Directory -Force -Path $outputDir | Out-Null
}

$body = @{
  model = $Model
  prompt = $Prompt
  size = $Size
  n = 1
} | ConvertTo-Json -Depth 5

$headers = @{}
if ($ApiKey) { $headers.Authorization = "Bearer $ApiKey" }

$response = Invoke-RestMethod `
  -Method Post `
  -Uri "$BaseUrl/images/generations" `
  -Headers $headers `
  -ContentType "application/json; charset=utf-8" `
  -Body $body

$rawPath = [System.IO.Path]::ChangeExtension($outputPath, ".response.json")
[System.IO.File]::WriteAllText($rawPath, ($response | ConvertTo-Json -Depth 100), [Text.UTF8Encoding]::new($false))

$item = $response.data[0]
if ($item.b64_json) {
  [System.IO.File]::WriteAllBytes($outputPath, [Convert]::FromBase64String($item.b64_json))
} elseif ($item.url) {
  Invoke-WebRequest -Uri $item.url -OutFile $outputPath
} else {
  Write-Error "Image response did not include b64_json or url. Raw response: $rawPath"
}

Write-Output $outputPath
