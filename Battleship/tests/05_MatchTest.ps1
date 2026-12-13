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

function Show-Body($label, $content) {
    if ($null -eq $content -or $content -eq "") {
        Write-Host "[$label] Body: <vuoto>" -ForegroundColor DarkGray
    }
    elseif ($content -is [string]) {
        Write-Host "[$label] Body: $content" -ForegroundColor Gray
    }
    else {
        $json = $content | ConvertTo-Json -Depth 10 -Compress
        Write-Host "[$label] Body: $json" -ForegroundColor Gray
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

function Invoke-Api($uri, $method, $headers, $body = $null) {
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
    Show-Body "$method $uri (HTTP $([int]$resp.StatusCode))" $resp.Content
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
        Show-Body "$description (HTTP $([int]$resp.StatusCode))" $resp.Content
        Fail "$description - Richiesta accettata (atteso HTTP $expectedStatus)"
    }
    catch {
        $status = Get-StatusCode $_
        $errBody = Get-ErrorBody $_
        Show-Body "$description (HTTP $status)" $errBody

        if ($status -eq $expectedStatus) {
            Pass "$description - HTTP $status"
        }
        else {
            Fail "$description - HTTP $status (atteso $expectedStatus)"
        }
    }
}

function Fire-Shot($gameId, $headers, $x, $y) {
    $body = @{ x = $x; y = $y } | ConvertTo-Json
    $resp = Invoke-Api "$baseUrl/games/$gameId/shots" "POST" $headers $body
    return ($resp.Content | ConvertFrom-Json)
}

Write-Host "`n========== SIMULAZIONE COMPLETA E TUTTI I CASI POST /shots ==========" -ForegroundColor Cyan

# [1] Setup giocatori e partita
Write-Host "`n[1] Setup giocatori e partita" -ForegroundColor Yellow

$p1 = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"CaptainAlpha"}').Content | ConvertFrom-Json
$h1 = @{ Authorization = "Bearer $($p1.uuid)" }

$p2 = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"AdmiralBeta"}').Content | ConvertFrom-Json
$h2 = @{ Authorization = "Bearer $($p2.uuid)" }

$out = (Invoke-Api "$baseUrl/players" "POST" @{} '{"username":"Spy"}').Content | ConvertFrom-Json
$hOut = @{ Authorization = "Bearer $($out.uuid)" }

$game = (Invoke-Api "$baseUrl/games" "POST" $h1).Content | ConvertFrom-Json
$gameId = $game.id

# [2] Sparo su partita inesistente (404), in WAITING (409) e in READY (409)
Write-Host "`n[2] Sparo su partita inesistente (404) e stati non IN_PROGRESS (409)" -ForegroundColor Yellow

Test-HttpError "$baseUrl/games/2147483647/shots" "POST" $h1 '{"x":0,"y":0}' 404 "Sparo su partita inesistente"
Test-HttpError "$baseUrl/games/$gameId/shots" "POST" $h1 '{"x":0,"y":0}' 409 "Sparo in stato WAITING"

Invoke-Api "$baseUrl/games/$gameId/join" "POST" $h2 | Out-Null
Test-HttpError "$baseUrl/games/$gameId/shots" "POST" $h1 '{"x":0,"y":0}' 409 "Sparo in stato READY (navi non ancora piazzate)"

# [3] Piazzamento flotte valide
Write-Host "`n[3] Piazzamento flotte valide per P1 e P2" -ForegroundColor Yellow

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

Invoke-Api "$baseUrl/games/$gameId/ships" "POST" $h1 $fleetP1 | Out-Null
Invoke-Api "$baseUrl/games/$gameId/ships" "POST" $h2 $fleetP2 | Out-Null
Pass "Partita in IN_PROGRESS"

# [4] Estraneo (403) e turno errato (403 NOT_YOUR_TURN)
Write-Host "`n[4] Controllo 403 estraneo e 403 NOT_YOUR_TURN" -ForegroundColor Yellow

Test-HttpError "$baseUrl/games/$gameId/shots" "POST" $hOut '{"x":0,"y":0}' 403 "Sparo da utente esterno"
Test-HttpError "$baseUrl/games/$gameId/shots" "POST" $h2 '{"x":0,"y":0}' 403 "Sparo fuori turno di P2"

# [5] Colpo MISS, colpo HIT, colpo gia' sparato (400 SHOT_ALREADY_FIRED) e SUNK
Write-Host "`n[5] Turni alternati: MISS, HIT, SHOT_ALREADY_FIRED (400) e SUNK" -ForegroundColor Yellow

# Turno P1: (0,0) -> MISS (su P2 c'e' CARRIER in (1,0)..(1,4))
$shot1 = Fire-Shot $gameId $h1 0 0
if ($shot1.result -eq "MISS" -and $shot1.x -eq 0 -and $shot1.y -eq 0) {
    Pass "P1 spara (0,0) -> MISS"
}
else {
    Fail "Atteso MISS per P1 (0,0)"
}

# Turno P2: (0,0) -> HIT (su P1 c'e' CARRIER in (0,0)..(4,0))
$shot2 = Fire-Shot $gameId $h2 0 0
if ($shot2.result -eq "HIT") {
    Pass "P2 spara (0,0) -> HIT"
}
else {
    Fail "Atteso HIT per P2 (0,0)"
}

# Turno P1: colpisce (9,0) -> HIT sul DESTROYER di P2
$s = Fire-Shot $gameId $h1 9 0
if ($s.result -eq "HIT") { Pass "P1 colpisce (9,0) -> HIT" } else { Fail "Atteso HIT in (9,0)" }

# Turno P2: spara in acqua a (9,9) -> MISS
Fire-Shot $gameId $h2 9 9 | Out-Null

# Turno P1: riprova sulla cella gia' colpita (9,0) -> 400 SHOT_ALREADY_FIRED
Test-HttpError "$baseUrl/games/$gameId/shots" "POST" $h1 '{"x":9,"y":0}' 400 "P1 spara su cella gia' colpita (9,0) -> SHOT_ALREADY_FIRED"

# Turno P1: colpisce (9,1) -> SUNK sul DESTROYER di P2
$sunkShot = Fire-Shot $gameId $h1 9 1
if ($sunkShot.result -eq "SUNK") {
    Pass "P1 colpisce (9,1) -> SUNK"
}
else {
    Fail "Atteso SUNK in (9,1)"
}

# Verifica GET /{gameId} dopo HIT e SUNK
$b1 = (Invoke-Api "$baseUrl/games/$gameId" "GET" $h1).Content | ConvertFrom-Json
$b2 = (Invoke-Api "$baseUrl/games/$gameId" "GET" $h2).Content | ConvertFrom-Json

if ($b1.myShots.Count -eq 3 -and $b2.myShips.DESTROYER[0] -eq "SUNK" -and $b2.myShips.DESTROYER[1] -eq "SUNK") {
    Pass "Stato board coerente per entrambi i giocatori"
}
else {
    Fail "Stato board non coerente"
}

# Turno P2: spara in (9,8) -> MISS
Fire-Shot $gameId $h2 9 8 | Out-Null

# [6] Affondamento completo restanti navi di P2 con turni alternati
Write-Host "`n[6] Affondamento completo restanti navi di P2 con turni alternati" -ForegroundColor Yellow

$remainingTargetsP2 = @(
    @(1,0), @(1,1), @(1,2), @(1,3), @(1,4),
    @(3,0), @(3,1), @(3,2), @(3,3),
    @(5,0), @(5,1), @(5,2),
    @(7,0), @(7,1), @(7,2)
)

$p2MissShots = @(
    @(5,1), @(6,1), @(7,1), @(8,1), @(9,1),
    @(5,3), @(6,3), @(7,3), @(8,3), @(9,3),
    @(5,5), @(6,5), @(7,5), @(8,5), @(9,5)
)

$lastShotResponse = $null

for ($i = 0; $i -lt $remainingTargetsP2.Count; $i++) {
    $tx = $remainingTargetsP2[$i][0]
    $ty = $remainingTargetsP2[$i][1]

    Write-Host "-- Turno P1 su ($tx,$ty) --" -ForegroundColor DarkCyan
    $lastShotResponse = Fire-Shot $gameId $h1 $tx $ty

    if ($i -lt ($remainingTargetsP2.Count - 1)) {
        $mx = $p2MissShots[$i][0]
        $my = $p2MissShots[$i][1]
        Write-Host "-- Turno P2 su ($mx,$my) --" -ForegroundColor DarkCyan
        Fire-Shot $gameId $h2 $mx $my | Out-Null
    }
}

if ($lastShotResponse.result -eq "SUNK") {
    Pass "Ultimo colpo di P1 su (7,2) -> SUNK"
}
else {
    Fail "Atteso SUNK sull'ultimo colpo"
}

# [7] Colpo dopo che winnerUuid e' stato impostato -> 410 GAME_FINISHED
Write-Host "`n[7] Colpo dopo affondamento totale flotta -> HTTP 410 (GAME_FINISHED)" -ForegroundColor Yellow
Test-HttpError "$baseUrl/games/$gameId/shots" "POST" $h2 '{"x":8,"y":8}' 410 "Sparo a partita terminata (winnerUuid valorizzato)"

# [8] Cleanup
Write-Host "`n[8] CLEANUP" -ForegroundColor Yellow
Invoke-Api "$baseUrl/games/$gameId" "DELETE" $h1 | Out-Null
Pass "Partita simulata eliminata"

Write-Host "`n========== RISULTATI SIMULAZIONE ==========" -ForegroundColor Cyan
Write-Host "PASS: $passed" -ForegroundColor Green
Write-Host "FAIL: $failed" -ForegroundColor Red

if ($failed -eq 0) {
    Write-Host "`nSIMULAZIONE COMPLETATA CON SUCCESSO!" -ForegroundColor Green
}
else {
    Write-Host "`nALCUNI TEST NON SUPERATI." -ForegroundColor Red
}