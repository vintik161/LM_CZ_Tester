Clear-Host
Write-Host "=== Тестер локального модуля Честный Знак ===" -ForegroundColor Cyan
Write-Host ""

# Ввод параметров
$ip = Read-Host "IP адрес модуля [localhost]"
if ([string]::IsNullOrWhiteSpace($ip)) { $ip = "localhost" }

$login = Read-Host "Логин [admin]"
if ([string]::IsNullOrWhiteSpace($login)) { $login = "admin" }

$password = Read-Host "Пароль [admin]"
if ([string]::IsNullOrWhiteSpace($password)) { $password = "admin" }

$token = Read-Host "Токен ККТ"

$baseUrl = "http://$ip`:5995"

# Base64 авторизация
$pair = "$login`:$password"
$encoded = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair))

$headers = @{
    Authorization = "Basic $encoded"
    "Content-Type" = "application/json"
}

function Test-ConnectionModule {

    Write-Host ""
    Write-Host "Проверка доступности модуля..." -ForegroundColor Yellow

    try {
        $status = Invoke-RestMethod -Uri "$baseUrl/api/v1/status" -Headers $headers -Method GET -TimeoutSec 5

        Write-Host ""
        Write-Host "Подключение к локальному модулю выполнено успешно" -ForegroundColor Green
        Write-Host "Версия: $($status.version)"
        Write-Host "Статус: $($status.status)"
        return $true
    }
    catch {
        Write-Host ""
        Write-Host "Ошибка подключения к локальному модулю!" -ForegroundColor Red
        return $false
    }
}

function Get-Status {

    try {

        $r = Invoke-RestMethod -Uri "$baseUrl/api/v1/status" -Headers $headers -Method GET

        Clear-Host
        Write-Host "=== Статус локального модуля Честный Знак ===" -ForegroundColor Cyan
        Write-Host ""

        # цвет статуса
        $statusColor = "White"
        if ($r.status -eq "ready") { $statusColor = "Green" }
        if ($r.status -eq "initialization") { $statusColor = "Yellow" }
        if ($r.status -eq "error") { $statusColor = "Red" }

        Write-Host "Версия модуля:        " -NoNewline
        Write-Host $r.version

        Write-Host "Статус:               " -NoNewline
        Write-Host $r.status -ForegroundColor $statusColor

        Write-Host "Режим работы:         $($r.operationMode)"
        Write-Host "Сервис ЧЗ:            $($r.serviceUrl)"
        Write-Host "ИНН:                  $($r.inn)"
        Write-Host "Инстанс:              $($r.inst)"

        Write-Host ""

        $syncTime = [DateTimeOffset]::FromUnixTimeMilliseconds($r.lastSync).DateTime
        $updateTime = [DateTimeOffset]::FromUnixTimeMilliseconds($r.lastUpdate).DateTime

        Write-Host "Последняя синхронизация: $syncTime"
        Write-Host "Последнее обновление:    $updateTime"

        Write-Host ""
        Write-Host "=== Состояние репликации ===" -ForegroundColor Cyan

        $gtinServer = $r.replicationStatus.blocked_gtin.serverDocCount
        $gtinLocal = $r.replicationStatus.blocked_gtin.localDocCount

        $cisServer = $r.replicationStatus.blocked_cis.serverDocCount
        $cisLocal = $r.replicationStatus.blocked_cis.localDocCount

        Write-Host ""
        Write-Host "GTIN база:"
        Write-Host "  Сервер: $gtinServer"
        Write-Host "  Локально: $gtinLocal"

        if ($gtinServer -eq $gtinLocal) {
            Write-Host "  Синхронизация: OK" -ForegroundColor Green
        }
        else {
            Write-Host "  Синхронизация: НЕ СОВПАДАЕТ" -ForegroundColor Red
        }

        Write-Host ""

        Write-Host "CIS база:"
        Write-Host "  Сервер: $cisServer"
        Write-Host "  Локально: $cisLocal"

        if ($cisServer -eq $cisLocal) {
            Write-Host "  Синхронизация: OK" -ForegroundColor Green
        }
        else {
            Write-Host "  Синхронизация: НЕ СОВПАДАЕТ" -ForegroundColor Red
        }

        Write-Host ""

    }
    catch {

        Write-Host ""
        Write-Host "Ошибка получения статуса!" -ForegroundColor Red
    }
}

function Init-Module {

    $body = @{
        token = $token
    } | ConvertTo-Json

    try {
        Invoke-RestMethod -Uri "$baseUrl/api/v1/init" -Method POST -Headers $headers -Body $body
        Write-Host "Инициализация отправлена" -ForegroundColor Green
    }
    catch {
        Write-Host "Ошибка инициализации!" -ForegroundColor Red
    }
}

function Configure-Groups {

    $group = Read-Host "Введите код товарной группы"

    $body = @{
        productsGroupSettings = @{
            $group = "90"
        }
    } | ConvertTo-Json -Depth 5

    try {
        Invoke-RestMethod -Uri "$baseUrl/api/v1/groups" -Method POST -Headers $headers -Body $body
        Write-Host "Группа добавлена" -ForegroundColor Green
    }
    catch {
        Write-Host "Ошибка настройки группы!" -ForegroundColor Red
    }
}

function Check-CIS {

    $code = Read-Host "Введите DataMatrix код"

    $body = @{
        cis = $code
    } | ConvertTo-Json

    try {
        $result = Invoke-RestMethod -Uri "$baseUrl/api/v1/cis/check" -Method POST -Headers $headers -Body $body
        Write-Host ""
        Write-Host "Результат проверки:" -ForegroundColor Cyan
        $result | ConvertTo-Json -Depth 5
    }
    catch {
        Write-Host "Ошибка проверки!" -ForegroundColor Red
    }
}

function Test-Port {

    Write-Host ""
    Test-NetConnection $ip -Port 5995
}

function Show-SystemInfo {

    Write-Host ""
    Write-Host "Системная информация" -ForegroundColor Cyan
    Write-Host "IP: $ip"
    Write-Host "Порт: 5995"
    Write-Host "Логин: $login"
    Write-Host "URL: $baseUrl"
}

# Проверка соединения
$connected = Test-ConnectionModule
if (-not $connected) {
    Pause
    exit
}

# Меню
while ($true) {

    Write-Host ""
    Write-Host "---------------------------------" -ForegroundColor DarkGray
    Write-Host "1 - Проверить статус модуля"
    Write-Host "2 - Инициализировать модуль"
    Write-Host "3 - Настроить товарные группы"
    Write-Host "4 - Проверить код маркировки"
    Write-Host "5 - Проверить порт"
    Write-Host "6 - Показать системную информацию"
    Write-Host "0 - Выход"
    Write-Host "---------------------------------"

    $choice = Read-Host "Выберите действие"

    switch ($choice) {

        "1" { Get-Status }

        "2" { Init-Module }

        "3" { Configure-Groups }

        "4" { Check-CIS }

        "5" { Test-Port }

        "6" { Show-SystemInfo }

        "0" { break }

        default { Write-Host "Неизвестная команда" -ForegroundColor Yellow }
    }
}