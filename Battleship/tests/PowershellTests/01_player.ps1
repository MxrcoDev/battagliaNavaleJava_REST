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

Write-Host "`n========== PLAYER TEST ==========" -ForegroundColor Cyan

# 1. Registrazione
Write-Host "`n[1] POST /players - Registrazione" -ForegroundColor Yellow

$body = '{"username":"MarcoTest"}'

try {
    $player = Invoke-RestMethod -Uri "$baseUrl/players" -Method POST -ContentType "application/json" -Body $body
    $token = $player.uuid
    Write-Host "PASS - Player creato: $token" -ForegroundColor Green
    Show-Response "POST /players" 201 $player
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
    Show-Response "GET /players/me" 200 $result
}
catch {
    Write-Host "FAIL - $_" -ForegroundColor Red
}

# 3. Senza token
Write-Host "`n[3] GET /players/me - Senza token" -ForegroundColor Yellow

try {
    Invoke-RestMethod -Uri "$baseUrl/players/me" -Method GET | Out-Null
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
    Invoke-RestMethod -Uri "$baseUrl/players/me" -Method GET -Headers $wrongHeaders | Out-Null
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
