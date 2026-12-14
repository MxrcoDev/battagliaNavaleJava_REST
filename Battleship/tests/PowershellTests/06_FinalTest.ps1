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

        $msgPart = ""
        foreach ($propName in @("message", "statusMessage", "pollingMessage", "event", "reason")) {
            if ($obj.PSObject.Properties.Name -contains $propName -and $null -ne $obj.$propName -and "$($obj.$propName)" -ne "") {
                $msgPart = " | $propName=$($obj.$propName)"
                break
            }
        }

        return "[POLL] gameId=$($obj.gameId) | status=$($obj.gameStatus) | winner=$($obj.winner)$msgPart | nemiche=$($obj.enemyShipsRemained) | tue=$($obj.friendlyShipRemained) | lastHit=$lastHit"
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

function Invoke-Api($uri, $method, $headers, $body = $null, $label = $null, [switch]$Full) {
    $params = @{
        Uri     = $uri
        Method  = $method
        Headers = $headers
    }

    if ($null -ne $body) {
        $params.ContentType = "application/json"
        $params.Body = $body
    }

    $tag = if ($label) { $label } else { "$method $uri" }
    $resp = Invoke-WebRequest @params -UseBasicParsing
    Show-Response $tag ([int]$resp.StatusCode) $resp.Content -Full:$Full
    return $resp
}

function Test-Status($uri, $method, $headers, $body, $expectedStatuses, $description) {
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
        $actual = [int]$resp.StatusCode
        Show-Response $description $actual $resp.Content -Full

        if ($expectedStatuses -contains $actual) {
            Pass "$description (HTTP $actual)"
        }
        else {
            Fail "$description (ottenuto HTTP $actual, atteso $($expectedStatuses -join '/'))"
        }
    }
    catch {
        $status = Get-StatusCode $_
        $errBody = Get-ErrorBody $_
        Show-Response $description $status $errBody -Full

        if ($expectedStatuses -contains $status) {
            Pass "$description (HTTP $status)"
        }
        else {
            Fail "$description (ottenuto HTTP $status, atteso $($expectedStatuses -join '/'))"
        }
    }
}

function Fire-Shot($gameId, $headers, $x, $y, $label = $null) {
    $body = @{ x = $x; y = $y } | ConvertTo-Json
    $tag = if ($label) { $label } else { "POST /games/$gameId/shots ($x,$y)" }
    $resp = Invoke-Api "$baseUrl/games/$gameId/shots" "POST" $headers $body $tag
    return ($resp.Content | ConvertFrom-Json)
}

function Assert-GameDeleted($gameId, $hPlayer, $context) {
    Test-Status "$baseUrl/games/$gameId" "GET" $hPlayer $null @(404) "$context - GET /games/$gameId (404)"
    Test-Status "$baseUrl/short-polling/games/$gameId/status" "GET" $hPlayer $null @(400, 404) "$context - GET /short-polling/games/$gameId/status (400/404)"
}

$fleetP1 = @{
    ships = @(
        @{ type = "CARRIER";    orientation = "HORIZONTAL"; x = 0; y = 0 },
        @{ type = "BATTLESHIP"; orientation = "HORIZONTAL"; x = 0; y = 2 },
        @{ type = "CRUISER";    orientation = "HORIZONTAL"; x = 0; y = 4 },
        @{ type = "SUBMARINE";  orientation = "HORIZONTAL"; x = 0; y = 6 },
        @{ type = "DESTROYER";  orientation = "HORIZONTAL"; x = 0; y = 8 }
    )
} | ConvertTo-Json -Depth 5

$fleetP2 = @{
    ships = @(
        @{ type = "CARRIER";    orientation = "VERTICAL"; x = 1; y = 0 },
        @{ type = "BATTLESHIP"; orientation = "VERTICAL"; x = 3; y = 0 },
        @{ type = "CRUISER";    orientation = "VERTICAL"; x = 5; y = 0 },
        @{ type = "SUBMARINE";  orientation = "VERTICAL"; x = 7; y = 0 },
        @{ type = "DESTROYER";  orientation = "VERTICAL"; x = 9; y = 0 }
    )
} | ConvertTo-Json -Depth 5

Write-Host "`n================ TEST COMPLETO TUTTE LE RISPOSTE API ================" -ForegroundColor Cyan

# [1] PLAYERS (/players & /players/me)
Write-Host "`n[1] Endpoint /players e /players/me" -ForegroundColor Yellow

$p1Resp = Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"Alpha"}' "POST /players (P1)"
if ([int]$p1Resp.StatusCode -eq 201) { Pass "POST /players -> 201" } else { Fail "Atteso 201 su POST /players" }
$p1 = $p1Resp.Content | ConvertFrom-Json
$h1 = @{ Authorization = "Bearer $($p1.uuid)" }

$p2 = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"Beta"}' "POST /players (P2)").Content | ConvertFrom-Json
$h2 = @{ Authorization = "Bearer $($p2.uuid)" }

$p3 = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"Gamma"}' "POST /players (P3)").Content | ConvertFrom-Json
$h3 = @{ Authorization = "Bearer $($p3.uuid)" }

$spy = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"Spy"}' "POST /players (Spy)").Content | ConvertFrom-Json
$hSpy = @{ Authorization = "Bearer $($spy.uuid)" }

$meResp = Invoke-Api "$baseUrl/players/me" "GET" $h1 $null "GET /players/me"
if ([int]$meResp.StatusCode -eq 200 -and ($meResp.Content | ConvertFrom-Json).uuid -eq $p1.uuid) {
    Pass "GET /players/me -> 200 con profilo corretto"
}
else {
    Fail "GET /players/me non valido"
}

# [2] GAMES: POST /games, GET /games, POST /games/{id}/join, GET /games/{id}, short-polling
Write-Host "`n[2] Creazione, lista, join, situazione e short polling (WAITING / READY)" -ForegroundColor Yellow

$g1Resp = Invoke-Api "$baseUrl/games" "POST" $h1 $null "POST /games (crea partita)"
if ([int]$g1Resp.StatusCode -eq 201) { Pass "POST /games -> 201" } else { Fail "Atteso 201 su POST /games" }
$g1Id = ($g1Resp.Content | ConvertFrom-Json).id

Test-Status "$baseUrl/games" "POST" $h1 $null @(409) "POST /games con giocatore gia' in partita (409)"

$listResp = Invoke-Api "$baseUrl/games" "GET" $h1 $null "GET /games"
if ([int]$listResp.StatusCode -eq 200) { Pass "GET /games -> 200" } else { Fail "Atteso 200 su GET /games" }

# GET /games/{id} in WAITING
$sitWaiting = Invoke-Api "$baseUrl/games/$g1Id" "GET" $h1 $null "GET /games/$g1Id in WAITING"
if ([int]$sitWaiting.StatusCode -eq 200 -and $sitWaiting.Content -match "WAITING") {
    Pass "GET /games/{id} in WAITING -> 200"
}
else {
    Fail "Atteso 200 WAITING su GET /games/{id}"
}

# Short polling in WAITING
$spWaiting = (Invoke-Api "$baseUrl/short-polling/games/$g1Id/status" "GET" $h1 $null "Short polling WAITING" -Full).Content | ConvertFrom-Json
if ($spWaiting.gameStatus -eq "WAITING") { Pass "Short polling -> WAITING" } else { Fail "Atteso WAITING" }

# Errori su GET /games/{id} e short-polling
Test-Status "$baseUrl/games/2147483647" "GET" $h1 $null @(404) "GET /games/inesistente (404)"
Test-Status "$baseUrl/games/$g1Id" "GET" $hSpy $null @(403) "GET /games/{id} da estraneo (403)"
Test-Status "$baseUrl/short-polling/games/2147483647/status" "GET" $h1 $null @(400) "Short polling partita inesistente (400)"
Test-Status "$baseUrl/short-polling/games/$g1Id/status" "GET" $hSpy $null @(403) "Short polling da estraneo (403)"

# Errori su POST /games/{id}/join
Test-Status "$baseUrl/games/2147483647/join" "POST" $h2 $null @(404) "Join partita inesistente (404)"
Test-Status "$baseUrl/games/$g1Id/join" "POST" $h1 $null @(400) "Join propria partita (400 INVALID_PLAYER)"

# Join valido -> READY
$join1 = Invoke-Api "$baseUrl/games/$g1Id/join" "POST" $h2 $null "P2 join partita #$g1Id"
if ([int]$join1.StatusCode -eq 200) { Pass "POST /games/{id}/join -> 200" } else { Fail "Atteso 200 su join" }

Test-Status "$baseUrl/games/$g1Id/join" "POST" $h3 $null @(409) "Join partita piena (409 GAME_FULL)"

$gTemp = (Invoke-Api "$baseUrl/games" "POST" $h3 $null "P3 crea partita temporanea").Content | ConvertFrom-Json
Test-Status "$baseUrl/games/$($gTemp.id)/join" "POST" $h2 $null @(409) "P2 join altra partita mentre gia' in gioco (409)"
Invoke-Api "$baseUrl/games/$($gTemp.id)" "DELETE" $h3 $null "Elimina partita temporanea" | Out-Null

# GET /games/{id} e short-polling in READY
$sitReady = Invoke-Api "$baseUrl/games/$g1Id" "GET" $h1 $null "GET /games/$g1Id in READY"
if ([int]$sitReady.StatusCode -eq 200 -and $sitReady.Content -match "READY") {
    Pass "GET /games/{id} in READY -> 200"
}
else {
    Fail "Atteso 200 READY su GET /games/{id}"
}

$spReady = (Invoke-Api "$baseUrl/short-polling/games/$g1Id/status" "GET" $h1 $null "Short polling READY" -Full).Content | ConvertFrom-Json
if ($spReady.gameStatus -eq "READY") { Pass "Short polling -> READY" } else { Fail "Atteso READY" }

# [3] PIAZZAMENTO NAVI (POST /games/{gameId}/ships)
Write-Host "`n[3] Piazzamento navi e tutte le risposte di /ships" -ForegroundColor Yellow

Test-Status "$baseUrl/games/2147483647/ships" "POST" $h1 $fleetP1 @(404) "Piazzamento navi su partita inesistente (404)"
Test-Status "$baseUrl/games/$g1Id/ships" "POST" $h1 "" @(400) "Piazzamento navi con body vuoto (400)"
Test-Status "$baseUrl/games/$g1Id/ships" "POST" $hSpy $fleetP1 @(403) "Piazzamento navi da estraneo (403)"

$pl1 = Invoke-Api "$baseUrl/games/$g1Id/ships" "POST" $h1 $fleetP1 "P1 piazza flotta"
if ([int]$pl1.StatusCode -eq 201) { Pass "P1 piazza flotta -> 201" } else { Fail "Atteso 201" }

Test-Status "$baseUrl/games/$g1Id/ships" "POST" $h1 $fleetP1 @(403) "P1 ripiazza flotta gia' inviata (403)"

$pl2 = Invoke-Api "$baseUrl/games/$g1Id/ships" "POST" $h2 $fleetP2 "P2 piazza flotta -> IN_PROGRESS"
if ([int]$pl2.StatusCode -eq 201) { Pass "P2 piazza flotta -> 201" } else { Fail "Atteso 201" }

Test-Status "$baseUrl/games/$g1Id/ships" "POST" $h1 $fleetP1 @(409) "Piazzamento navi quando partita gia' IN_PROGRESS (409)"

$spProg = (Invoke-Api "$baseUrl/short-polling/games/$g1Id/status" "GET" $h1 $null "Short polling IN_PROGRESS" -Full).Content | ConvertFrom-Json
if ($spProg.gameStatus -eq "IN_PROGRESS") { Pass "Short polling -> IN_PROGRESS" } else { Fail "Atteso IN_PROGRESS" }

# [4] SCENARIO 1: PARTITA BRUSCAMENTE FINITA (DELETE /games/{id})
Write-Host "`n[4] Scenario 1: Chiusura brusca con DELETE /games/{id} e verifica rimozione" -ForegroundColor Yellow

Fire-Shot $g1Id $h1 0 0 "Scenario 1 - Tiro P1 (0,0) -> MISS" | Out-Null
Fire-Shot $g1Id $h2 0 0 "Scenario 1 - Tiro P2 (0,0) -> HIT" | Out-Null

$del1 = Invoke-Api "$baseUrl/games/$g1Id" "DELETE" $h1 $null "DELETE partita #$g1Id"
if ([int]$del1.StatusCode -eq 204) { Pass "DELETE partita #$g1Id -> 204" } else { Fail "Atteso 204" }

Test-Status "$baseUrl/games/$g1Id" "DELETE" $h1 $null @(404) "DELETE partita gia' cancellata (404)"
Assert-GameDeleted $g1Id $h1 "Scenario 1 P1"
Assert-GameDeleted $g1Id $h2 "Scenario 1 P2"

# [5] COLPI (POST /games/{gameId}/shots): TUTTI GLI ERRORI E GLI ESITI MISS / HIT / SUNK
Write-Host "`n[5] Casi di errore ed esiti MISS / HIT / SUNK su POST /games/{gameId}/shots" -ForegroundColor Yellow

$g2 = (Invoke-Api "$baseUrl/games" "POST" $h1 $null "Crea partita per test colpi e AllSunk").Content | ConvertFrom-Json
$g2Id = $g2.id

Test-Status "$baseUrl/games/$g2Id/shots" "POST" $h1 '{"x":0,"y":0}' @(409) "Sparo in WAITING (409)"
Invoke-Api "$baseUrl/games/$g2Id/join" "POST" $h2 $null "P2 join partita #$g2Id" | Out-Null
Test-Status "$baseUrl/games/$g2Id/shots" "POST" $h1 '{"x":0,"y":0}' @(409) "Sparo in READY (409)"

Invoke-Api "$baseUrl/games/$g2Id/ships" "POST" $h1 $fleetP1 "P1 piazza flotta in #$g2Id" | Out-Null
Invoke-Api "$baseUrl/games/$g2Id/ships" "POST" $h2 $fleetP2 "P2 piazza flotta in #$g2Id" | Out-Null

Test-Status "$baseUrl/games/2147483647/shots" "POST" $h1 '{"x":0,"y":0}' @(404) "Sparo su partita inesistente (404)"
Test-Status "$baseUrl/games/$g2Id/shots" "POST" $h1 "" @(400) "Sparo con body vuoto (400)"
Test-Status "$baseUrl/games/$g2Id/shots" "POST" $hSpy '{"x":0,"y":0}' @(403) "Sparo da estraneo (403)"
Test-Status "$baseUrl/games/$g2Id/shots" "POST" $h2 '{"x":0,"y":0}' @(403) "Sparo fuori turno di P2 (403)"
Test-Status "$baseUrl/games/$g2Id/shots" "POST" $h1 '{"x":10,"y":0}' @(400) "Sparo fuori griglia (400)"

# MISS
$rMiss = Fire-Shot $g2Id $h1 0 0 "P1 spara (0,0) -> MISS"
if ($rMiss.result -eq "MISS") { Pass "Esito MISS verificato" } else { Fail "Atteso MISS" }

# HIT
$rHit = Fire-Shot $g2Id $h2 0 0 "P2 spara (0,0) -> HIT"
if ($rHit.result -eq "HIT") { Pass "Esito HIT verificato" } else { Fail "Atteso HIT" }

# SHOT_ALREADY_FIRED
Test-Status "$baseUrl/games/$g2Id/shots" "POST" $h1 '{"x":0,"y":0}' @(400) "Sparo su cella gia' colpita (400)"

# SUNK sul DESTROYER di P2 in (9,0) e (9,1)
Fire-Shot $g2Id $h1 9 0 "P1 spara (9,0) -> HIT su DESTROYER" | Out-Null
Fire-Shot $g2Id $h2 6 0 "P2 spara (6,0) -> MISS" | Out-Null
$rSunk = Fire-Shot $g2Id $h1 9 1 "P1 spara (9,1) -> SUNK su DESTROYER"
if ($rSunk.result -eq "SUNK") { Pass "Esito SUNK verificato" } else { Fail "Atteso SUNK" }

# [6] SCENARIO 2: FINE PER ALL SUNK + SHORT POLLING + RIMOZIONE AUTOMATICA
Write-Host "`n[6] Scenario 2: Affondamento completo (AllSunk), Short Polling e rimozione" -ForegroundColor Yellow

Fire-Shot $g2Id $h2 8 0 "AllSunk - P2 spara (8,0) per restituire il turno a P1" | Out-Null

$remainingTargetsP2 = @(
    @(1,0), @(1,1), @(1,2), @(1,3), @(1,4),
    @(3,0), @(3,1), @(3,2), @(3,3),
    @(5,0), @(5,1), @(5,2),
    @(7,0), @(7,1), @(7,2)
)

$p2WaterShots = @(
    @(6,1), @(8,1), @(6,2), @(8,2), @(6,3),
    @(8,3), @(6,4), @(8,4), @(6,5), @(8,5),
    @(6,6), @(8,6), @(6,7), @(8,7)
)

$lastShot = $null
$loopOk = $true

for ($i = 0; $i -lt $remainingTargetsP2.Count; $i++) {
    $tx = $remainingTargetsP2[$i][0]
    $ty = $remainingTargetsP2[$i][1]

    try {
        $lastShot = Fire-Shot $g2Id $h1 $tx $ty "AllSunk - P1 spara ($tx,$ty)"
    }
    catch {
        $errBody = Get-ErrorBody $_
        $detail = if ($errBody) { $errBody } else { $_.Exception.Message }
        Write-Host "  -> Errore tiro P1 ($tx,$ty): $detail" -ForegroundColor Red
        Fail "Errore tiro P1 ($tx,$ty): $detail"
        $loopOk = $false
        break
    }

    if ($i -lt ($remainingTargetsP2.Count - 1)) {
        $mx = $p2WaterShots[$i][0]
        $my = $p2WaterShots[$i][1]
        try {
            Fire-Shot $g2Id $h2 $mx $my "AllSunk - P2 spara ($mx,$my)" | Out-Null
        }
        catch {
            $errBody = Get-ErrorBody $_
            $detail = if ($errBody) { $errBody } else { $_.Exception.Message }
            Write-Host "  -> Errore tiro P2 ($mx,$my): $detail" -ForegroundColor Red
            Fail "Errore tiro P2 ($mx,$my): $detail"
            $loopOk = $false
            break
        }
    }
}

if ($loopOk) {
    Show-Response "Body ultimo colpo" 200 $lastShot -Full

    if ($lastShot -eq "GAME_FINISHED" -or $lastShot.result -eq "GAME_FINISHED") {
        Pass "Colpo finale -> GAME_FINISHED"
    }
    else {
        Fail "Atteso GAME_FINISHED sull'ultimo colpo"
    }

    Test-Status "$baseUrl/games/$g2Id/shots" "POST" $h2 '{"x":8,"y":8}' @(409) "Sparo a partita gia' FINISHED (409)"

    # Short polling P1 -> FINISHED
    $spP1Fin = (Invoke-Api "$baseUrl/short-polling/games/$g2Id/status" "GET" $h1 $null "Short polling P1 -> FINISHED" -Full).Content | ConvertFrom-Json
    if ($spP1Fin.gameStatus -eq "FINISHED" -and $spP1Fin.winner -eq "Alpha") {
        Pass "Polling P1 mostra FINISHED e winner Alpha"
    }
    else {
        Fail "Atteso FINISHED per P1"
    }

    # Short polling P2 -> FINISHED (completa sawLastPolling e rimuove la partita)
    $spP2Fin = (Invoke-Api "$baseUrl/short-polling/games/$g2Id/status" "GET" $h2 $null "Short polling P2 -> FINISHED (rimozione)" -Full).Content | ConvertFrom-Json
    if ($spP2Fin.gameStatus -eq "FINISHED" -and $spP2Fin.winner -eq "Alpha") {
        Pass "Polling P2 mostra FINISHED e winner Alpha"
    }
    else {
        Fail "Atteso FINISHED per P2"
    }

    Assert-GameDeleted $g2Id $h1 "Scenario 2 P1"
    Assert-GameDeleted $g2Id $h2 "Scenario 2 P2"

    $g3 = (Invoke-Api "$baseUrl/games" "POST" $h1 $null "P1 crea nuova partita dopo AllSunk").Content | ConvertFrom-Json
    if ($null -ne $g3.id) {
        Pass "currentGameId libero per P1"
        $j3 = Invoke-Api "$baseUrl/games/$($g3.id)/join" "POST" $h2 $null "P2 join nuova partita dopo AllSunk"
        if ([int]$j3.StatusCode -eq 200) { Pass "currentGameId libero per P2" } else { Fail "P2 bloccato" }
        Invoke-Api "$baseUrl/games/$($g3.id)" "DELETE" $h1 $null "Cleanup nuova partita" | Out-Null
    }
    else {
        Fail "P1 bloccato"
    }
}

Write-Host "`n================ RIEPILOGO FINALE ================" -ForegroundColor Cyan
Write-Host "PASS: $passed" -ForegroundColor Green
Write-Host "FAIL: $failed" -ForegroundColor Red

if ($failed -eq 0) {
    Write-Host "`nTUTTI I TEST SUPERATI!" -ForegroundColor Green
}
else {
    Write-Host "`nALCUNI TEST NON SUPERATI." -ForegroundColor Red
}
