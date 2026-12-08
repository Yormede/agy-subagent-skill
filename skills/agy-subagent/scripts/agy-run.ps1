<#
.SYNOPSIS
  Délègue une tâche complète au sous-agent Google Antigravity (agy) en mode headless.

.DESCRIPTION
  - Passe le prompt par stdin en UTF-8 sans BOM (évite les guillemets cassés de
    PowerShell 5.1 et l'erreur "\ufeff" de --input-format stream-json).
  - Sortie JSON (conversation_id, status, response, usage) pour un parsing fiable.
  - Vérifie le quota avant de lancer (agy usage) et refuse si le quota visé est épuisé.
  - Code de sortie 4 si agy a refusé des actions faute de permission (champ denied_actions),
    car agy lui-même renvoie alors SUCCESS et 0.

.EXAMPLE
  .\agy-run.ps1 -Prompt "Analyse ce dépôt et liste les risques de sécurité" -Model gemini-4-neon-medium -Cwd C:\code\projet
.EXAMPLE
  .\agy-run.ps1 -PromptFile tache.md -Model gemini-4-hydrogen-high -Timeout 600s -Sandbox
.EXAMPLE
  .\agy-run.ps1 -Prompt "Et maintenant ajoute les tests" -Resume 7b36bd1d-d052-46b0-aca5-6cdd5ced59ed
#>
param(
  [string]$Prompt,
  [string]$PromptFile,
  [string]$Model = 'gemini-4-neon-medium',
  [string]$Effort,                # seulement avec un modèle SANS suffixe (ex. gemini-4-hydrogen)
  [string]$Cwd = (Get-Location).Path,
  [string[]]$AddDir = @(),
  [string]$Resume,                # conversation_id à reprendre
  [ValidateSet('', 'plan', 'accept-edits', 'auto')][string]$Mode = '',
  [switch]$Sandbox,               # terminal restreint, pas de réseau
  [string]$JsonSchema,            # chemin d'un fichier .json (pas de JSON inline sous PS 5.1)
  [string]$Settings,              # chemin d'un fichier de réglages pour cette session (ex. permissions.allow)
  [string]$Timeout = '300s',
  [switch]$Raw,                   # renvoie le JSON brut d'agy au lieu de la seule réponse
  [switch]$SkipQuotaCheck
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding $false
$OutputEncoding = $utf8
[Console]::OutputEncoding = $utf8

if ($PromptFile) { $Prompt = [IO.File]::ReadAllText((Resolve-Path $PromptFile), $utf8) }
if (-not $Prompt) { throw 'Prompt vide : utiliser -Prompt ou -PromptFile.' }

# --- Garde-fou quota : ne pas insister quand la limite est atteinte ---
if (-not $SkipQuotaCheck) {
  $family = if ($Model -like 'claude-*' -or $Model -like 'gpt-*') { 'Claude and GPT models' } else { 'Gemini Models' }
  $usage = & agy.exe usage 2>$null
  foreach ($line in $usage) {
    $p = "$line" -split "`t"
    if ($p.Count -ge 3 -and $p[0] -eq $family -and $p[2] -match '^(\d+)%$' -and [int]$Matches[1] -le 0) {
      throw "Quota épuisé pour '$family' ($($p[1]), reset $($p[3])). Choisir un autre modèle ou attendre."
    }
  }
}

$agyArgs = @('--model', $Model, '--output-format', 'json', '--print-timeout', $Timeout)
if ($Effort)     { $agyArgs += @('--effort', $Effort) }
if ($Resume)     { $agyArgs += @('--conversation', $Resume) }
if ($Mode)       { $agyArgs += @('--mode', $Mode) }
if ($Sandbox)    { $agyArgs += '--sandbox' }
if ($JsonSchema) { $agyArgs += @('--json-schema', (Resolve-Path $JsonSchema).Path) }
if ($Settings)   { $agyArgs += @('--settings', (Resolve-Path $Settings).Path) }
foreach ($d in $AddDir) { $agyArgs += @('--add-dir', $d) }

Push-Location $Cwd
try {
  # PS 5.1 : avec 'Stop', la moindre ligne stderr d'agy (progression) deviendrait une exception.
  $ErrorActionPreference = 'Continue'
  $out = $Prompt | & agy.exe @agyArgs 2>&1 | ForEach-Object { "$_" }
  $code = $LASTEXITCODE
} finally { Pop-Location; $ErrorActionPreference = 'Stop' }

$jsonLine = $out | Where-Object { $_ -like '{"conversation_id"*' } | Select-Object -Last 1
if ($Raw -or -not $jsonLine) { $out -join "`n"; exit $code }

$r = $jsonLine | ConvertFrom-Json
if ($r.status -ne 'SUCCESS') {
  [Console]::Error.WriteLine(("agy {0} ({1}) : {2}" -f $r.status, $r.finished_reason, $r.error))
  exit ($(if ($code) { $code } else { 1 }))
}
# Refus silencieux : status SUCCESS et code 0, mais une action a été bloquée faute de permission.
if ($r.denied_actions) {
  $list = ($r.denied_actions | ForEach-Object { "$($_.action) ($($_.display_name))" }) -join ', '
  [Console]::Error.WriteLine("agy : actions refusées faute de permission : $list. Ajouter une règle permissions.allow via -Settings, ou changer de -Mode.")
  if ($r.response) { $r.response.TrimEnd() }
  exit 4
}
if ($r.structured_output) { $r.structured_output | ConvertTo-Json -Depth 20 } else { $r.response.TrimEnd() }
[Console]::Error.WriteLine(("[agy conversation_id={0} model={1} tokens={2} {3:N1}s]" -f $r.conversation_id, $Model, $r.usage.total_tokens, $r.duration_seconds))
