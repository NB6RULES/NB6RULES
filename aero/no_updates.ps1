# aero2d: stop Windows Update from interrupting the CFD runs on this PC.
#   - pauses Windows updates until $Until (Windows allows up to 35 days ahead)
#   - never restarts automatically while someone is logged in
#   - downloads/installs only when someone chooses to (notify only)
# Fully reversible:  powershell -ep bypass -f no_updates.ps1 -Undo
# Defender and the firewall are NOT touched.
param([switch]$Undo, [string]$Until = "2026-12-20")

# re-launch as administrator if needed (one UAC prompt)
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
  $a = "-ep bypass -f `"$PSCommandPath`" -Until $Until"
  if ($Undo) { $a += " -Undo" }
  Start-Process powershell -Verb RunAs -ArgumentList $a -Wait
  exit
}

$ux  = "HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings"
$pol = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU"

if ($Undo) {
  foreach ($n in "PauseUpdatesExpiryTime","PauseFeatureUpdatesStartTime","PauseFeatureUpdatesEndTime",
                 "PauseQualityUpdatesStartTime","PauseQualityUpdatesEndTime","PauseUpdatesStartTime") {
    Remove-ItemProperty -Path $ux -Name $n -ErrorAction SilentlyContinue }
  foreach ($n in "NoAutoRebootWithLoggedOnUsers","AUOptions","NoAutoUpdate") {
    Remove-ItemProperty -Path $pol -Name $n -ErrorAction SilentlyContinue }
  Write-Host "Windows Update back to normal on $env:COMPUTERNAME."
  Start-Sleep 5; exit
}

$max  = (Get-Date).AddDays(34)
$end  = [datetime]::Parse($Until)
if ($end -gt $max) { $end = $max }
$s = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
$e = $end.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")

New-Item -Path $ux -Force | Out-Null
foreach ($n in "PauseUpdatesStartTime","PauseFeatureUpdatesStartTime","PauseQualityUpdatesStartTime") {
  Set-ItemProperty -Path $ux -Name $n -Value $s }
foreach ($n in "PauseUpdatesExpiryTime","PauseFeatureUpdatesEndTime","PauseQualityUpdatesEndTime") {
  Set-ItemProperty -Path $ux -Name $n -Value $e }

New-Item -Path $pol -Force | Out-Null
Set-ItemProperty -Path $pol -Name NoAutoRebootWithLoggedOnUsers -Type DWord -Value 1
Set-ItemProperty -Path $pol -Name AUOptions -Type DWord -Value 2      # notify before download

Write-Host "Windows Update paused on $env:COMPUTERNAME until $($end.ToString('dd MMM yyyy'))."
Write-Host "No automatic restarts while logged in. Undo any time: no_updates.ps1 -Undo"
Start-Sleep 5
