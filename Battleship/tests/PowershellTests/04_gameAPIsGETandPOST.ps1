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

function Show-Body($label, $content, [switch]$Full) {
    $formatted = Format-ApiBody $content -Full:$Full
    if ($formatted -match "`n") {
        Write-Host "  -> [$label]" -ForegroundColor Gray
        Write-Host $formatted -ForegroundColor DarkGray
    }
    else {
        Write-Host "  -> [$label] $formatted" -ForegroundColor Gray
    }
}

function Get-StatusCode($errorRecord) {
    try {
        return [int]$errorRecord.Exception.Response.StatusCode
    }
    catch {
        return 0
    }
}

function Get-ErrorBody($errorRecord) {
    try {
        $stream = $errorRecord.Exception.Response.GetResponseStream()
        if ($null -ne $stream) {
            $reader = New-Object System.IO.StreamReader($stream)
            $text = $reader.ReadToEnd()
            $reader.Close()
            return $text
        }
    }
    catch { }

    if ($errorRecord.ErrorDetails -and $errorRecord.ErrorDetails.Message) {
        return $errorRecord.ErrorDetails.Message
    }

    return ""
}

function Invoke-Api($uri, $method, $headers, $body = $null, [switch]$Full) {
    $params = @{
        Uri     = $uri
        Method  = $method
        Headers = $headers
    }

    if ($null -ne $body) {
        $params.ContentType = "application/json"
        $params.Body = $body
    }

    $resp = Invoke-WebRequest @params -UseBasicParsing
    Show-Body "$method $uri (HTTP $([int]$resp.StatusCode))" $resp.Content -Full:$Full
    return $resp
}

function Test-HttpError($uri, $method, $headers, $body, $expectedStatus, $description) {
    try {
        $params = @{
            Uri     = $uri
            Method  = $method
            Headers = $headers
        }
        if ($null -ne $body) {
            $params.ContentType = "application/json"
            $params.Body = $body
        }

        $resp = Invoke-WebRequest @params -UseBasicParsing
        Show-Body "$description (HTTP $([int]$resp.StatusCode))" $resp.Content -Full
        Fail "$description - Richiesta accettata (atteso HTTP $expectedStatus)"
    }
    catch {
        $status = Get-StatusCode $_
        $errBody = Get-ErrorBody $_
        Show-Body "$description (HTTP $status)" $errBody -Full

        if ($status -eq $expectedStatus) {
            Pass "$description - HTTP $status"
        }
        else {
            Fail "$description - HTTP $status (atteso $expectedStatus)"
        }
    }
}

$validFleetP1 = @{
    ships = @(
        @{ type = "CARRIER";    orientation = "HORIZONTAL"; x = 0; y = 0 },
        @{ type = "BATTLESHIP"; orientation = "HORIZONTAL"; x = 0; y = 2 },
        @{ type = "CRUISER";    orientation = "HORIZONTAL"; x = 0; y = 4 },
        @{ type = "SUBMARINE";  orientation = "HORIZONTAL"; x = 0; y = 6 },
        @{ type = "DESTROYER";  orientation = "HORIZONTAL"; x = 0; y = 8 }
    )
} | ConvertTo-Json -Depth 5

$validFleetP2 = @{
    ships = @(
        @{ type = "CARRIER";    orientation = "VERTICAL"; x = 1; y = 0 },
        @{ type = "BATTLESHIP"; orientation = "VERTICAL"; x = 3; y = 0 },
        @{ type = "CRUISER";    orientation = "VERTICAL"; x = 5; y = 0 },
        @{ type = "SUBMARINE";  orientation = "VERTICAL"; x = 7; y = 0 },
        @{ type = "DESTROYER";  orientation = "VERTICAL"; x = 9; y = 0 }
    )
} | ConvertTo-Json -Depth 5

Write-Host "`n========== TEST COMPLETO GET /{gameId} & POST /{gameId}/ships ==========" -ForegroundColor Cyan

# [1] Setup giocatori e partita
Write-Host "`n[1] Setup Player 1, Player 2, Outsider e Partita" -ForegroundColor Yellow

$p1 = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"ShipsP1"}').Content | ConvertFrom-Json
$h1 = @{ Authorization = "Bearer $($p1.uuid)" }

$p2 = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"ShipsP2"}').Content | ConvertFrom-Json
$h2 = @{ Authorization = "Bearer $($p2.uuid)" }

$out = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"ShipsOutsider"}').Content | ConvertFrom-Json
$hOut = @{ Authorization = "Bearer $($out.uuid)" }

$game = (Invoke-Api "$baseUrl/games" "POST" $h1).Content | ConvertFrom-Json
$gameId = $game.id
if ($gameId -gt 0) { Pass "Partita creata con ID $gameId" } else { Fail "Creazione partita fallita"; exit }

# [2] GET /{gameId} - 404 inesistente e 403 estraneo
Write-Host "`n[2] GET /games/{id} - 404 inesistente e 403 estraneo" -ForegroundColor Yellow

Test-HttpError "$baseUrl/games/2147483647" "GET" $h1 $null 404 "GET partita inesistente"
Test-HttpError "$baseUrl/games/$gameId" "GET" $hOut $null 403 "GET partita da giocatore non in partita"

# [3] GET /{gameId} in WAITING e POST /ships in WAITING (409)
Write-Host "`n[3] Stato WAITING: GET stato e blocco POST /ships" -ForegroundColor Yellow

$rWaiting = Invoke-Api "$baseUrl/games/$gameId" "GET" $h1
if ($rWaiting.Content.Trim('"') -eq "WAITING") { Pass "GET in WAITING -> WAITING" } else { Fail "Atteso WAITING" }

Test-HttpError "$baseUrl/games/$gameId/ships" "POST" $h1 $validFleetP1 409 "POST /ships in stato WAITING"

# [4] Join P2 -> GET /{gameId} in READY
Write-Host "`n[4] Join Player 2 e GET /games/{id} in stato READY" -ForegroundColor Yellow

Invoke-Api "$baseUrl/games/$gameId/join" "POST" $h2 | Out-Null
Test-HttpError "$baseUrl/games/$gameId" "GET" $hOut $null 403 "GET partita in READY da giocatore non in partita"

$rReady = Invoke-Api "$baseUrl/games/$gameId" "GET" $h2
if ($rReady.Content.Trim('"') -eq "READY") { Pass "GET in READY -> READY" } else { Fail "Atteso READY" }

# [5] POST /ships - 404 inesistente e 403 estraneo
Write-Host "`n[5] POST /ships - 404 inesistente e 403 estraneo" -ForegroundColor Yellow

Test-HttpError "$baseUrl/games/2147483647/ships" "POST" $h1 $validFleetP1 404 "POST /ships partita inesistente"
Test-HttpError "$baseUrl/games/$gameId/ships" "POST" $hOut $validFleetP1 403 "POST /ships da giocatore non in partita"

# [6] Piazzamento valido P1 (201) + doppio piazzamento P1 (403 SHIPS_ALREADY_PLACED)
Write-Host "`n[6] Piazzamento valido P1 (201) e doppio piazzamento (403)" -ForegroundColor Yellow

$resP1 = Invoke-Api "$baseUrl/games/$gameId/ships" "POST" $h1 $validFleetP1
if ([int]$resP1.StatusCode -eq 201 -and $resP1.Content.Trim('"') -eq "SHIPS_PLACED") {
    Pass "P1 piazza flotta -> HTTP 201 SHIPS_PLACED"
}
else {
    Fail "Atteso HTTP 201 SHIPS_PLACED per P1"
}

$rStillReady = Invoke-Api "$baseUrl/games/$gameId" "GET" $h1
if ($rStillReady.Content.Trim('"') -eq "READY") { Pass "Partita ancora READY finche' P2 non piazza" } else { Fail "Atteso READY" }

Test-HttpError "$baseUrl/games/$gameId/ships" "POST" $h1 $validFleetP1 403 "Secondo invio flotta da P1 (SHIPS_ALREADY_PLACED)"

# [7] Piazzamento valido P2 (201) -> partita passa a IN_PROGRESS + POST /ships in IN_PROGRESS (409)
Write-Host "`n[7] Piazzamento valido P2 (201 -> IN_PROGRESS) e POST /ships in IN_PROGRESS (409)" -ForegroundColor Yellow

$resP2 = Invoke-Api "$baseUrl/games/$gameId/ships" "POST" $h2 $validFleetP2
if ([int]$resP2.StatusCode -eq 201 -and $resP2.Content.Trim('"') -eq "SHIPS_PLACED") {
    Pass "P2 piazza flotta -> HTTP 201 SHIPS_PLACED"
}
else {
    Fail "Atteso HTTP 201 SHIPS_PLACED per P2"
}

Test-HttpError "$baseUrl/games/$gameId/ships" "POST" $h1 $validFleetP1 409 "POST /ships quando partita e' gia' IN_PROGRESS"

# [8] GET /{gameId} in IN_PROGRESS per P1 e P2 + 403 per estraneo
Write-Host "`n[8] GET /games/{id} in stato IN_PROGRESS" -ForegroundColor Yellow

Test-HttpError "$baseUrl/games/$gameId" "GET" $hOut $null 403 "GET in IN_PROGRESS da giocatore non in partita"

$boardP1 = (Invoke-Api "$baseUrl/games/$gameId" "GET" $h1 -Full).Content | ConvertFrom-Json
$boardP2 = (Invoke-Api "$baseUrl/games/$gameId" "GET" $h2 -Full).Content | ConvertFrom-Json

if ($boardP1.myShips.CARRIER.Count -eq 5 -and $boardP1.myShots.Count -eq 0 -and
    $boardP2.myShips.DESTROYER.Count -eq 2 -and $boardP2.myShots.Count -eq 0) {
    Pass "DTO situazione in IN_PROGRESS valido per P1 e P2"
}
else {
    Fail "DTO situazione in IN_PROGRESS non valido"
}

# [9] Cleanup
Write-Host "`n[9] CLEANUP" -ForegroundColor Yellow
Invoke-Api "$baseUrl/games/$gameId" "DELETE" $h1 | Out-Null
Pass "Partita di test eliminata"

Write-Host "`n========== RISULTATI TEST SHIPS ==========" -ForegroundColor Cyan
Write-Host "PASS: $passed" -ForegroundColor Green
Write-Host "FAIL: $failed" -ForegroundColor Red
