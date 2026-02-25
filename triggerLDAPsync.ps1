 # --- Configuration ---
$fqdn = "mgr1.example.com"
$clientId = "f2344Gdj67789jmoAM5gOUKtNcOFgOIxp"
$privateKeyPath = "C:\<your-path>\my-oauth.pem" # Pexip uses the secret here
$templateId = "5"

# Logging Config
$logPath = "C:\<your-path>\pexip_sync.log"
$maxLogSizeMB = 1 # Rotate at 1MB

# Endpoints
$tokenUrl  = "https://$fqdn/oauth/token/"
$syncUrl   = "https://$fqdn/api/admin/command/v1/conference/sync/"
$statusUrl = "https://$fqdn/api/admin/status/v1/conference_sync/"
# --- Helper: Base64Url Encoding ---
function Set-Base64UrlEncode {
    param([byte[]]$bytes)
    return [Convert]::ToBase64String($bytes).Split('=')[0].Replace('+', '-').Replace('/', '_')
}

# --- Helper: Rotating Logger ---
function Write-RotatingLog {
    param([string]$Message)
    $logFile = Get-Item $logPath -ErrorAction SilentlyContinue
    if ($logFile -and ($logFile.Length / 1MB) -gt $maxLogSizeMB) {
        $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
        Move-Item $logPath "$logPath.$timestamp.bak"
    }
    $logEntry = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') | $Message"
    $logEntry | Out-File -FilePath $logPath -Append -Encoding utf8
}

Write-Host "--- Starting Pexip LDAP Sync Workflow ---" -ForegroundColor Yellow

# --- 1. Construct JWT Assertion ---
$headerJson  = @{ alg = "ES256"; typ = "JWT" } | ConvertTo-Json -Compress
$now = [Math]::Floor([decimal](Get-Date -UFormat %s))
$payloadJson = @{
    iss = $clientId; sub = $clientId; aud = $tokenUrl; exp = $now + 300; iat = $now; jti = [Guid]::NewGuid().ToString()
} | ConvertTo-Json -Compress

$base64Header  = Set-Base64UrlEncode ([System.Text.Encoding]::UTF8.GetBytes($headerJson))
$base64Payload = Set-Base64UrlEncode ([System.Text.Encoding]::UTF8.GetBytes($payloadJson))
$dataToSign    = "$base64Header.$base64Payload"

# --- 2. Sign with ECDsa ---
try {
    $ecdsa = [System.Security.Cryptography.ECDsa]::Create()
    $keyContent = (Get-Content $privateKeyPath -Raw).Trim()
    $ecdsa.ImportFromPem($keyContent)
    $sig = $ecdsa.SignData([System.Text.Encoding]::UTF8.GetBytes($dataToSign), [System.Security.Cryptography.HashAlgorithmName]::SHA256)
    $jwtAssertion = "$dataToSign.$(Set-Base64UrlEncode $sig)"
} catch { 
    Write-RotatingLog "ERROR: Signing failed: $_"
    return 
}

# --- 3. Authenticate and Trigger ---
try {
    Write-Host "Authenticating..." -ForegroundColor Cyan
    $tokenBody = @{ grant_type = "client_credentials"; client_assertion_type = "urn:ietf:params:oauth:client-assertion-type:jwt-bearer"; client_assertion = $jwtAssertion }
    $tokenRes = Invoke-RestMethod -Method Post -Uri $tokenUrl -Body $tokenBody
    $headers = @{ "Authorization" = "Bearer $($tokenRes.access_token)"; "Content-Type" = "application/json" }

    Write-Host "Triggering LDAP Sync..." -ForegroundColor Cyan
    $null = Invoke-RestMethod -Method Post -Uri $syncUrl -Headers $headers -Body (@{ conference_sync_template_id = $templateId } | ConvertTo-Json)
} catch { 
    Write-RotatingLog "ERROR: Trigger failed: $_"
    return 
}

# --- 4. Verify and Log Results ---
Write-Host "Monitoring Pexip for completion..." -ForegroundColor Gray
Start-Sleep -Seconds 3

$finished = $false
for ($i = 1; $i -le 10; $i++) {
    try {
        $response = Invoke-RestMethod -Method Get -Uri $statusUrl -Headers $headers
        $sync = $response.objects | Where-Object { $_.configuration_id -eq $templateId } | Select-Object -First 1

        if ($null -ne $sync -and $sync.sync_status -eq "sync_succeeded") {
            # Prepare the log and screen summary
            $userStats = "Users (C:$($sync.end_users_created) U:$($sync.end_users_updated) D:$($sync.end_users_deleted))"
            $vmrStats  = "VMRs (C:$($sync.vmrs_created) U:$($sync.vmrs_updated) D:$($sync.vmrs_deleted))"
            $errorInfo = "Errors: $($sync.sync_errors)"

            $summary = "SUCCESS | Template $templateId | $userStats | $vmrStats | $errorInfo"
            
            # Print to screen
            Write-Host "`n$summary" -ForegroundColor Green
            # Write to rotating log
            Write-RotatingLog $summary
            
            $finished = $true; break
        }
    } catch {
        Write-Host "Polling..." -ForegroundColor DarkGray
    }
    Start-Sleep -Seconds 5
}

if (-not $finished) { Write-RotatingLog "WARNING: Sync trigger sent but status monitor timed out." }

Write-Host "`nWorkflow Finished." -ForegroundColor Yellow 
