# SPDX-License-Identifier: MIT
# Run in Windows (PowerShell) when the Windows partition is encrypted with BitLocker and
# Linux cannot read it. Copies only the files sl7-firmware needs (about 60 MB) to a
# USB stick, keeping the Windows folder layout:
#
#   powershell -ExecutionPolicy Bypass -File copy-sl7-firmware.ps1 E:\
#
# Then in Fedora: sudo sl7-firmware --windows /run/media/$USER/<stick>
param([Parameter(Mandatory = $true)][string]$Destination)

$store = "$env:SystemRoot\System32\DriverStore\FileRepository"
$out = Join-Path $Destination "Windows\System32\DriverStore\FileRepository"
$names = @("qcadsp8380.mbn", "adsp_dtbs.elf", "adspr.jsn", "adsps.jsn", "adspua.jsn", "battmgr.jsn",
	"qccdsp8380.mbn", "cdsp_dtbs.elf", "cdspr.jsn",
	"qcdxkmsuc8380.mbn", "qcdxkmsucpurwa.mbn", "qcvss8380.mbn", "qcvss8380_pa.mbn", "qcav1e8380.mbn",
	"com.surface.sensormodule.aux_vd55g0_MSHW0472.bin")

$count = 0
Get-ChildItem $store -Directory | ForEach-Object {
	$dir = $_
	if ($dir.Name -like "*snscfg*") {
		# sensor configuration: the whole package
		$files = Get-ChildItem $dir.FullName -File
	} else {
		$files = Get-ChildItem $dir.FullName -File | Where-Object { $names -contains $_.Name }
	}
	if ($files) {
		$target = Join-Path $out $dir.Name
		New-Item -ItemType Directory -Force -Path $target | Out-Null
		$files | ForEach-Object {
			# keep the date: sl7-firmware picks the newest version of each file
			Copy-Item $_.FullName $target -Force
			(Get-Item (Join-Path $target $_.Name)).LastWriteTime = $_.LastWriteTime
			$count++
		}
	}
}
Write-Host "$count files copied to $out"
