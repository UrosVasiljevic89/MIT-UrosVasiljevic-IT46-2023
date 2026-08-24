# Salon Data Seeding Script
# Adds realistic past-month data for demo salon

$BaseUrl = "http://localhost:3001/api"
$LocationId = "b1c2d3e4-f5a6-7890-bcde-f12345678901"

function Invoke-Api {
    param(
        [string]$Method,
        [string]$Path,
        [object]$Body,
        [string]$Token
    )
    $headers = @{ "Content-Type" = "application/json" }
    if ($Token) { $headers["Authorization"] = "Bearer $Token" }
    $uri = "$BaseUrl$Path"
    try {
        if ($Body) {
            $json = $Body | ConvertTo-Json -Depth 10
            $response = Invoke-RestMethod -Method $Method -Uri $uri -Headers $headers -Body $json -ErrorAction Stop
        } else {
            $response = Invoke-RestMethod -Method $Method -Uri $uri -Headers $headers -ErrorAction Stop
        }
        return $response
    } catch {
        $status = $_.Exception.Response.StatusCode.value__
        $msg = $_.ErrorDetails.Message
        Write-Host "  ERROR $status on $Method $Path : $msg" -ForegroundColor Red
        return $null
    }
}

# 1. Login
Write-Host "[1/8] Logging in..." -ForegroundColor Cyan
$loginResp = Invoke-Api -Method POST -Path "/auth/login" -Body @{
    email = "admin@demo.com"
    password = "password123"
}
if (-not $loginResp -or -not $loginResp.token) {
    Write-Host "Login failed. Is the backend running on port 3001?" -ForegroundColor Red
    exit 1
}
$Token = $loginResp.token
Write-Host "  Logged in OK." -ForegroundColor Green

function ConvertTo-IsoUtc {
    param([DateTime]$dt)
    return $dt.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss") + "Z"
}

# 2. Clean existing data (appointments + clients first, so no orphaned
#    references/ghost staff linger in analytics after staff are recreated)
Write-Host "[2/8] Cleaning existing test data..." -ForegroundColor Cyan

$cleanupFrom = ConvertTo-IsoUtc ([DateTime]::Today.AddDays(-90))
$cleanupTo = ConvertTo-IsoUtc ([DateTime]::Today.AddDays(30))
$existingAppts = Invoke-Api -Method GET -Path "/appointments?from=$cleanupFrom&to=$cleanupTo" -Token $Token
if ($existingAppts) {
    foreach ($a in $existingAppts) {
        Invoke-Api -Method DELETE -Path "/appointments/$($a.id)" -Token $Token | Out-Null
    }
    Write-Host "  Deleted $($existingAppts.Count) appointments" -ForegroundColor DarkGray
}

$existingClients = Invoke-Api -Method GET -Path "/clients" -Token $Token
if ($existingClients) {
    foreach ($c in $existingClients) {
        Invoke-Api -Method DELETE -Path "/clients/$($c.id)" -Token $Token | Out-Null
    }
    Write-Host "  Deleted $($existingClients.Count) clients" -ForegroundColor DarkGray
}

$existingStaff = Invoke-Api -Method GET -Path "/staff" -Token $Token
if ($existingStaff) {
    foreach ($s in $existingStaff) {
        Invoke-Api -Method DELETE -Path "/staff/$($s.id)" -Token $Token | Out-Null
        Write-Host "  Deleted staff: $($s.firstName) $($s.lastName)" -ForegroundColor DarkGray
    }
}

$existingServices = Invoke-Api -Method GET -Path "/services" -Token $Token
if ($existingServices) {
    foreach ($svc in $existingServices) {
        Invoke-Api -Method DELETE -Path "/services/$($svc.id)" -Token $Token | Out-Null
        Write-Host "  Deleted service: $($svc.name)" -ForegroundColor DarkGray
    }
}

$existingCats = Invoke-Api -Method GET -Path "/service-categories" -Token $Token
if ($existingCats) {
    foreach ($c in $existingCats) {
        Invoke-Api -Method DELETE -Path "/service-categories/$($c.id)" -Token $Token | Out-Null
        Write-Host "  Deleted category: $($c.name)" -ForegroundColor DarkGray
    }
}
Write-Host "  Cleanup done." -ForegroundColor Green

# 3. Create staff
Write-Host "[3/8] Creating staff members..." -ForegroundColor Cyan

$staffData = @(
    @{ firstName = "Milica";  lastName = "Jovanovic"; email = "milica@demosalon.rs"; phone = "0641234567"; role = "STAFF"; color = "#EC4899"; password = "staff123" },
    @{ firstName = "Stefan";  lastName = "Petrovic";  email = "stefan@demosalon.rs"; phone = "0652345678"; role = "STAFF"; color = "#3B82F6"; password = "staff123" },
    @{ firstName = "Ana";     lastName = "Nikolic";   email = "ana@demosalon.rs";    phone = "0663456789"; role = "STAFF"; color = "#22C55E"; password = "staff123" },
    @{ firstName = "Nemanja"; lastName = "Djordjevic";email = "nemanja@demosalon.rs";phone = "0674567890"; role = "STAFF"; color = "#F97316"; password = "staff123" }
)

$createdStaff = @()
foreach ($s in $staffData) {
    $resp = Invoke-Api -Method POST -Path "/staff" -Body $s -Token $Token
    if ($resp -and $resp.id) {
        $createdStaff += $resp
        Write-Host "  Created: $($resp.firstName) $($resp.lastName) [$($resp.id)]" -ForegroundColor Green
    }
}

# 4. Create service categories
Write-Host "[4/8] Creating service categories..." -ForegroundColor Cyan

$catData = @(
    @{ name = "Sisanje";      description = "Musko i zensko sisanje" },
    @{ name = "Bojenje";      description = "Bojenje, pramenovi i dekoloracija" },
    @{ name = "Tretmani";     description = "Keratin, regeneracija i nega kose" },
    @{ name = "Stilizovanje"; description = "Feniranje, uvijanje i pundjanje" }
)

$createdCats = @()
foreach ($c in $catData) {
    $resp = Invoke-Api -Method POST -Path "/service-categories" -Body $c -Token $Token
    if ($resp -and $resp.id) {
        $createdCats += $resp
        Write-Host "  Created category: $($resp.name) [$($resp.id)]" -ForegroundColor Green
    }
}

$catSisanje     = ($createdCats | Where-Object { $_.name -eq "Sisanje"      })[0]
$catBojenje     = ($createdCats | Where-Object { $_.name -eq "Bojenje"      })[0]
$catTretmani    = ($createdCats | Where-Object { $_.name -eq "Tretmani"     })[0]
$catStilizovanje= ($createdCats | Where-Object { $_.name -eq "Stilizovanje" })[0]

# 5. Create services
Write-Host "[5/8] Creating services..." -ForegroundColor Cyan

$serviceData = @()
if ($catSisanje) {
    $serviceData += @{ name = "Zensko sisanje";    duration = 45;  price = 1800; categoryId = $catSisanje.id }
    $serviceData += @{ name = "Musko sisanje";     duration = 30;  price = 1200; categoryId = $catSisanje.id }
    $serviceData += @{ name = "Sisanje + pranje";  duration = 60;  price = 2200; categoryId = $catSisanje.id }
    $serviceData += @{ name = "Decije sisanje";    duration = 30;  price = 900;  categoryId = $catSisanje.id }
}
if ($catBojenje) {
    $serviceData += @{ name = "Bojenje cele kose"; duration = 120; price = 4500; categoryId = $catBojenje.id }
    $serviceData += @{ name = "Pramenovi folia";   duration = 150; price = 6000; categoryId = $catBojenje.id }
    $serviceData += @{ name = "Balayage";          duration = 180; price = 8500; categoryId = $catBojenje.id }
}
if ($catTretmani) {
    $serviceData += @{ name = "Keratin tretman";       duration = 180; price = 9000; categoryId = $catTretmani.id }
    $serviceData += @{ name = "Dubinska regeneracija"; duration = 60;  price = 2500; categoryId = $catTretmani.id }
}
if ($catStilizovanje) {
    $serviceData += @{ name = "Feniranje i oblikovanje"; duration = 45; price = 1500; categoryId = $catStilizovanje.id }
}

$createdServices = @()
foreach ($svc in $serviceData) {
    $resp = Invoke-Api -Method POST -Path "/services" -Body $svc -Token $Token
    if ($resp -and $resp.id) {
        $createdServices += $resp
        Write-Host "  Created service: $($resp.name) ($($resp.duration)min, $($resp.price) RSD)" -ForegroundColor Green
    }
}

# 6. Create clients
Write-Host "[6/8] Creating clients..." -ForegroundColor Cyan

$clientData = @(
    @{ firstName = "Jovana";     lastName = "Markovic";    phone = "0611111111"; email = "jovana.markovic@gmail.com" },
    @{ firstName = "Marija";     lastName = "Stojanovic";  phone = "0622222222"; email = "marija.s@gmail.com" },
    @{ firstName = "Tamara";     lastName = "Ilic";        phone = "0633333333"; email = "tamara.ilic@yahoo.com" },
    @{ firstName = "Ivana";      lastName = "Djoric";      phone = "0644444444"; email = "ivana.djoric@gmail.com" },
    @{ firstName = "Dragana";    lastName = "Stankovic";   phone = "0655555555"; email = "dragana.st@hotmail.com" },
    @{ firstName = "Milena";     lastName = "Vasic";       phone = "0666666666"; email = "milena.vasic@gmail.com" },
    @{ firstName = "Bojana";     lastName = "Lazarevic";   phone = "0677777777"; email = "bojana.l@gmail.com" },
    @{ firstName = "Natasa";     lastName = "Pejovic";     phone = "0688888888"; email = "natasa.p@yahoo.com" },
    @{ firstName = "Jelena";     lastName = "Todorovic";   phone = "0699999999"; email = "jelena.t@gmail.com" },
    @{ firstName = "Sandra";     lastName = "Milosevic";   phone = "0611223344"; email = "sandra.m@gmail.com" },
    @{ firstName = "Aleksandar"; lastName = "Pavlovic";    phone = "0622334455"; email = "alex.pavlovic@gmail.com" },
    @{ firstName = "Nikola";     lastName = "Ristic";      phone = "0633445566"; email = "nikola.ristic@gmail.com" },
    @{ firstName = "Marko";      lastName = "Jankovic";    phone = "0644556677"; email = "marko.j@gmail.com" },
    @{ firstName = "Dusan";      lastName = "Savic";       phone = "0655667788"; email = "dusan.savic@hotmail.com" },
    @{ firstName = "Katarina";   lastName = "Milovanovic"; phone = "0666778899"; email = "kata.m@gmail.com" },
    @{ firstName = "Vesna";      lastName = "Djuric";      phone = "0677889900"; email = "vesna.djuric@gmail.com" },
    @{ firstName = "Lidija";     lastName = "Popovic";     phone = "0688990011"; email = "lidija.p@yahoo.com" },
    @{ firstName = "Maja";       lastName = "Simic";       phone = "0699001122"; email = "maja.simic@gmail.com" },
    @{ firstName = "Zorica";     lastName = "Lukic";       phone = "0611002233"; email = "zorica.l@gmail.com" },
    @{ firstName = "Biljana";    lastName = "Nedeljkovic"; phone = "0622113344"; email = "biljana.n@gmail.com" }
)

$createdClients = @()
foreach ($c in $clientData) {
    $resp = Invoke-Api -Method POST -Path "/clients" -Body $c -Token $Token
    if ($resp -and $resp.id) {
        $createdClients += $resp
        Write-Host "  Created client: $($resp.firstName) $($resp.lastName)" -ForegroundColor Green
    }
}

# 7. Generate appointments
Write-Host "[7/8] Generating appointments for the past 30 days..." -ForegroundColor Cyan

if ($createdStaff.Count -eq 0 -or $createdServices.Count -eq 0 -or $createdClients.Count -eq 0) {
    Write-Host "  Not enough data to create appointments." -ForegroundColor Red
    exit 1
}

$durationMap = @{}
foreach ($svc in $createdServices) { $durationMap[$svc.id] = [int]$svc.duration }

$today = [DateTime]::Today
$appointmentCount = 0
$errorCount = 0

$bookedSlots = @{}

function Test-Overlap {
    param([string]$key, [int]$startMin, [int]$endMin)
    if (-not $bookedSlots.ContainsKey($key)) { return $false }
    foreach ($slot in $bookedSlots[$key]) {
        if ($startMin -lt $slot[1] -and $endMin -gt $slot[0]) { return $true }
    }
    return $false
}

function Register-Slot {
    param([string]$key, [int]$startMin, [int]$endMin)
    if (-not $bookedSlots.ContainsKey($key)) { $bookedSlots[$key] = [System.Collections.ArrayList]::new() }
    [void]$bookedSlots[$key].Add(@($startMin, $endMin))
}

# Time slots 9:00-19:00
$slotMinutes = @()
for ($h = 9; $h -lt 19; $h++) {
    for ($m = 0; $m -lt 60; $m += 15) { $slotMinutes += ($h * 60 + $m) }
}

$rng = [System.Random]::new(42)

for ($daysAgo = 30; $daysAgo -ge 1; $daysAgo--) {
    $day = $today.AddDays(-$daysAgo)
    if ($day.DayOfWeek -eq [DayOfWeek]::Sunday) { continue }

    $dailyTarget = $rng.Next(8, 17)
    $dailyCreated = 0

    $shuffledStaff = $createdStaff | Sort-Object { $rng.Next() }

    foreach ($staff in $shuffledStaff) {
        if ($dailyCreated -ge $dailyTarget) { break }

        $staffTarget = $rng.Next(2, 6)
        $staffCount = 0

        $shuffledSlots = $slotMinutes | Sort-Object { $rng.Next() }

        foreach ($slotStart in $shuffledSlots) {
            if ($staffCount -ge $staffTarget -or $dailyCreated -ge $dailyTarget) { break }

            $svc = $createdServices[$rng.Next($createdServices.Count)]
            $duration = $durationMap[$svc.id]
            $slotEnd = $slotStart + $duration

            if ($slotEnd -gt (19 * 60)) { continue }

            $dayKey = "$($staff.id)|$($day.ToString('yyyy-MM-dd'))"
            if (Test-Overlap -key $dayKey -startMin $slotStart -endMin $slotEnd) { continue }

            $client = $createdClients[$rng.Next($createdClients.Count)]

            if ($daysAgo -le 7) {
                $r = $rng.Next(10)
                if ($r -lt 8)     { $status = "COMPLETED" }
                elseif ($r -lt 9) { $status = "CANCELED" }
                else              { $status = "NO_SHOW" }
            } elseif ($daysAgo -le 14) {
                $r = $rng.Next(10)
                if ($r -lt 9) { $status = "COMPLETED" }
                else          { $status = "CANCELED" }
            } else {
                $r = $rng.Next(10)
                if ($r -lt 8)     { $status = "COMPLETED" }
                elseif ($r -lt 9) { $status = "CANCELED" }
                else              { $status = "NO_SHOW" }
            }

            $startH  = [math]::Floor($slotStart / 60)
            $startM  = $slotStart % 60
            $startDt = [DateTime]::new($day.Year, $day.Month, $day.Day, $startH, $startM, 0)
            $endDt   = $startDt.AddMinutes($duration)

            $body = @{
                clientId   = $client.id
                staffId    = $staff.id
                serviceIds = @($svc.id)
                locationId = $LocationId
                startTime  = ConvertTo-IsoUtc $startDt
                endTime    = ConvertTo-IsoUtc $endDt
                status     = $status
                source     = "admin"
                notes      = ""
            }

            $resp = Invoke-Api -Method POST -Path "/appointments" -Body $body -Token $Token
            if ($resp -and $resp.id) {
                # The create endpoint always sets status=PENDING regardless of what
                # we send, so patch the real status in as a follow-up call.
                if ($status -ne "PENDING") {
                    Invoke-Api -Method PATCH -Path "/appointments/$($resp.id)/status" -Body @{ status = $status } -Token $Token | Out-Null
                }
                Register-Slot -key $dayKey -startMin $slotStart -endMin $slotEnd
                $appointmentCount++
                $staffCount++
                $dailyCreated++
                Write-Host "  [$($day.ToString('dd.MM'))] $($staff.firstName) + $($client.firstName) | $($svc.name) $($startDt.ToString('HH:mm')) [$status]" -ForegroundColor DarkGray
            } else {
                $errorCount++
            }
        }
    }

    Write-Host "  $($day.ToString('dd.MM.yyyy')) ($($day.DayOfWeek)): $dailyCreated appointments" -ForegroundColor Yellow
}

# 8. Generate appointments for today + next 9 days (10 days total) so the
#    calendar, dashboard and analytics all have upcoming bookings too.
Write-Host "[8/8] Generating appointments for the next 10 days..." -ForegroundColor Cyan

$now = Get-Date
$nowMinutes = $now.Hour * 60 + $now.Minute

for ($daysAhead = 0; $daysAhead -le 9; $daysAhead++) {
    $day = $today.AddDays($daysAhead)
    if ($day.DayOfWeek -eq [DayOfWeek]::Sunday) { continue }

    $dailyTarget = $rng.Next(8, 17)
    $dailyCreated = 0

    $shuffledStaff = $createdStaff | Sort-Object { $rng.Next() }

    foreach ($staff in $shuffledStaff) {
        if ($dailyCreated -ge $dailyTarget) { break }

        $staffTarget = $rng.Next(2, 6)
        $staffCount = 0

        $shuffledSlots = $slotMinutes | Sort-Object { $rng.Next() }

        foreach ($slotStart in $shuffledSlots) {
            if ($staffCount -ge $staffTarget -or $dailyCreated -ge $dailyTarget) { break }

            $svc = $createdServices[$rng.Next($createdServices.Count)]
            $duration = $durationMap[$svc.id]
            $slotEnd = $slotStart + $duration

            if ($slotEnd -gt (19 * 60)) { continue }

            $dayKey = "$($staff.id)|$($day.ToString('yyyy-MM-dd'))"
            if (Test-Overlap -key $dayKey -startMin $slotStart -endMin $slotEnd) { continue }

            $client = $createdClients[$rng.Next($createdClients.Count)]

            if ($daysAhead -eq 0 -and $slotEnd -le $nowMinutes) {
                # Today, already in the past: mostly completed, a few no-shows
                $r = $rng.Next(10)
                if ($r -lt 8)     { $status = "COMPLETED" }
                elseif ($r -lt 9) { $status = "NO_SHOW" }
                else              { $status = "CANCELED" }
            } else {
                # Still upcoming: confirmed, with a small pending sliver
                $r = $rng.Next(10)
                if ($r -lt 9) { $status = "CONFIRMED" }
                else          { $status = "PENDING" }
            }

            $startH  = [math]::Floor($slotStart / 60)
            $startM  = $slotStart % 60
            $startDt = [DateTime]::new($day.Year, $day.Month, $day.Day, $startH, $startM, 0)
            $endDt   = $startDt.AddMinutes($duration)

            $body = @{
                clientId   = $client.id
                staffId    = $staff.id
                serviceIds = @($svc.id)
                locationId = $LocationId
                startTime  = ConvertTo-IsoUtc $startDt
                endTime    = ConvertTo-IsoUtc $endDt
                status     = $status
                source     = "admin"
                notes      = ""
            }

            $resp = Invoke-Api -Method POST -Path "/appointments" -Body $body -Token $Token
            if ($resp -and $resp.id) {
                # The create endpoint always sets status=PENDING regardless of what
                # we send, so patch the real status in as a follow-up call.
                if ($status -ne "PENDING") {
                    Invoke-Api -Method PATCH -Path "/appointments/$($resp.id)/status" -Body @{ status = $status } -Token $Token | Out-Null
                }
                Register-Slot -key $dayKey -startMin $slotStart -endMin $slotEnd
                $appointmentCount++
                $staffCount++
                $dailyCreated++
                Write-Host "  [$($day.ToString('dd.MM'))] $($staff.firstName) + $($client.firstName) | $($svc.name) $($startDt.ToString('HH:mm')) [$status]" -ForegroundColor DarkGray
            } else {
                $errorCount++
            }
        }
    }

    Write-Host "  $($day.ToString('dd.MM.yyyy')) ($($day.DayOfWeek)): $dailyCreated appointments" -ForegroundColor Yellow
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "  Seeding complete!" -ForegroundColor Green
Write-Host "  Appointments created : $appointmentCount" -ForegroundColor Green
if ($errorCount -gt 0) {
    Write-Host "  Errors               : $errorCount" -ForegroundColor Red
}
Write-Host "  Staff members        : $($createdStaff.Count)" -ForegroundColor Green
Write-Host "  Services             : $($createdServices.Count)" -ForegroundColor Green
Write-Host "  Clients              : $($createdClients.Count)" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Cyan
