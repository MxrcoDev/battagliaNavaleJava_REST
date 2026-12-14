$baseUrl = "http://localhost:8080/Battleship/api"

$passed = 0
$failed = 0

function Format-ApiBody($content, [switch]$Full) {
    if ($null -eq $content -or $content -eq "") {
        return "<vuoto>"
    }

    $obj = $null
    $rawText = $null

    if ($content -is [string]) {
        $rawText = $content.Trim()
        if ($rawText -eq "") { return "<vuoto>" }
        try {
            $obj = $rawText | ConvertFrom-Json
        }
        catch {
            return $rawText
        }
    }
    else {
        $obj = $content
        $rawText = ($content | ConvertTo-Json -Depth 10 -Compress)
    }

    if ($null -eq $obj -or $obj -is [string] -or $obj -is [ValueType]) {
        return "$obj"
    }

    $hasBoardFields = ($obj.PSObject.Properties.Name -contains "myBoard") -or
                      ($obj.PSObject.Properties.Name -contains "myShots") -or
                      ($obj.PSObject.Properties.Name -contains "opponentShots")

    if ($hasBoardFields -and -not $Full) {
        $lastHit = if ($obj.lastAction -and $obj.lastAction.lastHit) {
            "($($obj.lastAction.lastHit.x),$($obj.lastAction.lastHit.y)) -> $($obj.lastAction.lastHit.status)"
        }
        else {
            "nessuno"
        }

        return "gameId=$($obj.gameId) | status=$($obj.gameStatus) | winner=$($obj.winner) | nemiche=$($obj.enemyShipsRemained) | tue=$($obj.friendlyShipRemained) | lastHit=$lastHit"
    }

    $pretty = $obj | ConvertTo-Json -Depth 10
    return ($pretty -split "`r?`n" | ForEach-Object { "    $_" }) -join "`n"
}

function Show-Response($label, $statusCode, $content, [switch]$Full) {
    $formatted = Format-ApiBody $content -Full:$Full
    if ($formatted -match "`n") {
        Write-Host "  -> [$label] HTTP $statusCode" -ForegroundColor Gray
        Write-Host $formatted -ForegroundColor DarkGray
    }
    else {
        Write-Host "  -> [$label] HTTP $statusCode | $formatted" -ForegroundColor Gray
    }
}

function Pass($message) {
    Write-Host "PASS - $message" -ForegroundColor Green
    $script:passed++
}

function Fail($message, $data = $null) {
    Write-Host "FAIL - $message" -ForegroundColor Red
    if ($null -ne $data) {
        $formatted = Format-ApiBody $data -Full
        Write-Host "  [DEBUG JSON]" -ForegroundColor DarkYellow
        Write-Host $formatted -ForegroundColor DarkYellow
    }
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
        $resp = Invoke-RestMethod -Uri $uri -Method $method -Headers $headers
        Fail "$description - Richiesta accettata" $resp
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
        Show-Response "POST /players (P1)" 201 $player1
    }
    else {
        Fail "UUID non restituito" $player1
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
        Pass "Identita' Player 1 verificata"
        Show-Response "GET /players/me" 200 $me
    }
    else {
        Fail "Player restituito non corretto" $me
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
        Show-Response "POST /games" 201 $game
    }
    else {
        Fail "ID partita non valido" $game
    }

    if ($game.players -contains "GameTester1" -and $null -eq $game.players[1]) {
        Pass "DTO iniziale corretto"
    }
    else {
        Fail "DTO iniziale non corretto" $game
    }

    if ($game.PSObject.Properties.Name -contains "uuid") {
        Fail "Il DTO espone un UUID" $game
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
        Fail "Partita non trovata nella lista" $games
    }

    if ($games.Count -gt 0) {
        Pass "DTO restituiti correttamente"
        Show-Response "GET /games" 200 $games
    }
    else {
        Fail "Lista partite vuota" $games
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
        Show-Response "POST /players (P2)" 201 $player2
    }
    else {
        Fail "Player 2 non valido" $player2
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
        -Headers $headers2 `
        -UseBasicParsing

    if ([int]$response.StatusCode -eq 200) {
        Pass "Player 2 entrato nella partita"
        Show-Response "POST /games/$gameId/join" 200 $response.Content
    }
    else {
        Fail "Join - HTTP $($response.StatusCode)" $response.Content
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

    if ($joinedGame.players -contains "GameTester1" -and
            $joinedGame.players -contains "GameTester2") {
        Pass "Entrambi i giocatori presenti nel DTO"
        Show-Response "GET /games (dopo join)" 200 $joinedGame
    }
    else {
        Fail "Giocatori non correttamente assegnati" $joinedGame
    }

    if ($joinedGame.status -eq "READY") {
        Pass "Stato partita READY"
    }
    else {
        Fail "Stato partita: $($joinedGame.status)" $joinedGame
    }
}
catch {
    Fail "Verifica DTO - $_"
}

# ==========================================
# 8. PLAYER GIA' IN PARTITA
# ==========================================

Write-Host "`n[8] POST /games - Player 1 gia' impegnato" -ForegroundColor Yellow

Test-HttpError `
    "$baseUrl/games" `
    "POST" `
    $headers1 `
    409 `
    "Creazione seconda partita"

# ==========================================
# 9. JOIN GIA' EFFETTUATO
# ==========================================

Write-Host "`n[9] POST /games/$gameId/join - Player 2 gia' in partita" -ForegroundColor Yellow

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
        -Headers $headers1 `
        -UseBasicParsing

    if ([int]$response.StatusCode -eq 204) {
        Pass "Partita eliminata"
    }
    else {
        Fail "DELETE - HTTP $($response.StatusCode)" $response.Content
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
        Pass "Partita non piu' presente"
    }
    else {
        Fail "Partita ancora presente" $found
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
        Show-Response "POST /games (nuova partita)" 201 $secondGame
    }
    else {
        Fail "Impossibile creare una nuova partita" $secondGame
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
            -Headers $headers1 `
            -UseBasicParsing | Out-Null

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
