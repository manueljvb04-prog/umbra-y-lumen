# Crea los dos zip de dist\ (normal y todo desbloqueado): copias listas para jugar en otro PC con Windows,
# sin instalar nada. Incluye el propio ejecutable de Godot.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$exe = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*\Godot_v*_win64.exe" | Select-Object -First 1
if (-not $exe) { throw 'No encuentro Godot. Instalalo con: winget install GodotEngine.GodotEngine' }
$dist = Join-Path $root 'dist'
$out = Join-Path $dist 'Umbra y Lumen'
New-Item -ItemType Directory -Force $out | Out-Null
Set-Content (Join-Path $dist '.gdignore') ''
# Importa antes, para que la copia lleve los sonidos ya preparados
Start-Process $exe.FullName -ArgumentList '--headless', '--path', "`"$root`"", '--import' -Wait -WindowStyle Hidden
foreach ($d in 'assets', 'scenes', 'scripts', 'shaders', '.godot') {
  robocopy (Join-Path $root $d) (Join-Path $out $d) /MIR /XD editor shader_cache /NFL /NDL /NJH /NJS /NP | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "Error al copiar $d" }
}
Copy-Item (Join-Path $root 'project.godot'), (Join-Path $root 'icon.svg'), (Join-Path $root 'icon.svg.import') $out -Force
Copy-Item $exe.FullName (Join-Path $out 'Umbra y Lumen.exe') -Force
Copy-Item (Join-Path $root 'tools\LEEME-online.txt') (Join-Path $out 'LEEME.txt') -Force
Start-Process $exe.FullName -ArgumentList '--headless', '--path', "`"$root`"", '-s', 'res://tools/licencias.gd', '--', "`"$(Join-Path $out 'LICENCIAS.txt')`"" -Wait -WindowStyle Hidden
# Dos versiones: la normal, y otra igual con un archivo que lo desbloquea todo
$open = Join-Path $dist 'Umbra y Lumen (todo desbloqueado)'
robocopy $out $open /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw 'Error al copiar la version desbloqueada' }
Set-Content (Join-Path $open 'todo-desbloqueado.txt') 'Este archivo desbloquea a El Proyeccionista y todos los colores Oro. Si lo borras, hay que ganarselos en el Arcade.' -Encoding ascii
Add-Type -AssemblyName System.IO.Compression.FileSystem
foreach ($folder in $out, $open) {
  $zip = "$folder.zip"
  if (Test-Path $zip) { [IO.File]::Delete($zip) }
  [IO.Compression.ZipFile]::CreateFromDirectory($folder, $zip, 'Fastest', $true)
  '{0}  ({1:N0} MB)' -f $zip, ((Get-Item $zip).Length / 1MB)
}
$global:LASTEXITCODE = 0
