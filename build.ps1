# ============================================================
# c0man (Amiga) build script
#
# Assembles the bootblock and the game (main.asm, which includes
# every other module) with vasm, patches the Amiga bootblock
# checksum, and packs everything into a raw 880KB non-DOS floppy
# image. Defaults build the real game; pass -PayloadSrc to point at
# one of the src\main_testN.asm milestone harnesses instead.
#
# Usage:
#   powershell -File build.ps1 [-BootSrc <path>] [-PayloadSrc <path>] [-Out <path>]
# ============================================================
param(
    [string]$BootSrc    = "src\bootblock.asm",
    [string]$PayloadSrc = "src\main.asm",
    [string]$Out        = "build\c0man-amiga.adf"
)

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
Set-Location $Root

$Vasm = Join-Path $Root "Tools\vasm\vasmm68k_mot.exe"
$BuildDir = Join-Path $Root "build"
New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null

$BootBin = Join-Path $BuildDir "bootblock.bin"
$PayloadBin = Join-Path $BuildDir "payload.bin"

function Invoke-Vasm($src, $bin) {
    Write-Host "Assembling $src -> $bin"
    & $Vasm -Fbin -o $bin $src -I "src"
    if ($LASTEXITCODE -ne 0) { throw "vasm failed on $src" }
}

# ---- 1. assemble bootblock ----
Invoke-Vasm $BootSrc $BootBin
$bootBytes = [System.IO.File]::ReadAllBytes($BootBin)
if ($bootBytes.Length -ne 1024) {
    throw "bootblock must assemble to exactly 1024 bytes (got $($bootBytes.Length)) - check padding in $BootSrc"
}

# ---- 2. patch the Amiga bootblock checksum ----
# Algorithm (RKM): additive carry-wraparound sum of all 256 longwords
# (big-endian) must equal 0xFFFFFFFF. Checksum field itself (longword 1,
# bytes 4-7) starts at 0 in the source, so we sum as-is, then store the
# one's-complement of the sum into bytes 4-7.
function Get-BootChecksum([byte[]]$bytes) {
    [uint32]$sum = 0
    for ($i = 0; $i -lt 1024; $i += 4) {
        [uint32]$word = ([uint32]$bytes[$i] -shl 24) -bor `
                         ([uint32]$bytes[$i+1] -shl 16) -bor `
                         ([uint32]$bytes[$i+2] -shl 8)  -bor `
                          [uint32]$bytes[$i+3]
        [uint64]$wide = [uint64]$sum + [uint64]$word
        if ($wide -gt [uint64]4294967295) { $wide = $wide - [uint64]4294967295 }
        $sum = [uint32]$wide
    }
    return (-bnot $sum)
}

$checksum = Get-BootChecksum $bootBytes
$csBytes = [BitConverter]::GetBytes([uint32]$checksum)
[Array]::Reverse($csBytes)   # big-endian
[Array]::Copy($csBytes, 0, $bootBytes, 4, 4)
[System.IO.File]::WriteAllBytes($BootBin, $bootBytes)

# verify: re-summing the patched block (Get-BootChecksum sums whatever is
# already in bytes 4-7) must yield exactly 0xFFFFFFFF.
[uint32]$verify = 0
for ($i = 0; $i -lt 1024; $i += 4) {
    [uint32]$word = ([uint32]$bootBytes[$i] -shl 24) -bor `
                     ([uint32]$bootBytes[$i+1] -shl 16) -bor `
                     ([uint32]$bootBytes[$i+2] -shl 8)  -bor `
                      [uint32]$bootBytes[$i+3]
    [uint64]$wide = [uint64]$verify + [uint64]$word
    if ($wide -gt [uint64]4294967295) { $wide = $wide - [uint64]4294967295 }
    $verify = [uint32]$wide
}
if ($verify -ne [uint32]4294967295) {
    throw ("bootblock checksum verification failed: sum=0x{0:X8}, expected 0xFFFFFFFF" -f $verify)
}
Write-Host ("Bootblock checksum OK (patched=0x{0:X8})" -f $checksum)

# ---- 3. assemble payload (optional, later phases) ----
$payloadBytes = [byte[]]@()
if ($PayloadSrc -ne "") {
    Invoke-Vasm $PayloadSrc $PayloadBin
    $payloadBytes = [System.IO.File]::ReadAllBytes($PayloadBin)
}

# ---- 4. pack the raw 880KB disk image ----
# 80 tracks x 2 sides x 11 sectors x 512 bytes = 901120 bytes.
$DiskSize = 80 * 2 * 11 * 512
$image = New-Object byte[] $DiskSize
[Array]::Copy($bootBytes, 0, $image, 0, 1024)
if ($payloadBytes.Length -gt 0) {
    if (1024 + $payloadBytes.Length -gt $DiskSize) {
        throw "payload too large for an 880KB floppy image"
    }
    [Array]::Copy($payloadBytes, 0, $image, 1024, $payloadBytes.Length)
}
$OutFull = Join-Path $Root $Out
New-Item -ItemType Directory -Force -Path (Split-Path $OutFull) | Out-Null
[System.IO.File]::WriteAllBytes($OutFull, $image)
Write-Host "Wrote $OutFull ($DiskSize bytes)"
