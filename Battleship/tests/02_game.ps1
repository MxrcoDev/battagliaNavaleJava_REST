
$baseUrl = "http://localhost:8080/Battleship/api"

Write-Host "`n========== GAME TEST ==========" -ForegroundColor Cyan

# 1. Registrazione giocatore
Write-Host "`n[1] Registrazione giocatore" -ForegroundColor Yellow

$body = '{"username":"GameTester"}'

try {
    $player = Invoke-RestMethod -Uri "$baseUrl/players" -Method POST -ContentType "application/json" -Body $body
    $token = $player.uuid
    $headers = @{ Authorization = "Bearer $token" }
    Write-Host "PASS - Player creato: $token" -ForegroundColor Green
}
catch {
    Write-Host "FAIL - $_" -ForegroundColor Red
    exit
}

# 2. Creazione partita
Write-Host "`n[2] POST /games - Token valido" -ForegroundColor Yellow

try {
    $game = Invoke-RestMethod -Uri "$baseUrl/games" -Method POST -Headers $headers
    $gameId = $game.id
    Write-Host "PASS - Partita creata. ID: $gameId" -ForegroundColor Green
    $game | Format-List
}
catch {
    Write-Host "FAIL - $_" -ForegroundColor Red
}

# 3. Recupero partite
Write-Host "`n[3] GET /games - Token valido" -ForegroundColor Yellow

try {
    $games = Invoke-RestMethod -Uri "$baseUrl/games" -Method GET -Headers $headers
    Write-Host "PASS - Partite recuperate" -ForegroundColor Green
    $games | Format-List
}
catch {
    Write-Host "FAIL - $_" -ForegroundColor Red
}

# 4. Creazione senza token
Write-Host "`n[4] POST /games - Senza token" -ForegroundColor Yellow

try {
    Invoke-RestMethod -Uri "$baseUrl/games" -Method POST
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

# 5. Recupero senza token
Write-Host "`n[5] GET /games - Senza token" -ForegroundColor Yellow

try {
    Invoke-RestMethod -Uri "$baseUrl/games" -Method GET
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

# 6. Creazione con token errato
Write-Host "`n[6] POST /games - Token errato" -ForegroundColor Yellow

$wrongHeaders = @{ Authorization = "Bearer token-sbagliato" }

try {
    Invoke-RestMethod -Uri "$baseUrl/games" -Method POST -Headers $wrongHeaders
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

# 7. Recupero con token errato
Write-Host "`n[7] GET /games - Token errato" -ForegroundColor Yellow

try {
    Invoke-RestMethod -Uri "$baseUrl/games" -Method GET -Headers $wrongHeaders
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

Write-Host "`n========== GAME TEST COMPLETATI ==========" -ForegroundColor Cyan
