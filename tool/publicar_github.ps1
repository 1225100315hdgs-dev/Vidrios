﻿<#
  Vidrio Presupuestos: sube el proyecto a un repositorio de GitHub organizado.
  (La app se distribuye en Huawei AppGallery; aquí solo va el código.)
  Uso (PowerShell, en la carpeta del proyecto):
      powershell -ExecutionPolicy Bypass -File tool\publicar_github.ps1
  Lo que hace:
    1. Revisa git y GitHub CLI (gh) y que hayas iniciado sesión.
    2. BLOQUEA la subida si encuentra llaves, contraseñas o APK.
    3. Pone tu usuario de GitHub en el README.
       La primera vez crea el historial en commits ordenados por módulo
       (configuración, núcleo, cada pantalla, pruebas, documentación).
    4. Crea el repositorio en tu cuenta (o usa el que ya existe) y sube el código.
#>
# 'Continue': git y gh se revisan con $LASTEXITCODE; con 'Stop', PowerShell 5
# se detiene en cualquier aviso que escriban.
$ErrorActionPreference = 'Continue'
Set-Location (Split-Path $PSScriptRoot -Parent) -ErrorAction Stop

function Paso($n, $t) { Write-Host "`n[$n] $t" -ForegroundColor Cyan }
function Alto($t) { Write-Host $t -ForegroundColor Red; exit 1 }
function Revisa($t) { if ($LASTEXITCODE -ne 0) { Alto $t } }
function EsSecreto($ruta) {
  $ruta -match '(^|/)key\.properties$' -or $ruta -match '\.(jks|keystore|apk|aab)$' -or
  $ruta -match '(^|/)\.env(\..*)?$'
}

Paso 1 'Herramientas'
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
  Alto "No encuentro git. Instálalo: winget install --id Git.Git -e  (y abre otra ventana de PowerShell)"
}
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
  Alto "No encuentro GitHub CLI. Instálalo: winget install --id GitHub.cli -e  (y abre otra ventana de PowerShell)"
}
gh auth status 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
  Write-Host 'Inicia sesión en GitHub (se abre el navegador; elige HTTPS):' -ForegroundColor Yellow
  gh auth login --web --git-protocol https
  Revisa 'No se pudo iniciar sesión en GitHub.'
}
$miUsuario = gh api user --jq .login
Write-Host "Cuenta de GitHub: $miUsuario"

Paso 2 'Repositorio local'
$nuevo = -not (Test-Path '.git')
if ($nuevo) {
  git init -b main | Out-Null
  Revisa 'No se pudo crear el repositorio.'
}
if (-not (git config user.name)) {
  git config user.name (Read-Host 'Tu nombre completo para los commits')
}
if (-not (git config user.email)) {
  Write-Host 'Usa el MISMO correo de tu cuenta de GitHub para que los commits salgan a tu nombre.'
  git config user.email (Read-Host 'Correo de tu cuenta de GitHub')
}

$origen = git remote get-url origin 2>$null
$nombreRepo = 'vidrio-presupuestos'
if (-not $origen) {
  $r = Read-Host 'Nombre del repositorio (Enter = vidrio-presupuestos)'
  if ($r) { $nombreRepo = $r.Trim() }
}
foreach ($doc in 'README.md','CONTRIBUTING.md') {
  $txt = Get-Content $doc -Raw -Encoding UTF8
  if ($txt -match '<usuario>') {
    $txt = $txt.Replace('<usuario>/vidrio-presupuestos', "$miUsuario/$nombreRepo").Replace('<usuario>', $miUsuario)
    [IO.File]::WriteAllText((Resolve-Path $doc), $txt, (New-Object Text.UTF8Encoding $false))
    Write-Host "  $doc con tu usuario @$miUsuario"
  }
}

Paso 3 'Revisión de seguridad'
git add -A
Revisa 'Falló git add.'
$malos = @(git diff --cached --name-only | Where-Object { EsSecreto $_ }) +
         @(git ls-files | Where-Object { EsSecreto $_ }) | Sort-Object -Unique
git reset -q
if ($malos) {
  Alto ("ALTO: estos archivos no deben subirse: " + ($malos -join ', ') + "`nRevisa .gitignore. Nada se subió.")
}
Write-Host 'Sin llaves, contraseñas ni APK. OK' -ForegroundColor Green

function Commit($rutas, $mensaje) {
  $existentes = @($rutas | Where-Object { Test-Path $_ })
  if (-not $existentes) { return }
  git add -- $existentes
  git diff --cached --quiet
  if ($LASTEXITCODE -ne 0) {
    git commit -q -m $mensaje
    Revisa "Falló el commit: $mensaje"
    Write-Host "  - $mensaje"
  }
}

Paso 4 'Commits'
$sinHistorial = $true
git rev-parse --verify HEAD 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) { $sinHistorial = $false }

if ($sinHistorial) {
  Commit @('.gitignore','.metadata','analysis_options.yaml','pubspec.yaml','android',
           'flutter_launcher_icons.yaml','flutter_native_splash.yaml','assets') `
         'chore: configuración del proyecto Flutter, Android y recursos'
  Commit @('firebase.json','firestore.rules','firestore.indexes.json','lib/firebase_options.dart',
           'lib/core/firebase') 'feat(firebase): conexión, reglas de seguridad, índices y modo sin conexión'
  Commit @('lib/core/theme','lib/core/widgets') 'style(tema): diseño Cristal y componentes compartidos'
  Commit @('lib/core/calculos','lib/core/utilidades','lib/core/errores') 'feat(calculos): importes en centavos, medidas y validaciones'
  Commit @('lib/core/router','lib/core/sesion','lib/core/preferencias','lib/core/config','lib/main.dart',
           'lib/features/splash') 'feat(app): arranque, sesión, rutas y permisos por rol'
  Commit @('lib/features/auth','lib/features/cuenta','lib/features/usuarios','lib/features/legal','public') `
         'feat(auth): registro, inicio de sesión, empleados con código, aviso de privacidad y eliminar cuenta'
  Commit @('lib/features/catalogo','lib/features/clientes','lib/features/configuracion') `
         'feat(catalogo): catálogo con favoritos, clientes y reglas de cobro'
  Commit @('lib/features/presupuestos','lib/features/plantillas','lib/features/documentos') `
         'feat(presupuestos): cotización en una pantalla, foto de medidas, PDF y lista de cortes'
  Commit @('lib/features/inicio','lib/features/mas','lib/features/galeria','lib/core/demo') `
         'feat(inicio): inicio, gráfica de ventas, galería, ajustes y modo demostración'
  Commit @('lib/core/notificaciones') 'feat(notificaciones): recordatorios locales y notificaciones push'
  Commit @('test') 'test: cálculo, medidas, recordatorios, lista de cortes y navegación'
  Commit @('tool') 'chore(tool): scripts para compilar el APK de AppGallery y subir a GitHub'
  Commit @('README.md','CONTRIBUTING.md','CHANGELOG.md','docs') `
         'docs: README, guía de contribución, notas de versión y guías de AppGallery'
}
# Lo que quede (cambios nuevos o archivos no listados arriba)
git add -A
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
  $msg = Read-Host 'Describe tus cambios para el commit (ej. "fix(medidas): acepta fracciones")'
  if (-not $msg) { $msg = 'chore: actualización del proyecto' }
  git commit -q -m $msg
  Revisa 'Falló el commit.'
}

Paso 5 'Repositorio en GitHub'
if (-not $origen) {
  $vis = Read-Host '¿Público para que tu profesor lo vea? (S/n)'
  $flag = if ($vis -eq 'n') { '--private' } else { '--public' }
  gh repo create $nombreRepo $flag --source . --remote origin --push `
    --description 'App Flutter + Firebase para presupuestos de vidriería (Huawei AppGallery)'
  Revisa 'No se pudo crear el repositorio en GitHub.'
  gh repo edit --add-topic flutter --add-topic firebase --add-topic android --add-topic appgallery | Out-Null
} else {
  git push -u origin HEAD
  Revisa 'No se pudo subir el código (git push).'
}
$repo = gh repo view --json nameWithOwner --jq .nameWithOwner

Write-Host "`nListo: https://github.com/$repo" -ForegroundColor Green
Write-Host 'Para cambios futuros: commit descriptivo (ver CONTRIBUTING.md) y vuelve a correr este script.'
