@echo off
title PC Info Report
set "TB_HERE=%~dp0"
set "TB_BAT=%~f0"
set "TB_ARG=%~1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex ((Get-Content -LiteralPath $env:TB_BAT -Raw) -split ('#'+'PS_START'))[1]"
exit /b

#PS_START
$ErrorActionPreference = 'SilentlyContinue'

function Get-OutDir {
    $d = $env:TB_HERE
    try {
        $t = Join-Path $d ('.w' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType File -Path $t -ErrorAction Stop | Out-Null
        Remove-Item -LiteralPath $t -Force
        return $d
    } catch {
        return [Environment]::GetFolderPath('Desktop')
    }
}

Clear-Host
Write-Host '=========================================='
Write-Host '            PC INFO REPORT'
Write-Host '=========================================='
Write-Host ''
Write-Host 'Collecting information, please wait...'

$cs   = Get-CimInstance Win32_ComputerSystem
$os   = Get-CimInstance Win32_OperatingSystem
$bios = Get-CimInstance Win32_BIOS
$bb   = Get-CimInstance Win32_BaseBoard
$cpu  = Get-CimInstance Win32_Processor | Select-Object -First 1
$ram  = @(Get-CimInstance Win32_PhysicalMemory)
$gpu  = @(Get-CimInstance Win32_VideoController)
$vols = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3')
$nics = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=True')
$pd   = @(Get-PhysicalDisk)
$dd   = @(Get-CimInstance Win32_DiskDrive)
$cv   = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'

$ramGB = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)

$diskLines = @()
if ($pd.Count -gt 0) {
    foreach ($d in $pd) { $diskLines += ('{0} - {1} GB - {2} - {3}' -f $d.FriendlyName, [math]::Round($d.Size / 1GB), $d.MediaType, $d.BusType) }
} else {
    foreach ($d in $dd) { $diskLines += ('{0} - {1} GB' -f $d.Model, [math]::Round($d.Size / 1GB)) }
}

$nic = $nics | Where-Object { $_.IPAddress } | Select-Object -First 1
$ip  = $nic.IPAddress | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' } | Select-Object -First 1
$mac = $nic.MACAddress

$L = New-Object System.Collections.Generic.List[string]
$L.Add('==================== PC INFORMATION REPORT ====================')
$L.Add('Generated        : ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$L.Add('')
$L.Add('--- SYSTEM ---')
$L.Add('Computer name    : ' + $env:COMPUTERNAME)
$L.Add('Logged-in user   : ' + $env:USERNAME)
$L.Add('Domain/Workgroup : ' + $cs.Domain)
$L.Add('Manufacturer     : ' + $cs.Manufacturer)
$L.Add('Model            : ' + $cs.Model)
$L.Add('Serial number    : ' + $bios.SerialNumber)
$L.Add('Motherboard      : ' + $bb.Manufacturer + ' ' + $bb.Product)
$L.Add('BIOS version     : ' + $bios.SMBIOSBIOSVersion)
$L.Add('')
$L.Add('--- WINDOWS ---')
$L.Add('Edition          : ' + $os.Caption + ' ' + $os.OSArchitecture)
$L.Add('Version / Build  : ' + $cv.DisplayVersion + ' / ' + $os.BuildNumber)
$L.Add('Installed on     : ' + $os.InstallDate.ToString('yyyy-MM-dd'))
$L.Add('Last boot        : ' + $os.LastBootUpTime.ToString('yyyy-MM-dd HH:mm'))
$L.Add('')
$L.Add('--- PROCESSOR ---')
$L.Add('CPU              : ' + $cpu.Name.Trim())
$L.Add('Cores / Threads  : ' + $cpu.NumberOfCores + ' / ' + $cpu.NumberOfLogicalProcessors)
$L.Add('')
$L.Add('--- MEMORY ---')
$L.Add('Total RAM        : ' + $ramGB + ' GB')
foreach ($m in $ram) {
    $type = switch ($m.SMBIOSMemoryType) { 20 {'DDR'} 21 {'DDR2'} 24 {'DDR3'} 26 {'DDR4'} 34 {'DDR5'} default {'RAM'} }
    $L.Add(('  Slot {0} : {1} GB {2} @ {3} MHz ({4})' -f $m.DeviceLocator, [math]::Round($m.Capacity / 1GB), $type, $m.Speed, $m.Manufacturer))
}
$L.Add('')
$L.Add('--- GRAPHICS ---')
foreach ($g in $gpu) { $L.Add('GPU              : ' + $g.Name) }
$L.Add('')
$L.Add('--- STORAGE ---')
foreach ($d in $diskLines) { $L.Add('Disk             : ' + $d) }
foreach ($v in $vols) {
    $L.Add(('Drive {0}           : {1} GB total, {2} GB free' -f $v.DeviceID, [math]::Round($v.Size / 1GB), [math]::Round($v.FreeSpace / 1GB)))
}
$L.Add('')
$L.Add('--- NETWORK ---')
foreach ($n in $nics) {
    $L.Add('Adapter          : ' + $n.Description)
    $L.Add('  IP address     : ' + ($n.IPAddress -join ', '))
    $L.Add('  Subnet mask    : ' + ($n.IPSubnet -join ', '))
    $L.Add('  Gateway        : ' + ($n.DefaultIPGateway -join ', '))
    $L.Add('  DNS servers    : ' + ($n.DNSServerSearchOrder -join ', '))
    $L.Add('  MAC address    : ' + $n.MACAddress)
    $L.Add('  DHCP enabled   : ' + $n.DHCPEnabled)
}
$L.Add('')
$L.Add('===============================================================')

$out  = Get-OutDir
$file = Join-Path $out ($env:COMPUTERNAME + '_Info_Report.txt')
$L | Out-File -LiteralPath $file -Encoding UTF8

# One-line-per-PC inventory file (handy for AMC / asset lists)
$row = [pscustomobject]@{
    Date         = Get-Date -Format 'yyyy-MM-dd HH:mm'
    ComputerName = $env:COMPUTERNAME
    User         = $env:USERNAME
    Manufacturer = $cs.Manufacturer
    Model        = $cs.Model
    SerialNumber = $bios.SerialNumber
    CPU          = $cpu.Name.Trim()
    RAM_GB       = $ramGB
    Storage      = ($diskLines -join ' | ')
    OS           = $os.Caption
    IP           = $ip
    MAC          = $mac
}
$csv = Join-Path $out 'PC_Inventory.csv'
$row | Export-Csv -LiteralPath $csv -Append -NoTypeInformation -Encoding UTF8

$L | ForEach-Object { Write-Host $_ }
Write-Host ''
Write-Host "Report saved   : $file"
Write-Host "Inventory CSV  : $csv  (one row added per PC)"
Write-Host ''
$ans = Read-Host 'Open the report now? (Y/N)'
if ($ans -eq 'Y' -or $ans -eq 'y') { Start-Process -FilePath $file }
