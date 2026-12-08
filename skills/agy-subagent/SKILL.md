---
name: agy-subagent
description: Déléguer une tâche au sous-agent Google Antigravity (CLI agy, quota Google d'Ahmi : Gemini 4, Opus/Sonnet 5.5) pour économiser le quota Claude. À utiliser seulement quand Ahmi cite agy, Antigravity ou Gemini ; s'il parle de sous-agents sans les citer, lui demander d'abord s'il veut passer par agy.
---

# Sous-agent Google Antigravity (`agy`)

`agy` est la CLI officielle de Google Antigravity, installée sur le mini-PC Windows d'Ahmi
(`C:\Users\Ahmi\AppData\Local\agy\bin\agy.exe`, v1.5.25+) et connectée à son compte Google.
C'est un **agent complet** (fichiers, terminal, web, navigateur, sous-agents, images) : on lui
confie une tâche entière dans un dossier, il la fait et rend un résultat que tu vérifies.
Dépôt : https://github.com/Yormede/agy-subagent-skill (script `agy-run.ps1`, rapport de tests).
Doc officielle : https://antigravity.google/docs/cli/headless · conditions : https://antigravity.google/terms

## Quand l'utiliser (règle d'Ahmi)

But : économiser le quota Claude en faisant faire le travail par agy sur le quota Google d'Ahmi.

- **Uniquement si Ahmi cite agy**, Antigravity ou Gemini (« demande à agy », « fais-le faire
  par Gemini », « passe par Antigravity »). Alors déléguer sans redemander.
- **S'il parle de sous-agents sans citer agy** (« lance un sous-agent », « délègue ça »,
  « en parallèle »), **lui demander d'abord** en une phrase s'il veut passer par agy (quota
  Google) ou par les sous-agents de Claude. Ne pas lancer agy sans sa réponse.
- **Sinon, ne jamais lancer agy de toi-même**, même si une tâche s'y prêterait.

Tâches qui s'y prêtent une fois qu'Ahmi l'a demandé : deuxième avis ou audit indépendant,
recherche web sourcée, prototype, tests, refactor isolé, image, navigation web avec captures.
Ne pas confier à agy une étape de ton propre raisonnement ni une tâche qui demande ses secrets.

## Règles (conditions Antigravity, Section 6, révisée déc. 2026)

Autorisé : la CLI officielle non modifiée en headless (`agy -p`), appelée **comme outil ou
sous-agent depuis un autre harness** (Claude inclus), via ACP, avec agents, MCP, skills, hooks.

Interdit :
1. **Proxy de modèle brut** : ne pas faire passer les étapes ou les appels LLM de ta propre
   boucle par agy. Confier des **tâches complètes**, une par appel.
2. **Jetons** : ne jamais lire ni réutiliser les jetons OAuth ou fichiers d'identification
   d'agy (`~/.gemini/…`, keyring) hors d'agy.
3. **Contourner** le runtime, ses limites ou ses quotas. Pas de rotation de comptes.
4. **Partager** le compte : un seul utilisateur, Ahmi.

Aussi : Ahmi reste responsable des actions de l'agent (Section 4) ; ce qui est envoyé peut
servir à Google (Section 5), donc pas de secrets ni de données sensibles de tiers ; un modèle
Claude choisi dans agy relève aussi des conditions d'Anthropic (Section 8).

## Avant le premier appel

- agy doit être **déjà connecté** (une session interactive `agy` faite une fois par Ahmi).
  Sinon `-p` échoue avec `authentication required`.
- **`agy usage`** (gratuit) avant une tâche lourde ou après une erreur de limite :
  `Gemini Models` et `Claude and GPT models`, fenêtre 5 h et semaine, avec la date de reset.
  Les réglages d'Ahmi ont `useG1Credits: true` : au-delà du quota, des crédits Google One
  peuvent être consommés. Prévenir Ahmi avant une tâche lourde.
- **Dossier de travail** = racine du projet concerné (`Set-Location`), jamais `C:\`, `~` ou un
  dossier de clés. agy y lit automatiquement les règles `AGENTS.md`, `GEMINI.md`,
  `.agents/AGENTS.md` ou `.agents/rules/*.md` (avec frontmatter `trigger`) jusqu'à la racine du
  dépôt : y mettre le contexte permanent plutôt que le répéter (vérifié en test).
- `.antigravityignore` n'est **pas documenté** officiellement et n'a rien changé en test sur un
  projet qui a déjà un `.gitignore` (6,5 s contre 7,3 s). Ne pas le créer dans les projets d'Ahmi
  sans le lui demander.

## Appel type (Windows, via le MCP shell du mini-PC)

```powershell
$OutputEncoding = New-Object System.Text.UTF8Encoding $false   # UTF-8 sans BOM vers agy
Set-Location C:\chemin\du\projet
@'
Objectif, contexte, fichiers utiles (@src/app.ts), contraintes, critère de fin,
et format exact du rendu attendu.
'@ | & agy.exe --model gemini-4-neon-medium --mode plan --output-format json --print-timeout 300s 2>&1
```

Ou le script `C:\Users\Ahmi\Documents\agy-subagent-skill\skills\agy-subagent\scripts\agy-run.ps1`,
qui vérifie le quota, gère l'encodage, détecte les refus silencieux et renvoie la réponse
(l'ID de conversation part sur stderr) :
```powershell
.\agy-run.ps1 -Prompt "..." -Model gemini-4-hydrogen-high -Mode plan -Cwd C:\projet -Timeout 600s
.\agy-run.ps1 -PromptFile tache.md -Mode accept-edits -Settings regles.json -Cwd C:\projet
.\agy-run.ps1 -Prompt "Corrige le point 2" -Resume <conversation_id> -Cwd C:\projet
```

Déroulé : premier appel en JSON avec tout le contexte → garder `conversation_id` → suites avec
`--conversation <id>` (alias `-r`) sans répéter le contexte. Éviter `-c` (« dernière
conversation ») si plusieurs tâches tournent. Pour une longue tâche (> 2 min), `start_job`
puis `job_status`, car le MCP shell coupe l'attente vers 140 s.

### Lire le résultat (doc officielle + tests)

JSON : `conversation_id`, `status` (`SUCCESS`, `ERROR`, `CANCELED`, `INTERRUPTED`, `INVALID`…),
`response`, `usage`, `error`, `finished_reason`, `structured_output` (avec schéma) et
**`denied_actions`**. Une action refusée faute de permission ne fait **pas** échouer l'appel :
`status` reste `SUCCESS`, code 0, `response` peut être vide, et `denied_actions` liste ce qui a
été bloqué. Toujours vérifier ce champ. Codes de sortie vus : 0 succès, 1 erreur, 2 argument
invalide, 3 timeout (réponse partielle).

## Permissions et modes

En `-p`, sans `--mode`, agy passe en mode **`auto`** (doc officielle, v1.5.7+) : il agit seul.
Avec les réglages actuels d'Ahmi (`toolPermission: always-proceed`), tout passe sans demander.

| Besoin | Options | Vérifié |
|---|---|---|
| Analyse, audit, plan, sans rien modifier | `--mode plan` | rien écrit, plan dans `brain/<id>/` |
| Modifier des fichiers, pas de commandes | `--mode accept-edits` + réglage `request-review` | commandes refusées (`denied_actions`) |
| Modifier + certaines commandes seulement | `--mode accept-edits --settings regles.json` | `hostname` autorisé, `whoami` refusé |
| Isoler le réseau (code non fiable) | `--sandbox` | curl bloqué |
| Tout autoriser | `--dangerously-skip-permissions` | seulement si Ahmi le demande, dossier jetable |

Règles par session (jamais sauvegardées) avec `--settings fichier.json` :
```json
{"toolPermission":"request-review",
 "permissions":{"allow":["command(regex:npm run (build|lint|test)( .*)?)","command(regex:git (status|diff|log)( .*)?)"],
                "deny":["command(regex:git push( .*)?)","read_file(C:/Users/Ahmi/.ssh)"]}}
```
Syntaxe `action(cible)` : `read_file`, `write_file`, `command`, `read_url`, `execute_url`,
`mcp(serveur/outil)`. Deny > Ask > Allow. Sous Windows, une regex doit couvrir **toute la
ligne** (`command(regex:git( .*)?)`), et les chemins s'écrivent avec `/`.

## Modèles (`agy models`, 08/12/2026)

| ID | Usage |
|---|---|
| `gemini-4-neon-low/medium/high/xhigh` | Défaut polyvalent et rapide (4 à 13 s pour un appel court) |
| `gemini-4-hydrogen-low/medium/high/xhigh` | Raisonnement difficile, recherche, gros contextes |
| `gemini-4-carbon-low/medium/high` | Sorties structurées, tâches courtes |
| `gemini-pro-orchestrator-neon` / `gemini-pro-orchestrator` / `-argon` | Tâches multi-étapes qui lancent des sous-agents |
| `claude-opus-5-5-*`, `claude-sonnet-5-5-*` | Quota « Claude and GPT », plus serré : à réserver |

Toujours passer `--model`. `--effort low|medium|high|xhigh|max` ne s'accepte qu'avec un ID
**sans suffixe** (`--model gemini-4-neon --effort low`) ; sinon, erreur. La liste change :
`agy models` en cas de doute.

## Options utiles (toutes testées sauf mention)

| Option | Effet |
|---|---|
| `--output-format json` / `stream-json` | Une enveloppe JSON / événements NDJSON `init`, `step_update`, `result` |
| `--json-schema fichier.json` | Sortie validée dans `structured_output`. Un type nu (`integer`) est refusé en 1.5.25, malgré la doc |
| `--input-format stream-json` | Plusieurs tours dans un seul processus, une ligne par tour : `{"event":"user","message":{"role":"user","content":"..."}}`. Pas de `-p`, sortie `stream-json` obligatoire, `usage` cumulé |
| `--conversation <id>` / `-c` | Reprendre une conversation (mémoire conservée) |
| `--add-dir <dossier>` | Ouvrir un dossier en plus du dossier courant |
| `--print-timeout 300s` | Limite, **unité obligatoire** (`180` seul est refusé). Défaut : aucune limite |
| `--settings fichier.json` | Réglages pour cette session seulement |
| `--disable-slash-commands` | Empêche un `/commande` dans le prompt d'être interprété (non testé) |

### Pièges Windows (PowerShell 5.1, constatés)
- Prompt avec des guillemets en argument `-p "..."` → `unexpected argument`. Passer par **stdin**.
- Sans `$OutputEncoding` UTF-8 **sans BOM**, `--input-format stream-json` échoue (`\ufeff`).
- `--json-schema` et `--settings` : passer un **chemin de fichier**, pas du JSON inline.
- Ne pas lancer agy sous `$ErrorActionPreference='Stop'` : sa progression sur stderr lèverait une
  exception. Les `NativeCommandError` affichés ne sont pas des erreurs.

## Après l'appel

1. Lire `status` et `denied_actions`, pas seulement le code de sortie.
2. **Vérifier le travail** (diff, tests, sources) avant de le présenter comme fait.
3. Dire à Ahmi qu'agy a fait cette partie, avec quel modèle, et donner le `conversation_id`.
4. S'arrêter si une limite de quota tombe : proposer un autre modèle ou d'attendre le reset.
