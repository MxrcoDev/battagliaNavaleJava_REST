
$baseUrl = "http://localhost:8080/Battleship/api"

$passed = 0
$failed = 0

function Pass($message) {
    Write-Host "PASS - $message" -ForegroundColor Green
    $script:passed++
}

function Fail($message) {
    Write-Host "FAIL - $message" -ForegroundColor Red
    $script:failed++
}

function Get-StatusCode($errorRecord) {
    try {
        return [int]$errorRecord.Exception.Response.StatusCode
    }
    catch {
        return 0
    }
}

function Test-HttpError($uri, $method, $headers, $expectedStatus, $description) {
    try {
        Invoke-RestMethod -Uri $uri -Method $method -Headers $headers | Out-Null
        Fail "$description - Richiesta accettata"
    }
    catch {
        $status = Get-StatusCode $_

        if ($status -eq $expectedStatus) {
            Pass "$description - HTTP $status"
        }
        else {
            Fail "$description - HTTP $status (atteso $expectedStatus)"
        }
    }
}

Write-Host "`n========== BATTLESHIP REST TEST ==========" -ForegroundColor Cyan

$gameId = $null
$secondGameId = $null

# ==========================================
# 1. REGISTRAZIONE PLAYER 1
# ==========================================

Write-Host "`n[1] POST /players - Registrazione Player 1" -ForegroundColor Yellow

try {
    $player1 = Invoke-RestMethod `
        -Uri "$baseUrl/players" `
        -Method POST `
        -ContentType "application/json" `
        -Body '{"username":"GameTester1"}'

    $token1 = $player1.uuid
    $headers1 = @{ Authorization = "Bearer $token1" }

    if ($token1) {
        Pass "Player 1 creato"
    }
    else {
        Fail "UUID non restituito"
        exit
    }
}
catch {
    Fail "Registrazione Player 1 - $_"
    exit
}

# ==========================================
# 2. GET ME
# ==========================================

Write-Host "`n[2] GET /players/me" -ForegroundColor Yellow

try {
    $me = Invoke-RestMethod `
        -Uri "$baseUrl/players/me" `
        -Method GET `
        -Headers $headers1

    if ($me.username -eq "GameTester1") {
        Pass "Identità Player 1 verificata"
    }
    else {
        Fail "Player restituito non corretto"
    }
}
catch {
    Fail "GET /players/me - $_"
}

# ==========================================
# 3. CREAZIONE PARTITA
# ==========================================

Write-Host "`n[3] POST /games - Creazione partita" -ForegroundColor Yellow

try {
    $game = Invoke-RestMethod `
        -Uri "$baseUrl/games" `
        -Method POST `
        -Headers $headers1

    $gameId = $game.id

    if ($gameId -gt 0) {
        Pass "Partita creata - ID: $gameId"
        $game | Format-List
    }
    else {
        Fail "ID partita non valido"
    }

    if ($game.players[0] -eq "GameTester1" -and $null -eq $game.players[1]) {
        Pass "DTO iniziale corretto"
    }
    else {
        Fail "DTO iniziale non corretto"
    }

    if ($game.PSObject.Properties.Name -contains "uuid") {
        Fail "Il DTO espone un UUID"
    }
    else {
        Pass "UUID non esposto"
    }
}
catch {
    Fail "Creazione partita - $_"
    exit
}

# ==========================================
# 4. GET GAMES
# ==========================================

Write-Host "`n[4] GET /games - Recupero partite" -ForegroundColor Yellow

try {
    $games = @(Invoke-RestMethod `
        -Uri "$baseUrl/games" `
        -Method GET `
        -Headers $headers1)

    $found = $games | Where-Object { $_.id -eq $gameId }

    if ($found) {
        Pass "Partita presente nella lista"
    }
    else {
        Fail "Partita non trovata nella lista"
    }

    if ($games.Count -gt 0) {
        Pass "DTO restituiti correttamente"
    }
    else {
        Fail "Lista partite vuota"
    }
}
catch {
    Fail "GET /games - $_"
}

# ==========================================
# 5. REGISTRAZIONE PLAYER 2
# ==========================================

Write-Host "`n[5] POST /players - Registrazione Player 2" -ForegroundColor Yellow

try {
    $player2 = Invoke-RestMethod `
        -Uri "$baseUrl/players" `
        -Method POST `
        -ContentType "application/json" `
        -Body '{"username":"GameTester2"}'

    $token2 = $player2.uuid
    $headers2 = @{ Authorization = "Bearer $token2" }

    if ($token2 -and $token2 -ne $token1) {
        Pass "Player 2 creato"
    }
    else {
        Fail "Player 2 non valido"
        exit
    }
}
catch {
    Fail "Registrazione Player 2 - $_"
    exit
}

# ==========================================
# 6. JOIN GAME
# ==========================================

Write-Host "`n[6] POST /games/$gameId/join - Join Player 2" -ForegroundColor Yellow

try {
    $response = Invoke-WebRequest `
        -Uri "$baseUrl/games/$gameId/join" `
        -Method POST `
        -Headers $headers2

    if ([int]$response.StatusCode -eq 200) {
        Pass "Player 2 entrato nella partita"
    }
    else {
        Fail "Join - HTTP $($response.StatusCode)"
    }
}
catch {
    Fail "Join partita - $_"
}

# ==========================================
# 7. VERIFICA DTO AGGIORNATO
# ==========================================

Write-Host "`n[7] GET /games - Verifica secondo giocatore" -ForegroundColor Yellow

try {
    $games = @(Invoke-RestMethod `
        -Uri "$baseUrl/games" `
        -Method GET `
        -Headers $headers1)

    $joinedGame = $games | Where-Object { $_.id -eq $gameId }

    if ($joinedGame.players[0] -eq "GameTester1" -and
            $joinedGame.players[1] -eq "GameTester2") {
        Pass "Entrambi i giocatori presenti nel DTO"
    }
    else {
        Fail "Giocatori non correttamente assegnati"
    }

    if ($joinedGame.status -eq "READY") {
        Pass "Stato partita READY"
    }
    else {
        Fail "Stato partita: $($joinedGame.status)"
    }
}
catch {
    Fail "Verifica DTO - $_"
}

# ==========================================
# 8. PLAYER GIA' IN PARTITA
# ==========================================

Write-Host "`n[8] POST /games - Player 1 già impegnato" -ForegroundColor Yellow

Test-HttpError `
    "$baseUrl/games" `
    "POST" `
    $headers1 `
    409 `
    "Creazione seconda partita"

# ==========================================
# 9. JOIN GIA' EFFETTUATO
# ==========================================

Write-Host "`n[9] POST /games/$gameId/join - Player 2 già in partita" -ForegroundColor Yellow

Test-HttpError `
    "$baseUrl/games/$gameId/join" `
    "POST" `
    $headers2 `
    409 `
    "Secondo join"

# ==========================================
# 10. PARTITA INESISTENTE
# ==========================================

Write-Host "`n[10] POST /games/2147483647/join" -ForegroundColor Yellow

Test-HttpError `
    "$baseUrl/games/2147483647/join" `
    "POST" `
    $headers2 `
    404 `
    "Join partita inesistente"

# ==========================================
# 11. RICHIESTE SENZA AUTENTICAZIONE
# ==========================================

Write-Host "`n[11] Autenticazione - Token assente" -ForegroundColor Yellow

Test-HttpError "$baseUrl/games" "GET" @{} 401 "GET senza token"
Test-HttpError "$baseUrl/games" "POST" @{} 401 "POST senza token"

# ==========================================
# 12. TOKEN ERRATO
# ==========================================

Write-Host "`n[12] Autenticazione - Token errato" -ForegroundColor Yellow

$wrongHeaders = @{ Authorization = "Bearer token-sbagliato" }

Test-HttpError "$baseUrl/games" "GET" $wrongHeaders 401 "GET token errato"
Test-HttpError "$baseUrl/games" "POST" $wrongHeaders 401 "POST token errato"

# ==========================================
# 13. DELETE GAME
# ==========================================

Write-Host "`n[13] DELETE /games/$gameId" -ForegroundColor Yellow

try {
    $response = Invoke-WebRequest `
        -Uri "$baseUrl/games/$gameId" `
        -Method DELETE `
        -Headers $headers1

    if ([int]$response.StatusCode -eq 204) {
        Pass "Partita eliminata"
    }
    else {
        Fail "DELETE - HTTP $($response.StatusCode)"
    }
}
catch {
    Fail "Eliminazione partita - $_"
}

# ==========================================
# 14. VERIFICA ELIMINAZIONE
# ==========================================

Write-Host "`n[14] GET /games - Verifica eliminazione" -ForegroundColor Yellow

try {
    $games = @(Invoke-RestMethod `
        -Uri "$baseUrl/games" `
        -Method GET `
        -Headers $headers1)

    $found = $games | Where-Object { $_.id -eq $gameId }

    if ($null -eq $found) {
        Pass "Partita non più presente"
    }
    else {
        Fail "Partita ancora presente"
    }
}
catch {
    Fail "Verifica eliminazione - $_"
}

# ==========================================
# 15. VERIFICA LIBERAZIONE PLAYER
# ==========================================

Write-Host "`n[15] POST /games - Verifica liberazione Player 1" -ForegroundColor Yellow

try {
    $secondGame = Invoke-RestMethod `
        -Uri "$baseUrl/games" `
        -Method POST `
        -Headers $headers1

    $secondGameId = $secondGame.id

    if ($secondGameId -gt 0) {
        Pass "Player 1 nuovamente disponibile"
    }
    else {
        Fail "Impossibile creare una nuova partita"
    }
}
catch {
    Fail "Player 1 non liberato - $_"
}

# ==========================================
# 16. CLEANUP
# ==========================================

Write-Host "`n[16] CLEANUP - Eliminazione partita di test" -ForegroundColor Yellow

if ($secondGameId) {
    try {
        Invoke-WebRequest `
            -Uri "$baseUrl/games/$secondGameId" `
            -Method DELETE `
            -Headers $headers1 | Out-Null

        Pass "Partita temporanea eliminata"
    }
    catch {
        Fail "Cleanup - $_"
    }
}

# ==========================================
# RISULTATI
# ==========================================

Write-Host "`n========== RISULTATI TEST ==========" -ForegroundColor Cyan

Write-Host "PASS: $passed" -ForegroundColor Green
Write-Host "FAIL: $failed" -ForegroundColor Red

if ($failed -eq 0) {
    Write-Host "`nTUTTI I TEST SUPERATI!" -ForegroundColor Green
}
else {
    Write-Host "`nALCUNI TEST NON SUPERATI." -ForegroundColor Red
}
