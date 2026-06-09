# Lance BB-Rank en local (Chrome) avec Supabase cloud — pas besoin de Netlify.
param(
  [string]$SiteUrl = "http://localhost:8080"
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot\..

Write-Host "Lancement BB-Rank en local (Chrome)..." -ForegroundColor Cyan
Write-Host "Site URL (reset MDP): $SiteUrl"
Write-Host ""

flutter run -d chrome `
  --dart-define=SUPABASE_URL=https://sywqaaibimmmjzttonso.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InN5d3FhYWliaW1tbWp6dHRvbnNvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzY5MzEzNTIsImV4cCI6MjA5MjUwNzM1Mn0.0-HoLJ3TvSEJ_6GEAwE4xE_mTBxzdmHvaWfv8bWFDf8 `
  --dart-define=SITE_URL=$SiteUrl
