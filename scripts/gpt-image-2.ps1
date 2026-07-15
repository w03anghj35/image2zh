[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)] [string]$Prompt,
    [ValidateSet('generate','edit')] [string]$Mode = 'generate',
    [string]$Image,
    [string]$Mask,
    [string]$Model = 'gpt-image-2',
    [string]$BaseUrl = $(if ($env:CODEX_GPT_IMAGE_BASE_URL) { $env:CODEX_GPT_IMAGE_BASE_URL } else { $env:OPENCODE_IMAGE_BASE_URL }),
    [string]$ApiKey = $(if ($env:CODEX_GPT_IMAGE_API_KEY) { $env:CODEX_GPT_IMAGE_API_KEY } else { $env:OPENCODE_IMAGE_API_KEY }),
    [string]$Size = '1024x1024',
    [string]$Quality = 'auto',
    [int]$N = 1,
    [ValidateSet('','b64_json','url')] [string]$ResponseFormat = '',
    [string]$OutputDir = ''
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($OutputDir)) {
    $codexHome = $env:CODEX_HOME
    if ([string]::IsNullOrWhiteSpace($codexHome)) {
        $codexHome = Join-Path $HOME '.codex'
    }
    $OutputDir = Join-Path $codexHome 'generated_images'
}

if ([string]::IsNullOrWhiteSpace($BaseUrl)) { $BaseUrl = 'http://127.0.0.1:15721/v1' }
$BaseUrl = $BaseUrl.TrimEnd('/')

if ([string]::IsNullOrWhiteSpace($ApiKey)) {
    if (-not [string]::IsNullOrWhiteSpace($env:OPENAI_API_KEY)) {
        $ApiKey = $env:OPENAI_API_KEY
    } elseif ($BaseUrl -match '^https?://(127\.0\.0\.1|localhost)(:\d+)?/') {
        $ApiKey = 'PROXY_MANAGED'
    }
}

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$outPrefix = Join-Path $OutputDir ("gpt-image-2-$stamp")

function Save-ImageResponse([string]$ResponseText, [string]$Prefix) {
    $rawPath = "$Prefix.response.json"
    [IO.File]::WriteAllText($rawPath, $ResponseText, [Text.UTF8Encoding]::new($false))
    $json = $ResponseText | ConvertFrom-Json
    if (-not $json.data -or $json.data.Count -lt 1) {
        Write-Host "Saved raw response: $rawPath"
        return
    }
    $first = $json.data[0]
    if ($first.b64_json) {
        $imgPath = "$Prefix.png"
        [IO.File]::WriteAllBytes($imgPath, [Convert]::FromBase64String($first.b64_json))
        Write-Host "Image saved: $imgPath"
        Write-Host "Raw response: $rawPath"
        return
    }
    if ($first.url) {
        $urlPath = "$Prefix.url.txt"
        [IO.File]::WriteAllText($urlPath, [string]$first.url, [Text.UTF8Encoding]::new($false))
        Write-Host "Image URL: $($first.url)"
        Write-Host "URL saved: $urlPath"
        try {
            $downloadPath = "$Prefix.png"
            Invoke-WebRequest -Uri $first.url -OutFile $downloadPath
            Write-Host "Image downloaded: $downloadPath"
        } catch {
            Write-Warning "URL download failed, but response was saved: $($_.Exception.Message)"
        }
        Write-Host "Raw response: $rawPath"
        return
    }
    Write-Host "No b64_json or url field found. Raw response saved: $rawPath"
}

function Invoke-Generation {
    $uri = "$BaseUrl/images/generations"
    $body = [ordered]@{ model = $Model; prompt = $Prompt }
    if (-not [string]::IsNullOrWhiteSpace($Size)) { $body.size = $Size }
    if (-not [string]::IsNullOrWhiteSpace($Quality)) { $body.quality = $Quality }
    if ($N -gt 0) { $body.n = $N }
    if (-not [string]::IsNullOrWhiteSpace($ResponseFormat)) { $body.response_format = $ResponseFormat }
    $headers = @{}
    if (-not [string]::IsNullOrWhiteSpace($ApiKey)) { $headers.Authorization = "Bearer $ApiKey" }
    $jsonBody = $body | ConvertTo-Json -Depth 10
    $resp = Invoke-RestMethod -Method Post -Uri $uri -Headers $headers -ContentType 'application/json; charset=utf-8' -Body $jsonBody
    Save-ImageResponse -ResponseText ($resp | ConvertTo-Json -Depth 100) -Prefix $outPrefix
}

function Invoke-Edit {
    if ([string]::IsNullOrWhiteSpace($Image)) { throw 'edit mode requires -Image.' }
    $imagePath = (Resolve-Path -LiteralPath $Image).Path
    $uri = "$BaseUrl/images/edits"
    $curlArgs = @('-sS','-X','POST',$uri)
    if (-not [string]::IsNullOrWhiteSpace($ApiKey)) { $curlArgs += @('-H', "Authorization: Bearer $ApiKey") }
    $curlArgs += @('-F', "model=$Model", '-F', "prompt=$Prompt", '-F', "image=@$imagePath")
    if (-not [string]::IsNullOrWhiteSpace($Mask)) {
        $maskPath = (Resolve-Path -LiteralPath $Mask).Path
        $curlArgs += @('-F', "mask=@$maskPath")
    }
    if (-not [string]::IsNullOrWhiteSpace($Size)) { $curlArgs += @('-F', "size=$Size") }
    if (-not [string]::IsNullOrWhiteSpace($Quality)) { $curlArgs += @('-F', "quality=$Quality") }
    if ($N -gt 0) { $curlArgs += @('-F', "n=$N") }
    if (-not [string]::IsNullOrWhiteSpace($ResponseFormat)) { $curlArgs += @('-F', "response_format=$ResponseFormat") }
    $text = & curl.exe @curlArgs
    if ($LASTEXITCODE -ne 0) { throw "curl call failed with exit code: $LASTEXITCODE" }
    Save-ImageResponse -ResponseText ($text -join "`n") -Prefix $outPrefix
}

$endpoint = if ($Mode -eq 'generate') { 'generations' } else { 'edits' }
Write-Host "Endpoint: $BaseUrl/images/$endpoint"
Write-Host "Model: $Model"
if ($Mode -eq 'generate') { Invoke-Generation } else { Invoke-Edit }
