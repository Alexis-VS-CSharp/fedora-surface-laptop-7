# SPDX-License-Identifier: MIT
# Copies the Surface Laptop 7 firmware that Fedora needs (GPU, audio/battery DSP, compute DSP,
# video, IR camera patch, light sensor configuration) from this Windows installation to a USB
# stick. Use it when Linux cannot read the Windows partition (BitLocker / Device encryption).
# These files cannot be redistributed: each owner copies them from their own Windows.
#
# Interactive: double-click copy-sl7-firmware.cmd (next to this file), or
#   powershell -ExecutionPolicy Bypass -File copy-sl7-firmware.ps1
# Non-interactive:
#   powershell -ExecutionPolicy Bypass -File copy-sl7-firmware.ps1 -Destination E:\
#
# The files go to <stick>\sl7-firmware\, keeping the Windows folder layout. Boot Fedora (live
# USB or installed) with the stick plugged in: sl7-firmware.service finds them by itself.
# By hand: sudo sl7-firmware --windows /run/media/$USER/<stick>/sl7-firmware
param([string]$Destination)

$ErrorActionPreference = "Stop"
$interactive = -not $Destination

function Done([int]$code) {
	if ($interactive) { Write-Host ""; Read-Host "Press Enter to close" | Out-Null }
	exit $code
}

function Size([double]$bytes) {
	if ($bytes -ge 1GB) { return "{0:N1} GB" -f ($bytes / 1GB) }
	return "{0:N0} MB" -f ($bytes / 1MB)
}

Write-Host ""
Write-Host "Surface Laptop 7 firmware for Fedora" -ForegroundColor Cyan
Write-Host "====================================" -ForegroundColor Cyan
Write-Host ""

# 1. Find the files in the Windows driver store
$store = Join-Path $env:SystemRoot "System32\DriverStore\FileRepository"
$names = @("qcadsp8380.mbn", "adsp_dtbs.elf", "adspr.jsn", "adsps.jsn", "adspua.jsn", "battmgr.jsn",
	"qccdsp8380.mbn", "cdsp_dtbs.elf", "cdspr.jsn",
	"qcdxkmsuc8380.mbn", "qcdxkmsucpurwa.mbn", "qcvss8380.mbn", "qcvss8380_pa.mbn", "qcav1e8380.mbn",
	"com.surface.sensormodule.aux_vd55g0_MSHW0472.bin")
# without these, Fedora has no sound, battery level or GPU acceleration
$required = @("qcadsp8380.mbn", "adsp_dtbs.elf", "qccdsp8380.mbn", "cdsp_dtbs.elf", "qcdxkmsuc8380.mbn")

Write-Host "Looking for the firmware in $store ..."
$copy = @()
foreach ($dir in Get-ChildItem $store -Directory) {
	if ($dir.Name -like "*snscfg*") {
		# light sensor configuration: the whole package
		$files = Get-ChildItem $dir.FullName -File
	} else {
		$files = Get-ChildItem $dir.FullName -File | Where-Object { $names -contains $_.Name }
	}
	foreach ($f in $files) { $copy += [pscustomobject]@{ Dir = $dir.Name; File = $f } }
}
$found = $copy | ForEach-Object { $_.File.Name } | Sort-Object -Unique
# the right ADSP firmware is the one of the Surface package
$surfaceAdsp = $copy | Where-Object { $_.File.Name -eq "qcadsp8380.mbn" -and $_.Dir -like "surface*" }
$missing = $required | Where-Object { $found -notcontains $_ }
if ($missing -or -not $surfaceAdsp) {
	Write-Host ""
	Write-Host "This Windows does not have the Surface Laptop 7 firmware." -ForegroundColor Red
	if ($missing) { Write-Host ("Missing: " + ($missing -join ", ")) }
	if (-not $surfaceAdsp) { Write-Host "Missing: qcadsp8380.mbn from the Surface package (surfacepro_ext_adsp8380)" }
	Write-Host "Run this script in the Windows of a Surface Laptop 7, after Windows Update has installed its drivers."
	Done 1
}
$total = ($copy | ForEach-Object { $_.File.Length } | Measure-Object -Sum).Sum
Write-Host ("Found {0} files ({1})." -f $copy.Count, (Size $total)) -ForegroundColor Green
foreach ($n in $names) {
	if ($found -notcontains $n) { Write-Host "  (not found, optional: $n)" -ForegroundColor DarkGray }
}

# 2. Choose the USB stick
if ($interactive) {
	$sys = $env:SystemDrive.TrimEnd("\") + "\"
	while ($true) {
		Write-Host ""
		$drives = @([System.IO.DriveInfo]::GetDrives() | Where-Object {
			$_.IsReady -and $_.Name -ne $sys -and ($_.DriveType -eq "Removable" -or $_.DriveType -eq "Fixed")
		})
		if ($drives.Count -eq 0) {
			Write-Host "No USB stick found. Plug one in (about $(Size $total) free needed)."
		} else {
			Write-Host "Where should the firmware go?"
			for ($i = 0; $i -lt $drives.Count; $i++) {
				$d = $drives[$i]
				$kind = if ($d.DriveType -eq "Removable") { "USB/removable" } else { "disk" }
				$label = if ($d.VolumeLabel) { $d.VolumeLabel } else { "(no label)" }
				Write-Host ("  [{0}] {1}  {2,-16} {3,-6} {4,-14} {5} free of {6}" -f ($i + 1), $d.Name, $label,
					$d.DriveFormat, $kind, (Size $d.AvailableFreeSpace), (Size $d.TotalSize))
			}
			Write-Host "  A Ventoy stick works too (its big exFAT partition)."
		}
		$answer = Read-Host "Number of the drive, Enter to rescan, Q to quit"
		if ($answer -match "^[qQ]") { Done 1 }
		if ($answer -match "^\d+$" -and [int]$answer -ge 1 -and [int]$answer -le $drives.Count) {
			$Destination = $drives[[int]$answer - 1].Name
			break
		}
	}
}
if (-not (Test-Path $Destination)) {
	Write-Host "$Destination does not exist." -ForegroundColor Red
	Done 1
}
$root = Join-Path $Destination "sl7-firmware"
$free = (New-Object System.IO.DriveInfo ([System.IO.Path]::GetPathRoot((Resolve-Path $Destination).Path))).AvailableFreeSpace
if ($free -lt $total) {
	Write-Host ("Not enough space on {0}: {1} free, {2} needed." -f $Destination, (Size $free), (Size $total)) -ForegroundColor Red
	Done 1
}
if ($interactive) {
	Write-Host ""
	$ok = Read-Host ("Copy {0} files ({1}) to {2} ? [Y/n]" -f $copy.Count, (Size $total), $root)
	if ($ok -match "^[nN]") { Done 1 }
}

# 3. Copy, keeping the Windows layout and the dates (sl7-firmware takes the newest version)
$out = Join-Path $root "Windows\System32\DriverStore\FileRepository"
$i = 0
foreach ($c in $copy) {
	$i++
	Write-Progress -Activity "Copying the firmware to $root" -Status $c.File.Name -PercentComplete (100 * $i / $copy.Count)
	$target = Join-Path $out $c.Dir
	New-Item -ItemType Directory -Force -Path $target | Out-Null
	$dest = Join-Path $target $c.File.Name
	Copy-Item $c.File.FullName $dest -Force
	(Get-Item $dest).LastWriteTime = $c.File.LastWriteTime
}
Write-Progress -Activity "Copying the firmware to $root" -Completed
@"
Surface Laptop 7 firmware copied from Windows by copy-sl7-firmware.ps1 on $(Get-Date -Format "yyyy-MM-dd").
Microsoft/Qualcomm files: for use on your own Surface Laptop 7 only, do not share them.

Boot Fedora with this stick plugged in: sl7-firmware.service copies them by itself.
By hand: sudo sl7-firmware --windows /run/media/`$USER/<this stick>/sl7-firmware
"@ | Set-Content -Encoding ASCII (Join-Path $root "README.txt")

Write-Host ""
Write-Host "Done: $($copy.Count) files copied to $root" -ForegroundColor Green
Write-Host ""
Write-Host "Next:"
Write-Host "  - Boot Fedora (live USB or installed) with this stick plugged in: the firmware"
Write-Host "    is found and copied automatically (GPU, sound, battery, IR camera)."
Write-Host "  - Installing Fedora: keep the stick plugged in for the first boot of the installed"
Write-Host "    system, then reboot once more."
Write-Host "  - By hand in Fedora: sudo sl7-firmware --windows /run/media/`$USER/<stick>/sl7-firmware"
Done 0
