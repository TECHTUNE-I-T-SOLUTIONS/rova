param(
  [switch]$Apply
)

$databaseUrl = $env:SUPABASE_DB_URL
if (-not $databaseUrl) {
  $localEnvPath = Join-Path $PSScriptRoot '..\apps\web\.env.local'
  if (Test-Path -LiteralPath $localEnvPath) {
    $entry = Get-Content -LiteralPath $localEnvPath | Where-Object { $_ -match '^SUPABASE_DB_URL=' } | Select-Object -First 1
    if ($entry) { $databaseUrl = $entry.Substring('SUPABASE_DB_URL='.Length).Trim().Trim('"').Trim("'") }
  }
}

if (-not $databaseUrl) {
  throw 'Set SUPABASE_DB_URL in apps/web/.env.local or in the current PowerShell environment.'
}

try { $connection = [uri]$databaseUrl } catch { throw 'SUPABASE_DB_URL is not a valid PostgreSQL URI.' }
if ($connection.Scheme -notin @('postgres', 'postgresql')) { throw 'SUPABASE_DB_URL must use the postgres or postgresql scheme.' }

Write-Host "Supabase migration target host: $($connection.DnsSafeHost)"
function Invoke-SupabaseCli([string[]]$Arguments) {
  $output = & npx supabase @Arguments 2>&1
  $exitCode = $LASTEXITCODE
  foreach ($line in $output) {
    $safeLine = ([string]$line).Replace($databaseUrl, '[database URI redacted]')
    $safeLine = [regex]::Replace($safeLine, '(?i)(postgres(?:ql)?://)[^@\s]+@', '$1[credentials redacted]@')
    Write-Host $safeLine
  }
  return $exitCode
}

$cliArgs = @('--workdir', 'infrastructure', 'db', 'push', "--remote=$databaseUrl", '--skip-vault', '--dry-run')
$exitCode = Invoke-SupabaseCli $cliArgs
if ($exitCode -ne 0) { exit $exitCode }

if ($Apply) {
  $cliArgs = @('--workdir', 'infrastructure', 'db', 'push', "--remote=$databaseUrl", '--skip-vault', '--yes')
  $exitCode = Invoke-SupabaseCli $cliArgs
  exit $exitCode
}

Write-Host 'Dry run only. Add -Apply to apply the listed migrations.'
