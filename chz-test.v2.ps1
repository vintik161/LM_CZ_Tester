# ============================================================
# Тестер локального модуля Честный Знак
# Версия для ЛМ ЧЗ 2.x / API v2
# ============================================================

Clear-Host

Write-Host "==================================================" -ForegroundColor DarkGray
Write-Host "      Тестер локального модуля Честный Знак" -ForegroundColor Cyan
Write-Host "                    API v2" -ForegroundColor DarkCyan
Write-Host "==================================================" -ForegroundColor DarkGray
Write-Host ""


# ============================================================
# Ввод параметров подключения
# ============================================================

$ip = Read-Host "IP адрес модуля [localhost]"

if ([string]::IsNullOrWhiteSpace($ip)) {
    $ip = "localhost"
}


$login = Read-Host "Логин [admin]"

if ([string]::IsNullOrWhiteSpace($login)) {
    $login = "admin"
}


$password = Read-Host "Пароль [admin]"

if ([string]::IsNullOrWhiteSpace($password)) {
    $password = "admin"
}


$fn = Read-Host "Номер ФН"

if ([string]::IsNullOrWhiteSpace($fn)) {

    Write-Host ""
    Write-Host "Номер ФН не указан." -ForegroundColor Red
    Pause
    exit
}


$token = Read-Host "Токен ККТ"

if ([string]::IsNullOrWhiteSpace($token)) {

    Write-Host ""
    Write-Host "Токен ККТ не указан." -ForegroundColor Red
    Pause
    exit
}


# ============================================================
# Параметры подключения
# ============================================================

$baseUrl = "http://$ip`:5995"


# ============================================================
# Basic Authentication
# ============================================================

$pair = "$login`:$password"

$encoded = [Convert]::ToBase64String(
    [Text.Encoding]::ASCII.GetBytes($pair)
)


# ============================================================
# HTTP заголовки
# ============================================================

$headers = @{
    Authorization = "Basic $encoded"
    "Content-Type" = "application/json"
    Accept = "application/json"
    "X-ClientId" = $fn
}


# ============================================================
# Функция получения текста ошибки HTTP
# ============================================================

function Get-HttpErrorBody {

    param (
        [Parameter(Mandatory = $true)]
        $Exception
    )

    try {

        if ($null -eq $Exception.Response) {
            return $null
        }

        $stream = $Exception.Response.GetResponseStream()

        if ($null -eq $stream) {
            return $null
        }

        $reader = New-Object System.IO.StreamReader($stream)

        $body = $reader.ReadToEnd()

        $reader.Close()
        $stream.Close()

        return $body
    }
    catch {

        return $null
    }
}


# ============================================================
# Функция вывода HTTP ошибки
# ============================================================

function Show-HttpError {

    param (
        [Parameter(Mandatory = $true)]
        $Exception
    )

    Write-Host ""
    Write-Host "Ошибка HTTP-запроса!" -ForegroundColor Red
    Write-Host ""

    # HTTP код
    if ($null -ne $Exception.Response) {

        try {

            $httpCode = $Exception.Response.StatusCode.value__

            Write-Host "HTTP код: " -NoNewline
            Write-Host $httpCode -ForegroundColor Red
        }
        catch {
        }
    }


    # Сообщение PowerShell
    if ($Exception.Message) {

        Write-Host "Сообщение: " -NoNewline
        Write-Host $Exception.Message
    }


    # Тело ответа
    $errorBody = Get-HttpErrorBody -Exception $Exception

    if (-not [string]::IsNullOrWhiteSpace($errorBody)) {

        Write-Host ""
        Write-Host "Ответ локального модуля:" -ForegroundColor Yellow
        Write-Host ""

        # Попытка красиво вывести JSON
        try {

            $json = $errorBody | ConvertFrom-Json

            $json | Format-List
        }
        catch {

            Write-Host $errorBody
        }
    }

    Write-Host ""
}


# ============================================================
# Проверка доступности локального модуля
# ============================================================

function Test-ConnectionModule {

    Write-Host ""
    Write-Host "Проверка доступности локального модуля..." -ForegroundColor Yellow
    Write-Host ""

    try {

        $status = Invoke-RestMethod `
            -Uri "$baseUrl/api/v2/status" `
            -Headers $headers `
            -Method GET `
            -TimeoutSec 5


        Write-Host "Подключение к локальному модулю выполнено успешно" `
            -ForegroundColor Green

        Write-Host ""
        Write-Host "Версия: " -NoNewline
        Write-Host $status.version -ForegroundColor Cyan

        Write-Host "Статус: " -NoNewline

        switch ($status.status) {

            "ready" {
                Write-Host $status.status -ForegroundColor Green
            }

            "not_configured" {
                Write-Host $status.status -ForegroundColor Yellow
            }

            "initialization" {
                Write-Host $status.status -ForegroundColor Yellow
            }

            "sync_error" {
                Write-Host $status.status -ForegroundColor Red
            }

            default {
                Write-Host $status.status
            }
        }

        return $true
    }
    catch {

        Write-Host ""
        Write-Host "Не удалось подключиться к локальному модулю!" `
            -ForegroundColor Red

        Show-HttpError -Exception $_.Exception

        return $false
    }
}


# ============================================================
# Получение статуса модуля
# ============================================================

function Get-Status {

    try {

        $r = Invoke-RestMethod `
            -Uri "$baseUrl/api/v2/status" `
            -Headers $headers `
            -Method GET `
            -TimeoutSec 5


        Clear-Host


        Write-Host "==================================================" `
            -ForegroundColor DarkGray

        Write-Host "       Статус локального модуля Честный Знак" `
            -ForegroundColor Cyan

        Write-Host "==================================================" `
            -ForegroundColor DarkGray

        Write-Host ""


        # ----------------------------------------------------
        # Версия
        # ----------------------------------------------------

        Write-Host "Версия модуля:        " -NoNewline
        Write-Host $r.version


        # ----------------------------------------------------
        # Статус
        # ----------------------------------------------------

        Write-Host "Статус:               " -NoNewline

        switch ($r.status) {

            "ready" {
                Write-Host $r.status -ForegroundColor Green
            }

            "not_configured" {
                Write-Host $r.status `
                    -ForegroundColor Yellow

                Write-Host ""
                Write-Host "Модуль установлен, но ещё не инициализирован." `
                    -ForegroundColor Yellow
            }

            "initialization" {
                Write-Host $r.status `
                    -ForegroundColor Yellow
            }

            "sync_error" {
                Write-Host $r.status `
                    -ForegroundColor Red
            }

            default {
                Write-Host $r.status
            }
        }


        Write-Host ""


        # ----------------------------------------------------
        # Основная информация
        # ----------------------------------------------------

        Write-Host "Режим работы:         $($r.operationMode)"
        Write-Host "Наименование:         $($r.name)"
        Write-Host "Сервис ЧЗ:            $($r.serviceUrl)"


        if ($r.inn) {
            Write-Host "ИНН:                  $($r.inn)"
        }
        else {
            Write-Host "ИНН:                  —"
        }


        if ($r.inst) {
            Write-Host "Инстанс:              $($r.inst)"
        }
        else {
            Write-Host "Инстанс:              —"
        }


        Write-Host ""


        # ----------------------------------------------------
        # Синхронизация
        # ----------------------------------------------------

        Write-Host "=== Синхронизация ===" -ForegroundColor Cyan
        Write-Host ""


        if ($r.lastSync -and ([Int64]$r.lastSync -gt 0)) {

            $syncTime = [DateTimeOffset]::FromUnixTimeMilliseconds(
                [Int64]$r.lastSync
            ).ToLocalTime()

            Write-Host "Последняя синхронизация: $syncTime"
        }
        else {

            Write-Host "Последняя синхронизация: —"
        }


        if ($r.lastUpdate -and ([Int64]$r.lastUpdate -gt 0)) {

            $updateTime = [DateTimeOffset]::FromUnixTimeMilliseconds(
                [Int64]$r.lastUpdate
            ).ToLocalTime()

            Write-Host "Последнее обновление:    $updateTime"
        }
        else {

            Write-Host "Последнее обновление:    —"
        }


        Write-Host ""


        # ----------------------------------------------------
        # Состояние базы данных
        # ----------------------------------------------------

        Write-Host "=== Состояние базы данных ===" `
            -ForegroundColor Cyan

        Write-Host ""


        if ($null -eq $r.dbState -or
            [string]::IsNullOrWhiteSpace([string]$r.dbState)) {

            if ($r.status -eq "not_configured") {

                Write-Host "База данных не инициализирована." `
                    -ForegroundColor Yellow
            }
            else {

                Write-Host "Информация о базе данных отсутствует."
            }
        }
        else {

            $r.dbState | Format-List
        }


        Write-Host ""


        # ----------------------------------------------------
        # Прочие параметры
        # ----------------------------------------------------

        Write-Host "=== Дополнительная информация ===" `
            -ForegroundColor Cyan

        Write-Host ""

        Write-Host "isGreyGtin:           $($r.isGreyGtin)"

        Write-Host ""

    }
    catch {

        Write-Host ""
        Write-Host "Ошибка получения статуса!" `
            -ForegroundColor Red

        Show-HttpError -Exception $_.Exception
    }
}


# ============================================================
# Инициализация модуля
# ============================================================

function Init-Module {

    Clear-Host

    Write-Host "==================================================" `
        -ForegroundColor DarkGray

    Write-Host "          Инициализация локального модуля" `
        -ForegroundColor Cyan

    Write-Host "==================================================" `
        -ForegroundColor DarkGray

    Write-Host ""


    Write-Host "Номер ФН: " -NoNewline
    Write-Host $fn

    Write-Host "URL:      " -NoNewline
    Write-Host "$baseUrl/api/v2/init"

    Write-Host ""


    Write-Host "Отправка запроса на инициализацию..." `
        -ForegroundColor Yellow

    Write-Host ""
    Write-Host "Внимание: инициализация может занять некоторое время," `
        -ForegroundColor Yellow

    Write-Host "так как модуль должен загрузить необходимые данные." `
        -ForegroundColor Yellow

    Write-Host ""


    # --------------------------------------------------------
    # Тело запроса
    # --------------------------------------------------------

    $body = @{
        token = $token
    } | ConvertTo-Json


    try {

        $result = Invoke-RestMethod `
            -Uri "$baseUrl/api/v2/init" `
            -Method POST `
            -Headers $headers `
            -Body $body `
            -TimeoutSec 60


        Write-Host ""
        Write-Host "==================================================" `
            -ForegroundColor DarkGray

        Write-Host "Инициализация выполнена успешно!" `
            -ForegroundColor Green

        Write-Host "==================================================" `
            -ForegroundColor DarkGray

        Write-Host ""


        if ($null -ne $result) {

            Write-Host "Ответ локального модуля:" `
                -ForegroundColor Cyan

            Write-Host ""

            $result | Format-List
        }


        Write-Host ""
        Write-Host "Проверяем новый статус модуля..." `
            -ForegroundColor Yellow

        Start-Sleep -Seconds 2

        Get-Status
    }
    catch {

        Write-Host ""

        Write-Host "==================================================" `
            -ForegroundColor DarkGray

        Write-Host "Ошибка инициализации!" `
            -ForegroundColor Red

        Write-Host "==================================================" `
            -ForegroundColor DarkGray

        Show-HttpError -Exception $_.Exception
    }
}


# ============================================================
# Проверка TCP порта
# ============================================================

function Test-Port {

    Write-Host ""
    Write-Host "=== Проверка TCP порта ===" `
        -ForegroundColor Cyan

    Write-Host ""

    Write-Host "Адрес: $ip"
    Write-Host "Порт:  5995"
    Write-Host ""

    $result = Test-NetConnection `
        -ComputerName $ip `
        -Port 5995 `
        -WarningAction SilentlyContinue


    if ($result.TcpTestSucceeded) {

        Write-Host "TCP порт 5995 доступен." `
            -ForegroundColor Green
    }
    else {

        Write-Host "TCP порт 5995 недоступен!" `
            -ForegroundColor Red
    }

    Write-Host ""
}


# ============================================================
# Проверка API v2
# ============================================================

function Test-Api {

    Write-Host ""
    Write-Host "=== Проверка API ===" `
        -ForegroundColor Cyan

    Write-Host ""

    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()


    try {

        $result = Invoke-RestMethod `
            -Uri "$baseUrl/api/v2/status" `
            -Headers $headers `
            -Method GET `
            -TimeoutSec 5


        $stopwatch.Stop()


        Write-Host "API v2: " -NoNewline
        Write-Host "доступен" -ForegroundColor Green

        Write-Host "Время ответа: $($stopwatch.ElapsedMilliseconds) мс"

        Write-Host "Версия ЛМ: $($result.version)"

        Write-Host "Статус: " -NoNewline


        switch ($result.status) {

            "ready" {
                Write-Host $result.status `
                    -ForegroundColor Green
            }

            "not_configured" {
                Write-Host $result.status `
                    -ForegroundColor Yellow
            }

            "initialization" {
                Write-Host $result.status `
                    -ForegroundColor Yellow
            }

            "sync_error" {
                Write-Host $result.status `
                    -ForegroundColor Red
            }

            default {
                Write-Host $result.status
            }
        }

    }
    catch {

        $stopwatch.Stop()

        Write-Host "API v2: " -NoNewline
        Write-Host "ошибка" -ForegroundColor Red

        Write-Host "Время ответа: $($stopwatch.ElapsedMilliseconds) мс"

        Show-HttpError -Exception $_.Exception
    }

    Write-Host ""
}


# ============================================================
# Системная информация
# ============================================================

function Show-SystemInfo {

    Clear-Host

    Write-Host "==================================================" `
        -ForegroundColor DarkGray

    Write-Host "             Информация подключения" `
        -ForegroundColor Cyan

    Write-Host "==================================================" `
        -ForegroundColor DarkGray

    Write-Host ""

    Write-Host "IP адрес:       $ip"
    Write-Host "Порт:           5995"
    Write-Host "URL:            $baseUrl"
    Write-Host "API:            v2"
    Write-Host ""

    Write-Host "Логин:          $login"
    Write-Host "Номер ФН:       $fn"
    Write-Host ""

    Write-Host "Токен ККТ:      указан"
    Write-Host ""

    Write-Host "Заголовок:"
    Write-Host "X-ClientId:     $fn"

    Write-Host ""
}


# ============================================================
# Полная диагностика
# ============================================================

function Full-Diagnostic {

    Clear-Host

    Write-Host "==================================================" `
        -ForegroundColor DarkGray

    Write-Host "             Полная диагностика ЛМ ЧЗ" `
        -ForegroundColor Cyan

    Write-Host "==================================================" `
        -ForegroundColor DarkGray

    Write-Host ""

    # --------------------------------------------------------
    # TCP
    # --------------------------------------------------------

    Write-Host "[1/3] Проверка TCP порта..." `
        -ForegroundColor Yellow

    $tcp = Test-NetConnection `
        -ComputerName $ip `
        -Port 5995 `
        -WarningAction SilentlyContinue


    if ($tcp.TcpTestSucceeded) {

        Write-Host "      OK - порт 5995 доступен" `
            -ForegroundColor Green
    }
    else {

        Write-Host "      ОШИБКА - порт 5995 недоступен" `
            -ForegroundColor Red

        Write-Host ""
        return
    }


    Write-Host ""


    # --------------------------------------------------------
    # API
    # --------------------------------------------------------

    Write-Host "[2/3] Проверка API v2..." `
        -ForegroundColor Yellow


    try {

        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()

        $status = Invoke-RestMethod `
            -Uri "$baseUrl/api/v2/status" `
            -Headers $headers `
            -Method GET `
            -TimeoutSec 5

        $stopwatch.Stop()


        Write-Host "      OK - API доступен" `
            -ForegroundColor Green

        Write-Host "      Время ответа: $($stopwatch.ElapsedMilliseconds) мс"
        Write-Host "      Версия: $($status.version)"
        Write-Host "      Статус: $($status.status)"
    }
    catch {

        Write-Host "      ОШИБКА - API недоступен" `
            -ForegroundColor Red

        Show-HttpError -Exception $_.Exception

        return
    }


    Write-Host ""


    # --------------------------------------------------------
    # Проверка основных параметров
    # --------------------------------------------------------

    Write-Host "[3/3] Проверка состояния модуля..." `
        -ForegroundColor Yellow

    Write-Host ""


    switch ($status.status) {

        "ready" {

            Write-Host "      Модуль готов к работе." `
                -ForegroundColor Green
        }

        "not_configured" {

            Write-Host "      Модуль ещё не инициализирован." `
                -ForegroundColor Yellow

            Write-Host ""
            Write-Host "      Необходимо выполнить инициализацию."
        }

        "initialization" {

            Write-Host "      Выполняется инициализация." `
                -ForegroundColor Yellow
        }

        "sync_error" {

            Write-Host "      Ошибка синхронизации базы данных." `
                -ForegroundColor Red
        }

        default {

            Write-Host "      Текущий статус: $($status.status)"
        }
    }


    Write-Host ""

    Write-Host "==================================================" `
        -ForegroundColor DarkGray

    Write-Host "Диагностика завершена." `
        -ForegroundColor Cyan

    Write-Host "==================================================" `
        -ForegroundColor DarkGray

    Write-Host ""
}


# ============================================================
# Первичная проверка соединения
# ============================================================

$connected = Test-ConnectionModule


if (-not $connected) {

    Write-Host ""
    Write-Host "Невозможно продолжить работу." `
        -ForegroundColor Red

    Write-Host ""
    Pause
    exit
}


# ============================================================
# Главное меню
# ============================================================

while ($true) {

    Write-Host ""
    Write-Host "--------------------------------------------------" `
        -ForegroundColor DarkGray

    Write-Host "1 - Проверить статус модуля"
    Write-Host "2 - Инициализировать модуль"
    Write-Host "3 - Проверить порт"
    Write-Host "4 - Проверить API v2"
    Write-Host "5 - Показать системную информацию"
    Write-Host "6 - Полная диагностика"
    Write-Host "0 - Выход"

    Write-Host "--------------------------------------------------" `
        -ForegroundColor DarkGray

    $choice = Read-Host "Выберите действие"


    switch ($choice) {

        "1" {
            Get-Status
        }

        "2" {
            Init-Module
        }

        "3" {
            Test-Port
        }

        "4" {
            Test-Api
        }

        "5" {
            Show-SystemInfo
        }

        "6" {
            Full-Diagnostic
        }

        "0" {
            Clear-Host
            Write-Host "Работа завершена." -ForegroundColor Cyan
            break
        }

        default {
            Write-Host ""
            Write-Host "Неизвестная команда." `
                -ForegroundColor Yellow
        }
    }
}