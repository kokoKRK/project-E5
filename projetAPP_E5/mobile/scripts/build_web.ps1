# Build local pour deploiement Netlify (manuel ou CI)
param(
  [Parameter(Mandatory = $true)]
  [string]$SupabaseUrl,
  [Parameter(Mandatory = $true)]
  [string]$SupabaseAnonKey,
  [string]$SiteUrl = ""
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot\..

$defines = @(
  "--dart-define=SUPABASE_URL=$SupabaseUrl",
  "--dart-define=SUPABASE_ANON_KEY=$SupabaseAnonKey"
)
if ($SiteUrl) {
  $defines += "--dart-define=SITE_URL=$SiteUrl"
}

flutter pub get
flutter build web --release @defines

Write-Host ""
Write-Host "Fichiers prets dans: build\web"
Write-Host "Deploiement manuel: npx netlify-cli deploy --prod --dir=build\web"
Write-Host "(depuis le dossier mobile, apres netlify login)"
