<#
.SYNOPSIS
  Tiklangan fayllarni asl manba bilan SHA-256 bo'yicha solishtiradi.
.EXAMPLE
  powershell -File scripts\compare.ps1 -Source .\source-data -Restored .\export
.NOTES
  Chiqish kodi: 0 = hammasi bir xil, 1 = farq bor, 2 = xato.
#>
param(
  [string]$Source = ".\source-data",
  [string]$Restored = ".\export"
)

if (-not (Test-Path -LiteralPath $Source -PathType Container)) { Write-Error "Manba katalog topilmadi: $Source"; exit 2 }
if (-not (Test-Path -LiteralPath $Restored -PathType Container)) { Write-Error "Tiklangan katalog topilmadi: $Restored"; exit 2 }

# Duplicati ba'zan fayllarni qo'shimcha "source-data" ichki katalogiga tiklaydi
$inner = Join-Path $Restored "source-data"
if ((Test-Path -LiteralPath $inner -PathType Container) -and -not (Test-Path -LiteralPath (Join-Path $Restored "documents"))) {
  $Restored = $inner
  Write-Host "Eslatma: tiklangan katalog sifatida $Restored ishlatilmoqda"
}

# nisbiy yo'l -> SHA-256 jadvalini tuzadi
function Get-HashMap([string]$root) {
  # GetFullPath yo'lni o'zgartirmaydi (8.3 qisqa nomlar ham mos keladi), Resolve-Path esa kengaytirishi mumkin
  if (-not [System.IO.Path]::IsPathRooted($root)) { $root = Join-Path (Get-Location).Path $root }
  $root = [System.IO.Path]::GetFullPath($root).TrimEnd('\')
  $map = @{}
  Get-ChildItem -LiteralPath $root -Recurse -File -Force | ForEach-Object {
    $rel = $_.FullName.Substring($root.Length + 1).Replace('\', '/')
    $map[$rel] = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLower()
  }
  return $map
}

$src = Get-HashMap $Source
$dst = Get-HashMap $Restored
$ok = 0; $diff = 0; $missing = 0; $extra = 0

foreach ($k in ($src.Keys | Sort-Object)) {
  if (-not $dst.ContainsKey($k)) { Write-Host "YO'Q (tiklanmagan): $k"; $missing++ }
  elseif ($dst[$k] -ne $src[$k]) { Write-Host "FARQ (hash boshqa): $k"; $diff++ }
  else { $ok++ }
}
foreach ($k in ($dst.Keys | Sort-Object)) {
  if (-not $src.ContainsKey($k)) { Write-Host "ORTIQCHA (manbada yo'q): $k"; $extra++ }
}

Write-Host "----------------------------------------"
Write-Host "Bir xil: $ok | Farqli: $diff | Yo'q: $missing | Ortiqcha: $extra"
if ($diff -eq 0 -and $missing -eq 0 -and $extra -eq 0) {
  Write-Host "NATIJA: OK - barcha fayllar SHA-256 bo'yicha mos keldi"
  exit 0
}
Write-Host "NATIJA: FARQ BOR"
exit 1
