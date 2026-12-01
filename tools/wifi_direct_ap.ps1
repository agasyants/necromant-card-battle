[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = "Necromant Card Battle - Wi-Fi Direct (Без интернета)"

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "  ЛОКАЛЬНАЯ ТОЧКА ДОСТУПА WI-FI DIRECT (БЕЗ ИНТЕРНЕТА И РОУТЕРА)  " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host ""

$ssid = "NecromantBattle"
$passText = "12345678"

try {
    [Windows.Devices.WiFiDirect.WiFiDirectAdvertisementPublisher, Windows.Devices.WiFiDirect, ContentType=WindowsRuntime] | Out-Null
    $pub = New-Object Windows.Devices.WiFiDirect.WiFiDirectAdvertisementPublisher
    $pub.Advertisement.IsAutonomousGroupOwnerEnabled = $true
    $pub.Advertisement.LegacySettings.IsEnabled = $true
    $pub.Advertisement.LegacySettings.Ssid = $ssid

    $pass = New-Object Windows.Security.Credentials.PasswordCredential
    $pass.Password = $passText
    $pub.Advertisement.LegacySettings.Passphrase = $pass

    $pub.Start()
    Start-Sleep -Milliseconds 1200

    Write-Host "Статус точки доступа: $($pub.Status)" -ForegroundColor Green
    if ($pub.Status -ne "Started") {
        Write-Host ""
        Write-Host "[ОШИБКА] Не удалось запустить Wi-Fi Direct." -ForegroundColor Red
        Write-Host "Проверьте, что Wi-Fi адаптер на ноутбуке ВКЛЮЧЕН (даже без сети)." -ForegroundColor Yellow
        Read-Host "Нажмите Enter для выхода"
        exit 1
    }

    Write-Host ""
    Write-Host "  Имя сети (SSID):  $ssid" -ForegroundColor Yellow
    Write-Host "  Пароль Wi-Fi:     $passText" -ForegroundColor Yellow
    Write-Host ""

    $ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object {
        $_.IPAddress -like "192.168.137.*"
    }
    if ($ips) {
        foreach ($ip in $ips) {
            Write-Host "  IP вашего ноутбука (Хоста): $($ip.IPAddress)" -ForegroundColor Green
        }
    } else {
        Write-Host "  Обычный IP для Хоста: 192.168.137.1 (нажмите 'Обновить IP' в игре)" -ForegroundColor Cyan
    }

    Write-Host ""
    Write-Host "ИНСТРУКЦИЯ:" -ForegroundColor White
    Write-Host "1. НЕ ЗАКРЫВАЙТЕ это окно, пока играете!" -ForegroundColor White
    Write-Host "2. На втором ноутбуке подключитесь к Wi-Fi '$ssid' (пароль: $passText)." -ForegroundColor White
    Write-Host "3. На этом ноутбуке в игре нажмите 'Создать лобби (Хост)'." -ForegroundColor White
    Write-Host "4. На втором ноутбуке игра появится в Автопоиске (или введите IP 192.168.137.1)." -ForegroundColor White
    Write-Host ""
    Write-Host "Нажмите [Enter] или закройте окно, чтобы выключить точку доступа..." -ForegroundColor DarkGray
    [void](Read-Host)
    $pub.Stop()
} catch {
    Write-Host "[ОШИБКА] $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Убедитесь, что Wi-Fi включён и используется Windows 10/11." -ForegroundColor Yellow
    Read-Host "Нажмите Enter для выхода"
    exit 1
}
