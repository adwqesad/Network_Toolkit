@echo off
chcp 65001 >nul 2>&1
setlocal EnableDelayedExpansion

:: ======================================================
:: ADMIN ELEVATION
:: ======================================================
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process '%~f0' -Verb RunAs"
    exit
)

title Network ^& Hardware Toolkit v1.0
set "LOG=%~dp0logs.txt"
set "VER=1.0"

powershell -NoProfile -c "[console]::beep(880,120);[console]::beep(1100,120)" >nul 2>&1
echo [%DATE% %TIME%] === Session Started === >> "%LOG%"

:: ======================================================
:MENU
cls
color 0A
echo.
echo  ====================================================
echo   NETWORK ^& HARDWARE TOOLKIT  v%VER%
echo              
echo  ====================================================
echo.
echo    [1]  Network Tools
echo    [2]  Hardware Info ^& Drivers
echo    [3]  Router ^& IP Tools
echo    [4]  Advanced Tools
echo    [0]  Exit
echo.
echo  ====================================================
set "M="
set /p M="> Choice: "

if "%M%"=="1" goto :NET
if "%M%"=="2" goto :HW
if "%M%"=="3" goto :ROUTER
if "%M%"=="4" goto :ADV
if "%M%"=="0" (
    echo [%DATE% %TIME%] === Session Ended === >> "%LOG%"
    exit
)
goto :MENU

:: ======================================================
:NET
cls
echo.
echo  [ NETWORK TOOLS ]
echo  --------------------------------------------------
echo    [1] Full Network Reset
echo    [2] Show IP / Gateway / DNS
echo    [3] Change DNS
echo    [4] Restart Adapter
echo    [B] Back
echo.
set "N="
set /p N="> "
if /i "%N%"=="B" goto :MENU
if "%N%"=="1" goto :NET_RESET
if "%N%"=="2" goto :NET_IP
if "%N%"=="3" goto :NET_DNS
if "%N%"=="4" goto :NET_ADAPTER
goto :NET

:NET_RESET
echo [%DATE% %TIME%] Action: Full Reset >> "%LOG%"
echo Flushing DNS...
ipconfig /flushdns
echo Releasing IP...
ipconfig /release
echo Renewing IP...
ipconfig /renew
echo Resetting Winsock...
netsh winsock reset
echo Resetting IP stack...
netsh int ip reset
echo Clearing ARP...
arp -d *
echo Resetting Firewall...
netsh advfirewall reset
echo.
echo [OK] Done! Reboot recommended.
pause
goto :NET

:NET_IP
echo [%DATE% %TIME%] Action: Show IP >> "%LOG%"
echo.
ipconfig | findstr /i "IPv4 Default Gateway DNS Servers"
pause
goto :NET

:NET_DNS
cls
echo  [ DNS SETTINGS ]
echo.
ipconfig | findstr /i "adapter"
echo.
set "ADP="
set /p ADP="Adapter name (e.g. Ethernet, Wi-Fi): "
if "%ADP%"=="" goto :NET_DNS
echo.
echo  [1] Google DNS    8.8.8.8 / 8.8.4.4
echo  [2] Cloudflare    1.1.1.1 / 1.0.0.1
echo  [3] DHCP Auto
echo.
set "D="
set /p D="> "
if "%D%"=="1" (
    echo [%DATE% %TIME%] DNS: Google on %ADP% >> "%LOG%"
    netsh interface ipv4 set dns name="%ADP%" static 8.8.8.8 primary
    netsh interface ipv4 add dns name="%ADP%" addr=8.8.4.4 index=2
    echo [OK] Google DNS set.
)
if "%D%"=="2" (
    echo [%DATE% %TIME%] DNS: Cloudflare on %ADP% >> "%LOG%"
    netsh interface ipv4 set dns name="%ADP%" static 1.1.1.1 primary
    netsh interface ipv4 add dns name="%ADP%" addr=1.0.0.1 index=2
    echo [OK] Cloudflare DNS set.
)
if "%D%"=="3" (
    echo [%DATE% %TIME%] DNS: Auto on %ADP% >> "%LOG%"
    netsh interface ipv4 set dns name="%ADP%" source=dhcp
    echo [OK] DNS set to automatic.
)
pause
goto :NET

:NET_ADAPTER
cls
echo  [ RESTART ADAPTER ]
ipconfig | findstr /i "adapter"
echo.
set "AD2="
set /p AD2="Adapter name: "
if "%AD2%"=="" goto :NET
echo [%DATE% %TIME%] Restart adapter: %AD2% >> "%LOG%"
netsh interface set interface "%AD2%" disabled
timeout /t 3 /nobreak >nul
netsh interface set interface "%AD2%" enabled
echo [OK] Adapter restarted.
pause
goto :NET

:: ======================================================
:HW
cls
echo  [ HARDWARE INFO ^& DRIVERS ]
echo  ====================================================
echo.
echo    [1] CPU Info
echo    [2] GPU Info ^& Driver
echo    [3] Network Adapters ^& Drivers
echo    [4] BIOS Info
echo    [5] ALL Hardware - Full Report
echo    [B] Back
echo.
set "HO="
set /p HO="> "
if /i "%HO%"=="B" goto :MENU
if "%HO%"=="1" goto :HW_CPU
if "%HO%"=="2" goto :HW_GPU
if "%HO%"=="3" goto :HW_NET
if "%HO%"=="4" goto :HW_BIOS
if "%HO%"=="5" goto :HW_ALL
goto :HW

:: --- CPU ---
:HW_CPU
cls
echo  [ CPU INFORMATION ]
echo  --------------------------------------------------
echo [%DATE% %TIME%] HW: CPU Info >> "%LOG%"
powershell -NoProfile -Command ^
    "Get-CimInstance Win32_Processor | Select-Object @{N='Name';E={$_.Name}},@{N='Cores';E={$_.NumberOfCores}},@{N='Threads';E={$_.NumberOfLogicalProcessors}},@{N='MaxSpeed MHz';E={$_.MaxClockSpeed}},@{N='Socket';E={$_.SocketDesignation}},@{N='Manufacturer';E={$_.Manufacturer}} | Format-List"
pause
goto :HW

:: --- GPU ---
:HW_GPU
cls
echo  [ GPU INFORMATION ^& DRIVER ]
echo  --------------------------------------------------
echo [%DATE% %TIME%] HW: GPU Info >> "%LOG%"
powershell -NoProfile -Command ^
    "$gpu = Get-CimInstance Win32_VideoController;" ^
    "foreach ($g in $gpu) {" ^
    "  Write-Host '--- GPU: ' $g.Name ---' -ForegroundColor Yellow;" ^
    "  $drv = Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.DeviceName -like ('*' + ($g.Name -split ' ')[0] + '*') } | Select-Object -First 1;" ^
    "  [PSCustomObject]@{" ^
    "    Name            = $g.Name;" ^
    "    'Status'        = $g.Status;" ^
    "    'RAM (MB)'      = [math]::Round($g.AdapterRAM/1MB);" ^
    "    'Driver Ver'    = $g.DriverVersion;" ^
    "    'Driver Date'   = if($drv){ $drv.DriverDate } else { $g.DriverDate };" ^
    "    'Manufacturer'  = if($drv){ $drv.Manufacturer } else { $g.VideoProcessor };" ^
    "    'Hardware ID'   = if($drv){ $drv.HardwareID } else { 'N/A' };" ^
    "    'INF File'      = if($drv){ $drv.InfName } else { 'N/A' }" ^
    "  } | Format-List" ^
    "}"
echo.
echo    [1] Open driver download page automatically
echo    [B] Back
set "GPO="
set /p GPO="> "
if /i "%GPO%"=="B" goto :HW
if "%GPO%"=="1" (
    echo Detecting GPU manufacturer...
    powershell -NoProfile -Command ^
        "$g = (Get-CimInstance Win32_VideoController | Select-Object -First 1).Name;" ^
        "if ($g -match 'NVIDIA') { Start-Process 'https://www.nvidia.com/Download/index.aspx' }" ^
        "elseif ($g -match 'AMD|Radeon|ATI') { Start-Process 'https://www.amd.com/en/support' }" ^
        "elseif ($g -match 'Intel') { Start-Process 'https://www.intel.com/content/www/us/en/download-center/home.html' }" ^
        "else { Start-Process ('https://www.google.com/search?q=' + [uri]::EscapeDataString($g + ' driver download')) }"
    echo [OK] Browser opened.
    pause
)
goto :HW

:: --- NETWORK ADAPTERS ---
:HW_NET
cls
echo  [ NETWORK ADAPTERS ^& DRIVERS ]
echo  --------------------------------------------------
echo [%DATE% %TIME%] HW: Network Driver Info >> "%LOG%"
powershell -NoProfile -Command ^
    "$adapters = Get-CimInstance Win32_NetworkAdapter | Where-Object { $_.PhysicalAdapter -eq $true };" ^
    "foreach ($a in $adapters) {" ^
    "  $drv = Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.DeviceName -like ('*' + $a.ProductName.Split(' ')[0] + '*') -and $_.DeviceClass -eq 'NET' } | Select-Object -First 1;" ^
    "  Write-Host '--------------------------------------------' -ForegroundColor DarkGreen;" ^
    "  [PSCustomObject]@{" ^
    "    'Adapter Name'      = $a.Name;" ^
    "    'Description'       = $a.Description;" ^
    "    'Manufacturer'      = $a.Manufacturer;" ^
    "    'MAC Address'       = $a.MACAddress;" ^
    "    'Speed'             = if($a.Speed){ [string]([math]::Round($a.Speed/1MB)) + ' Mbps' } else { 'N/A' };" ^
    "    'Driver Version'    = if($drv){ $drv.DriverVersion } else { 'Not found' };" ^
    "    'Driver Date'       = if($drv){ $drv.DriverDate } else { 'N/A' };" ^
    "    'Hardware ID'       = if($drv){ $drv.HardwareID } else { 'N/A' };" ^
    "    'INF File'          = if($drv){ $drv.InfName } else { 'N/A' };" ^
    "    'Signer'            = if($drv){ $drv.Signer } else { 'N/A' }" ^
    "  } | Format-List" ^
    "}"
echo.
echo    [1] Find driver for my adapter (auto-detect manufacturer)
echo    [B] Back
set "NTO="
set /p NTO="> "
if /i "%NTO%"=="B" goto :HW
if "%NTO%"=="1" (
    echo Auto-detecting adapter manufacturer...
    powershell -NoProfile -Command ^
        "$a = Get-CimInstance Win32_NetworkAdapter | Where-Object { $_.PhysicalAdapter -eq $true } | Select-Object -First 1;" ^
        "$mfr = $a.Manufacturer;" ^
        "Write-Host 'Detected: ' $mfr;" ^
        "if ($mfr -match 'Realtek') { Start-Process 'https://www.realtek.com/en/downloads' }" ^
        "elseif ($mfr -match 'Intel') { Start-Process 'https://www.intel.com/content/www/us/en/download-center/home.html' }" ^
        "elseif ($mfr -match 'Broadcom') { Start-Process 'https://www.broadcom.com/support/download-search' }" ^
        "elseif ($mfr -match 'Qualcomm|Atheros') { Start-Process 'https://www.qualcomm.com/support' }" ^
        "elseif ($mfr -match 'Killer') { Start-Process 'https://www.intel.com/content/www/us/en/products/docs/wireless/killer-wireless.html' }" ^
        "else { Start-Process ('https://www.google.com/search?q=' + [uri]::EscapeDataString($mfr + ' driver download')) }"
    echo [OK] Browser opened with correct page.
    pause
)
goto :HW

:: --- BIOS ---
:HW_BIOS
cls
echo  [ BIOS INFORMATION ]
echo  --------------------------------------------------
echo [%DATE% %TIME%] HW: BIOS Info >> "%LOG%"
powershell -NoProfile -Command ^
    "Get-CimInstance Win32_BIOS | Select-Object @{N='Manufacturer';E={$_.Manufacturer}},@{N='Version';E={$_.Version}},@{N='SMBIOSVersion';E={$_.SMBIOSBIOSVersion}},@{N='Release Date';E={$_.ReleaseDate}},@{N='Serial';E={$_.SerialNumber}} | Format-List;" ^
    "Write-Host '--- Motherboard ---' -ForegroundColor Yellow;" ^
    "Get-CimInstance Win32_BaseBoard | Select-Object @{N='Board Maker';E={$_.Manufacturer}},@{N='Product';E={$_.Product}},@{N='Version';E={$_.Version}},@{N='Serial';E={$_.SerialNumber}} | Format-List"
pause
goto :HW

:: --- FULL REPORT ---
:HW_ALL
cls
echo  [ FULL HARDWARE REPORT ]
echo  --------------------------------------------------
echo [%DATE% %TIME%] HW: Full Report >> "%LOG%"
echo Gathering data, please wait...
echo.

echo  === CPU ===
powershell -NoProfile -Command "Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors,MaxClockSpeed | Format-List"

echo  === GPU ===
powershell -NoProfile -Command "Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,Status | Format-List"

echo  === RAM ===
powershell -NoProfile -Command "Get-CimInstance Win32_PhysicalMemory | Select-Object BankLabel,Capacity,Speed,Manufacturer | Format-Table -AutoSize"

echo  === BIOS ===
powershell -NoProfile -Command "Get-CimInstance Win32_BIOS | Select-Object Manufacturer,SMBIOSBIOSVersion,ReleaseDate | Format-List"

echo  === NETWORK ADAPTERS (Physical) ===
powershell -NoProfile -Command ^
    "$adapters = Get-CimInstance Win32_NetworkAdapter | Where-Object { $_.PhysicalAdapter -eq $true };" ^
    "foreach ($a in $adapters) {" ^
    "  $drv = Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.DeviceName -like ('*' + $a.ProductName.Split(' ')[0] + '*') -and $_.DeviceClass -eq 'NET' } | Select-Object -First 1;" ^
    "  [PSCustomObject]@{" ^
    "    Name         = $a.Name;" ^
    "    Manufacturer = $a.Manufacturer;" ^
    "    MAC          = $a.MACAddress;" ^
    "    'Drv Ver'    = if($drv){ $drv.DriverVersion } else { 'N/A' };" ^
    "    'Drv Date'   = if($drv){ $drv.DriverDate } else { 'N/A' };" ^
    "    'HW ID'      = if($drv){ $drv.HardwareID } else { 'N/A' }" ^
    "  } | Format-List" ^
    "}"

echo  === STORAGE ===
powershell -NoProfile -Command "Get-CimInstance Win32_DiskDrive | Select-Object Model,Size,Partitions,InterfaceType | Format-Table -AutoSize"

pause
goto :HW

:: ======================================================
:ROUTER
cls
echo.
echo  [ ROUTER ^& IP TOOLS ]
echo  --------------------------------------------------
echo    [1] External IP
echo    [2] Open Router Admin Page
echo    [3] Active Connections (netstat)
echo    [B] Back
echo.
set "RT="
set /p RT="> "
if /i "%RT%"=="B" goto :MENU

if "%RT%"=="1" (
    echo [%DATE% %TIME%] External IP >> "%LOG%"
    echo Fetching external IP...
    powershell -NoProfile -Command "try { (Invoke-RestMethod 'https://api.ipify.org') } catch { 'Error - check internet connection' }"
    echo.
    pause
    goto :ROUTER
)
if "%RT%"=="2" (
    echo [%DATE% %TIME%] Open Router >> "%LOG%"
    set "GW="
    for /f "tokens=3" %%i in ('ipconfig ^| findstr /i "Default Gateway" ^| findstr "[1-9]"') do set "GW=%%i"
    if not "!GW!"=="" (
        echo Gateway: !GW!
        start "" "http://!GW!"
    ) else (
        echo Could not detect gateway.
    )
    pause
    goto :ROUTER
)
if "%RT%"=="3" (
    echo [%DATE% %TIME%] Netstat >> "%LOG%"
    netstat -ano
    pause
    goto :ROUTER
)
goto :ROUTER

:: ======================================================
:ADV
cls
echo.
echo  [ ADVANCED TOOLS ]
echo  --------------------------------------------------
echo    [1] Firewall Status
echo    [2] DHCP Reset (Release + Renew)
echo    [3] MTU Check
echo    [4] Netstat (all connections)
echo    [B] Back
echo.
set "AT="
set /p AT="> "
if /i "%AT%"=="B" goto :MENU
if "%AT%"=="1" (
    echo [%DATE% %TIME%] Firewall check >> "%LOG%"
    netsh advfirewall show allprofiles
    pause
    goto :ADV
)
if "%AT%"=="2" (
    echo [%DATE% %TIME%] DHCP Reset >> "%LOG%"
    ipconfig /release
    timeout /t 3 /nobreak >nul
    ipconfig /renew
    echo [OK] Done.
    pause
    goto :ADV
)
if "%AT%"=="3" (
    echo [%DATE% %TIME%] MTU Check >> "%LOG%"
    netsh interface ipv4 show subinterfaces
    pause
    goto :ADV
)
if "%AT%"=="4" (
    echo [%DATE% %TIME%] Netstat all >> "%LOG%"
    netstat -ano
    pause
    goto :ADV
)
goto :ADV
