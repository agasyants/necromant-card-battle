param(
    [string]$GodotExe = ""
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = "Necromant Card Battle - Настройка Брандмауэра"

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Запрос прав администратора для открытия портов в Брандмауэре Windows..." -ForegroundColor Yellow
    $argList = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    if ($GodotExe -ne "") {
        $argList += " -GodotExe `"$GodotExe`""
    }
    Start-Process powershell.exe -ArgumentList $argList -Verb RunAs
    exit
}

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "  ОТКРЫТИЕ ПОРТОВ В БРАНДМАУЭРЕ WINDOWS ДЛЯ NECROMANT CARD BATTLE " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host ""

$rules = @(
    @{ Name = "NecromantBattle UDP In";  Dir = "in";  Proto = "UDP"; Ports = "7777,7778" },
    @{ Name = "NecromantBattle UDP Out"; Dir = "out"; Proto = "UDP"; Ports = "7777,7778" },
    @{ Name = "NecromantBattle TCP In";  Dir = "in";  Proto = "TCP"; Ports = "7777,7778" },
    @{ Name = "NecromantBattle TCP Out"; Dir = "out"; Proto = "TCP"; Ports = "7777,7778" }
)

foreach ($r in $rules) {
    netsh advfirewall firewall delete rule name="$($r.Name)" | Out-Null
    netsh advfirewall firewall add rule name="$($r.Name)" dir=$($r.Dir) action=allow protocol=$($r.Proto) localport=$($r.Ports) profile=any | Out-Null
    Write-Host "[OK] Правило добавлено: $($r.Name) ($($r.Proto) $($r.Ports), все сети)" -ForegroundColor Green
}

$exeCandidates = @()
if ($GodotExe -ne "" -and (Test-Path $GodotExe)) {
    $exeCandidates += $GodotExe
}
$defaultGodot = "C:\Projects\Godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if ((Test-Path $defaultGodot) -and ($exeCandidates -notcontains $defaultGodot)) {
    $exeCandidates += $defaultGodot
}

foreach ($exe in $exeCandidates) {
    # Удаляем возможные автоматически созданные блокирующие правила для Godot
    Get-NetFirewallApplicationFilter -Program $exe -ErrorAction SilentlyContinue | ForEach-Object {
        $rule = Get-NetFirewallRule -AssociatedNetFirewallApplicationFilter $_ -ErrorAction SilentlyContinue
        if ($rule -and $rule.Action -eq "Block") {
            Remove-NetFirewallRule -Name $rule.Name -ErrorAction SilentlyContinue
            Write-Host "[!] Удалена старая блокировка для: $exe" -ForegroundColor Yellow
        }
    }
    netsh advfirewall firewall delete rule name="NecromantBattle Godot Engine" | Out-Null
    netsh advfirewall firewall add rule name="NecromantBattle Godot Engine" dir=in action=allow program="$exe" profile=any | Out-Null
    Write-Host "[OK] Программа разрешена во всех сетях: $exe" -ForegroundColor Green
}

Write-Host ""
Write-Host "Текущие активные IPv4 адреса этого ноутбука:" -ForegroundColor Yellow
Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object {
    $_.IPAddress -ne "127.0.0.1"
} | ForEach-Object {
    Write-Host "  - $($_.IPAddress)  [$($_.InterfaceAlias)]" -ForegroundColor White
}

Write-Host ""
Write-Host "Готово! Теперь оба ноутбука должны видеть друг друга." -ForegroundColor Cyan
Read-Host "Нажмите Enter для закрытия"
