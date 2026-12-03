$baseUrl = "http://localhost:8080/Battleship/api"

Write-Host "`n========== PLAYER TEST ==========" -ForegroundColor Cyan

# 1. Registrazione
Write-Host "`n[1] POST /players - Registrazione" -ForegroundColor Yellow

$body = '{"username":"MarcoTest"}'

try {
    $player = Invoke-RestMethod -Uri "$baseUrl/players" -Method POST -ContentType "application/json" -Body $body
    $token = $player.uuid
    Write-Host "PASS - Player creato: $token" -ForegroundColor Green
}
catch {
    Write-Host "FAIL - $_" -ForegroundColor Red
    exit
}

$headers = @{ Authorization = "Bearer $token" }

# 2. Recupero profilo
Write-Host "`n[2] GET /players/me - Token valido" -ForegroundColor Yellow

try {
    $result = Invoke-RestMethod -Uri "$baseUrl/players/me" -Method GET -Headers $headers
    Write-Host "PASS - Player recuperato" -ForegroundColor Green
    $result | Format-List
}
catch {
    Write-Host "FAIL - $_" -ForegroundColor Red
}

# 3. Senza token
Write-Host "`n[3] GET /players/me - Senza token" -ForegroundColor Yellow

try {
    Invoke-RestMethod -Uri "$baseUrl/players/me" -Method GET
    Write-Host "FAIL - Richiesta non bloccata" -ForegroundColor Red
}
catch {
    $status = [int]$_.Exception.Response.StatusCode
    if ($status -eq 401) {
        Write-Host "PASS - HTTP 401" -ForegroundColor Green
    } else {
        Write-Host "FAIL - HTTP $status" -ForegroundColor Red
    }
}

# 4. Token errato
Write-Host "`n[4] GET /players/me - Token errato" -ForegroundColor Yellow

$wrongHeaders = @{ Authorization = "Bearer token-sbagliato" }

try {
    Invoke-RestMethod -Uri "$baseUrl/players/me" -Method GET -Headers $wrongHeaders
    Write-Host "FAIL - Token accettato" -ForegroundColor Red
}
catch {
    $status = [int]$_.Exception.Response.StatusCode
    if ($status -eq 401) {
        Write-Host "PASS - HTTP 401" -ForegroundColor Green
    } else {
        Write-Host "FAIL - HTTP $status" -ForegroundColor Red
    }
}

# 5. Persistenza CSV
Write-Host "`n[5] Verifica CSV" -ForegroundColor Yellow

$csv = "$env:USERPROFILE\battleship-data\players.csv"

if ((Test-Path $csv) -and (Select-String -Path $csv -SimpleMatch $token -Quiet)) {
    Write-Host "PASS - Player presente nel CSV" -ForegroundColor Green
} else {
    Write-Host "FAIL - Player non trovato nel CSV" -ForegroundColor Red
}

Write-Host "`n========== PLAYER TEST COMPLETATI ==========" -ForegroundColor Cyan
