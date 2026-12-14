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

function Test-HttpError($uri, $method, $headers, $body, $expectedStatuses, $description) {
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
        Fail "$description - Richiesta accettata (atteso HTTP $($expectedStatuses -join '/'))"
    }
    catch {
        $status = Get-StatusCode $_
        $errBody = Get-ErrorBody $_
        Show-Response $description $status $errBody -Full

        if ($expectedStatuses -contains $status) {
            Pass "$description - HTTP $status"
        }
        else {
            Fail "$description - HTTP $status (atteso $($expectedStatuses -join '/'))"
        }
    }
}

function Fire-Shot($gameId, $headers, $x, $y, $label = $null) {
    $body = @{ x = $x; y = $y } | ConvertTo-Json
    $tag = if ($label) { $label } else { "POST /games/$gameId/shots ($x,$y)" }
    $resp = Invoke-Api "$baseUrl/games/$gameId/shots" "POST" $headers $body $tag
    return ($resp.Content | ConvertFrom-Json)
}

function Assert-GameDeleted($gameId, $hPlayer, $scenarioName) {
    Write-Host "  Verifica cancellazione partita #$gameId ($scenarioName)..." -ForegroundColor DarkYellow

    # 1) GET /games/{id} deve restituire 404 GAME_NOT_FOUND
    Test-HttpError "$baseUrl/games/$gameId" "GET" $hPlayer $null @(404) "GET /games/$gameId dopo cancellazione"

    # 2) GET /short-polling/games/{id}/status deve restituire 400 GAME_NOT_FOUND (o 404)
    Test-HttpError "$baseUrl/short-polling/games/$gameId/status" "GET" $hPlayer $null @(400, 404) "GET /short-polling/games/$gameId/status dopo cancellazione"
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

Write-Host "`n================ TEST CICLO VITA PARTITE (BRUSCA & ALL SUNK) ================" -ForegroundColor Cyan

# ==============================================================================
# SCENARIO A: PARTITA BRUSCAMENTE FINITA (DELETE /games/{id} durante IN_PROGRESS)
# ==============================================================================
Write-Host "`n[SCENARIO A] Partita bruscamente terminata tramite DELETE /games/{id}" -ForegroundColor Yellow

$aP1 = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"AbruptP1"}' "Crea AbruptP1").Content | ConvertFrom-Json
$ah1 = @{ Authorization = "Bearer $($aP1.uuid)" }

$aP2 = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"AbruptP2"}' "Crea AbruptP2").Content | ConvertFrom-Json
$ah2 = @{ Authorization = "Bearer $($aP2.uuid)" }

$gameA = (Invoke-Api "$baseUrl/games" "POST" $ah1 "Crea partita Scenario A").Content | ConvertFrom-Json
$gameAId = $gameA.id

Invoke-Api "$baseUrl/games/$gameAId/join" "POST" $ah2 "AbruptP2 entra in partita A" | Out-Null
Invoke-Api "$baseUrl/games/$gameAId/ships" "POST" $ah1 $fleetP1 "Piazza flotta AbruptP1" | Out-Null
Invoke-Api "$baseUrl/games/$gameAId/ships" "POST" $ah2 $fleetP2 "Piazza flotta AbruptP2" | Out-Null

# Qualche tiro prima della chiusura brusca
Fire-Shot $gameAId $ah1 0 0 "Scenario A - Tiro P1 (0,0)" | Out-Null
Fire-Shot $gameAId $ah2 0 0 "Scenario A - Tiro P2 (0,0)" | Out-Null

# Chiusura brusca da parte di P1
$delResp = Invoke-Api "$baseUrl/games/$gameAId" "DELETE" $ah1 $null "DELETE /games/$gameAId (chiusura brusca)"
if ([int]$delResp.StatusCode -eq 204) {
    Pass "Chiusura brusca partita #$gameAId -> HTTP 204"
}
else {
    Fail "Atteso HTTP 204 su DELETE partita #$gameAId"
}

Assert-GameDeleted $gameAId $ah1 "Scenario A - P1"
Assert-GameDeleted $gameAId $ah2 "Scenario A - P2"

# Verifica che i currentGameId siano stati liberati creando una nuova partita con AbruptP1
$recreateA = Invoke-Api "$baseUrl/games" "POST" $ah1 $null "Nuova partita di AbruptP1 dopo chiusura brusca"
if ([int]$recreateA.StatusCode -eq 201) {
    Pass "currentGameId liberato per AbruptP1 dopo chiusura brusca"
    $newGameAId = ($recreateA.Content | ConvertFrom-Json).id
    Invoke-Api "$baseUrl/games/$newGameAId" "DELETE" $ah1 $null "Pulizia nuova partita A" | Out-Null
}
else {
    Fail "AbruptP1 ancora bloccato in partita dopo chiusura brusca"
}

# ==============================================================================
# SCENARIO B: PARTITA FINITA PER ALL SUNK + SHORT POLLING + RIMOZIONE AUTOMATICA
# ==============================================================================
Write-Host "`n[SCENARIO B] Partita terminata per AllSunk + Short Polling + Rimozione" -ForegroundColor Yellow

$bP1 = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"SinkerP1"}' "Crea SinkerP1").Content | ConvertFrom-Json
$bh1 = @{ Authorization = "Bearer $($bP1.uuid)" }

$bP2 = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"SinkerP2"}' "Crea SinkerP2").Content | ConvertFrom-Json
$bh2 = @{ Authorization = "Bearer $($bP2.uuid)" }

$gameB = (Invoke-Api "$baseUrl/games" "POST" $bh1 "Crea partita Scenario B").Content | ConvertFrom-Json
$gameBId = $gameB.id

Invoke-Api "$baseUrl/games/$gameBId/join" "POST" $bh2 "SinkerP2 entra in partita B" | Out-Null
Invoke-Api "$baseUrl/games/$gameBId/ships" "POST" $bh1 $fleetP1 "Piazza flotta SinkerP1" | Out-Null
Invoke-Api "$baseUrl/games/$gameBId/ships" "POST" $bh2 $fleetP2 "Piazza flotta SinkerP2" | Out-Null

# Tutte le 17 celle delle navi di P2
$allTargetsP2 = @(
    @(1,0), @(1,1), @(1,2), @(1,3), @(1,4),
    @(3,0), @(3,1), @(3,2), @(3,3),
    @(5,0), @(5,1), @(5,2),
    @(7,0), @(7,1), @(7,2),
    @(9,0), @(9,1)
)

# Colpi in acqua di P2
$p2WaterShots = @(
    @(6,0), @(8,0), @(6,1), @(8,1), @(6,2),
    @(8,2), @(6,3), @(8,3), @(6,4), @(8,4),
    @(6,5), @(8,5), @(6,6), @(8,6), @(6,7),
    @(8,7), @(6,8), @(8,8), @(6,9), @(8,9)
)

$finalShot = $null

for ($i = 0; $i -lt $allTargetsP2.Count; $i++) {
    $tx = $allTargetsP2[$i][0]
    $ty = $allTargetsP2[$i][1]

    $finalShot = Fire-Shot $gameBId $bh1 $tx $ty "Scenario B - P1 spara ($tx,$ty)"

    if ($i -lt ($allTargetsP2.Count - 1)) {
        $mx = $p2WaterShots[$i][0]
        $my = $p2WaterShots[$i][1]
        Fire-Shot $gameBId $bh2 $mx $my "Scenario B - P2 spara ($mx,$my)" | Out-Null
    }
}

Show-Response "Risposta colpo finale P1" 200 $finalShot -Full

if ($finalShot.result -eq "GAME_FINISHED" -or $finalShot -eq "GAME_FINISHED") {
    Pass "Ultimo colpo ha restituito GAME_FINISHED"
}
else {
    Fail "Atteso GAME_FINISHED sull'ultimo colpo"
}

# Short polling P1 dopo colpo vincente
$pollBeforeP2 = Invoke-Api "$baseUrl/short-polling/games/$gameBId/status" "GET" $bh1 $null "Short polling P1 dopo colpo vincente"
$pollBeforeP2Obj = $pollBeforeP2.Content | ConvertFrom-Json
if ($pollBeforeP2Obj.gameStatus -eq "FINISHED") {
    Pass "Polling P1 mostra gameStatus = FINISHED"
}
else {
    Fail "Atteso gameStatus = FINISHED per P1 (ricevuto: $($pollBeforeP2Obj.gameStatus))"
}

# Short polling P2 -> FINISHED -> rimozione
$pollP2 = Invoke-Api "$baseUrl/short-polling/games/$gameBId/status" "GET" $bh2 $null "Short polling P2 (legge FINISHED e triggera rimozione)"
$pollP2Obj = $pollP2.Content | ConvertFrom-Json
if ($pollP2Obj.gameStatus -eq "FINISHED") {
    Pass "Polling P2 ha letto gameStatus = FINISHED"
}
else {
    Fail "Atteso gameStatus = FINISHED per P2 (ricevuto: $($pollP2Obj.gameStatus))"
}

Assert-GameDeleted $gameBId $bh1 "Scenario B - P1 dopo polling P2"
Assert-GameDeleted $gameBId $bh2 "Scenario B - P2 dopo polling P2"

Test-HttpError "$baseUrl/games/$gameBId/shots" "POST" $bh1 '{"x":2,"y":2}' @(404, 409) "POST /shots dopo chiusura e rimozione partita #$gameBId"

$newGameB = Invoke-Api "$baseUrl/games" "POST" $bh1 $null "SinkerP1 crea nuova partita dopo AllSunk"
if ([int]$newGameB.StatusCode -eq 201) {
    $newGameBId = ($newGameB.Content | ConvertFrom-Json).id
    Pass "currentGameId liberato per SinkerP1"

    $joinB2 = Invoke-Api "$baseUrl/games/$newGameBId/join" "POST" $bh2 $null "SinkerP2 entra nella nuova partita #$newGameBId"
    if ([int]$joinB2.StatusCode -eq 200) {
        Pass "currentGameId liberato anche per SinkerP2"
    }
    else {
        Fail "SinkerP2 non puo' entrare nella nuova partita"
    }

    Invoke-Api "$baseUrl/games/$newGameBId" "DELETE" $bh1 $null "Pulizia nuova partita B" | Out-Null
}
else {
    Fail "SinkerP1 non puo' creare una nuova partita dopo AllSunk"
}

Write-Host "`n================ RIEPILOGO ================" -ForegroundColor Cyan
Write-Host "PASS: $passed" -ForegroundColor Green
Write-Host "FAIL: $failed" -ForegroundColor Red

if ($failed -eq 0) {
    Write-Host "`nTUTTI GLI SCENARI SUPERATI!" -ForegroundColor Green
}
else {
    Write-Host "`nALCUNI TEST NON SUPERATI." -ForegroundColor Red
}
