# Copyright 2026 Nokia
# Licensed under the 5G-MAG Public License (v1.0)
<#
.SYNOPSIS
  Convert the RenderPeople "Aliyah" 4D sequence into the quantised per-frame meshes the encoder reads.

.DESCRIPTION
  The sequence is not redistributed here. Download rp_aliyah_4d_004_dancing_BLD.zip from
  https://download.renderpeople.com/free/rp_aliyah_4d_004_dancing_BLD.zip (RenderPeople terms
  apply) and unpack it. This script then:
    1. exports every frame of the 2K Blender scene to OBJ + JPG (export_obj.py, Blender 4.1.1);
    2. quantises all frames into one fixed box with mmetric: 12-bit positions, 13-bit UVs;
    3. writes aliyah_fr%04d_qp12_qt13.obj + aliyah_fr%04d.jpg into -OutDir.
  Point encode-decode.mjs / run-verification.mjs at -OutDir with VDMC_INPUT_DIR.

.EXAMPLE
  .\prepare-aliyah.ps1 -SourceDir C:\data\rp_aliyah_4d_004_dancing_BLD -OutDir C:\data\aliyah `
      -Blender C:\Tools\blender-4.1.1-windows-x64\blender.exe -Mmetric C:\tools\mmetric\bin\mm.exe
#>
param(
  [Parameter(Mandatory)] [string]$SourceDir,
  [Parameter(Mandatory)] [string]$OutDir,
  [Parameter(Mandatory)] [string]$Blender,
  [Parameter(Mandatory)] [string]$Mmetric,
  [int]$FirstFrame = 1,
  [int]$LastFrame = 1112
)

# Must match SEQ_MIN_POS / SEQ_MAX_POS in ../encode-decode.mjs (covers all 1112 frames).
$MinPos = '-0.77 -0.03 -1.10'
$MaxPos = '0.72 1.89 0.77'

$blend = Join-Path $SourceDir 'rp_aliyah_4d_004_dancing_2k.blend'
if (-not (Test-Path $blend)) { throw "missing $blend - unpack rp_aliyah_4d_004_dancing_BLD.zip into -SourceDir" }
$objDir = Join-Path $OutDir 'obj'
New-Item -ItemType Directory -Force $objDir -ErrorAction Stop | Out-Null

Write-Host "[1/3] Blender export of frames $FirstFrame..$LastFrame"
# Blender enumerates Explorer Quick Access at startup; an unreachable pinned network share hangs it.
& $Blender --background $blend --python (Join-Path $PSScriptRoot 'export_obj.py') -- $objDir $FirstFrame $LastFrame
if ($LASTEXITCODE -ne 0) { throw "Blender export failed ($LASTEXITCODE)" }

Write-Host '[2/3] mmetric quantisation (qp 12, qt 13)'
& $Mmetric sequence --firstFrame $FirstFrame --lastFrame $LastFrame END `
  quantize --inputModel (Join-Path $objDir 'rp_aliyah_4d_004_dancing_2k%04d.obj') `
           --outputModel (Join-Path $OutDir 'aliyah_fr%04d_qp12_qt13.obj') `
           --qp 12 --qt 13 --minPos $MinPos --maxPos $MaxPos --minUv '0 0' --maxUv '1 1' END
if ($LASTEXITCODE -ne 0) { throw "mmetric quantize failed ($LASTEXITCODE)" }

Write-Host '[3/3] pairing textures'
Get-ChildItem $objDir -Filter 'rp_aliyah_4d_004_dancing_dif_2k.*.jpg' | ForEach-Object {
  if ($_.Name -match '\.(\d{4})\.jpg$') { Copy-Item $_.FullName (Join-Path $OutDir "aliyah_fr$($Matches[1]).jpg") -Force -ErrorAction Stop }
}
$n = (Get-ChildItem $OutDir -Filter 'aliyah_fr*_qp12_qt13.obj').Count
Write-Host "done: $n quantised frames in $OutDir"
