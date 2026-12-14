$baseUrl = "http://localhost:8080/Battleship/api"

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

Write-Host "`n========== GAME TEST ==========" -ForegroundColor Cyan

# 1. Registrazione giocatore
Write-Host "`n[1] Registrazione giocatore" -ForegroundColor Yellow

$body = '{"username":"GameTester"}'

try {
    $player = Invoke-RestMethod -Uri "$baseUrl/players" -Method POST -ContentType "application/json" -Body $body
    $token = $player.uuid
    $headers = @{ Authorization = "Bearer $token" }
    Write-Host "PASS - Player creato: $token" -ForegroundColor Green
    Show-Response "POST /players" 201 $player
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
    Show-Response "POST /games" 201 $game
}
catch {
    Write-Host "FAIL - $_" -ForegroundColor Red
}

# 3. Recupero partite
Write-Host "`n[3] GET /games - Token valido" -ForegroundColor Yellow

try {
    $games = Invoke-RestMethod -Uri "$baseUrl/games" -Method GET -Headers $headers
    Write-Host "PASS - Partite recuperate" -ForegroundColor Green
    Show-Response "GET /games" 200 @($games)
}
catch {
    Write-Host "FAIL - $_" -ForegroundColor Red
}

# 4. Creazione senza token
Write-Host "`n[4] POST /games - Senza token" -ForegroundColor Yellow

try {
    Invoke-RestMethod -Uri "$baseUrl/games" -Method POST | Out-Null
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
    Invoke-RestMethod -Uri "$baseUrl/games" -Method GET | Out-Null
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
    Invoke-RestMethod -Uri "$baseUrl/games" -Method POST -Headers $wrongHeaders | Out-Null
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
    Invoke-RestMethod -Uri "$baseUrl/games" -Method GET -Headers $wrongHeaders | Out-Null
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

# 8. Eliminazione partita
Write-Host "`n[8] DELETE /games/$gameId - Eliminazione partita" -ForegroundColor Yellow

if ($gameId) {
    try {
        $delResp = Invoke-WebRequest -Uri "$baseUrl/games/$gameId" -Method DELETE -Headers $headers -UseBasicParsing
        $delStatus = [int]$delResp.StatusCode
        if ($delStatus -eq 204) {
            Write-Host "PASS - Partita #$gameId eliminata (HTTP 204)" -ForegroundColor Green
        }
        else {
            Write-Host "FAIL - Atteso HTTP 204, ottenuto HTTP $delStatus" -ForegroundColor Red
        }

        $remainingGames = @(Invoke-RestMethod -Uri "$baseUrl/games" -Method GET -Headers $headers)
        $stillPresent = $remainingGames | Where-Object { $_.id -eq $gameId }
        if (-not $stillPresent) {
            Write-Host "PASS - Partita #$gameId non piu' presente in GET /games" -ForegroundColor Green
        }
        else {
            Write-Host "FAIL - Partita #$gameId ancora presente in GET /games" -ForegroundColor Red
            Show-Response "GET /games (residuo)" 200 $stillPresent
        }
    }
    catch {
        Write-Host "FAIL - Eliminazione partita #$gameId - $_" -ForegroundColor Red
    }
}
else {
    Write-Host "FAIL - Nessun gameId disponibile per DELETE" -ForegroundColor Red
}

Write-Host "`n========== GAME TEST COMPLETATI ==========" -ForegroundColor Cyan
