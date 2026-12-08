---
name: agy-subagent
description: Déléguer une tâche complète au sous-agent Google Antigravity (CLI agy) avec Gemini 4 Neon/Hydrogen/Carbon ou Opus/Sonnet 5.5, en headless et dans le respect des conditions.
---

# Sous-agent Google Antigravity (`agy`)

`agy` est la CLI officielle de Google Antigravity, installée sur le mini-PC d'Ahmi
(`C:\Users\Ahmi\AppData\Local\agy\bin\agy.exe`, v1.5.25+) et connectée à son compte Google.
C'est un **agent complet** (fichiers, terminal, web, navigateur, sous-agents, images) :
on lui confie une tâche entière, il la fait dans un dossier et rend un résultat.
Dépôt : https://github.com/Yormede/agy-subagent-skill (script `agy-run.ps1`, rapport de tests).

## Quand l'utiliser

- Obtenir un **deuxième avis** ou une **vérification indépendante** (relecture de code, audit, plan).
- Paralléliser : confier une sous-tâche autonome (recherche web, prototype, tests, refactor isolé)
  pendant que tu continues ailleurs.
- Profiter du quota Gemini (séparé du quota Claude) pour des tâches longues ou volumineuses.
- Générer une image, explorer une page web avec son navigateur, lancer ses propres sous-agents.

Ne pas l'utiliser comme simple « moteur de complétion » pour ta propre boucle (voir Règles).

## Règles d'utilisation (conditions Antigravity, Section 6, révisée déc. 2026)

Autorisé : la CLI officielle non modifiée en mode headless (`agy -p`), appelée **comme outil ou
sous-agent depuis un autre harness** (Claude inclus), via ACP, avec agents, MCP, skills, hooks, plugins.

Interdit, donc à ne jamais faire :
1. **Proxy de modèle brut** : ne pas faire passer chaque étape de raisonnement ou chaque appel LLM
   de ta boucle par agy. Confier des **tâches complètes** et exploiter le résultat.
2. **Jetons/identifiants** : ne jamais lire, copier ou réutiliser les jetons OAuth ou fichiers
   d'identification d'agy (`~/.gemini/…`, keyring) dans un autre outil ou script.
3. **Modifier/contourner** le runtime agy, ses limites ou ses quotas.
4. **Partager/mutualiser** le compte : un seul utilisateur, Ahmi. Pas de rotation de comptes.
5. Respecter les quotas : vérifier `agy usage`, s'arrêter quand une limite est atteinte au lieu de
   boucler. Pas d'appels en masse ni de boucles serrées.

Aussi : Ahmi reste responsable des actions de l'agent (Section 4) ; les données envoyées peuvent
servir à Google (Section 5) → ne pas transmettre de secrets ni de données sensibles de tiers ;
un modèle Claude utilisé via agy relève aussi des conditions d'Anthropic (Section 8).
Source : https://antigravity.google/terms

## Modèles (`agy models`, 08/12/2026)

| ID | Usage conseillé |
|---|---|
| `gemini-4-neon-low/medium/high/xhigh` | Défaut polyvalent, rapide (≈5 s pour une réponse courte) |
| `gemini-4-hydrogen-low/medium/high/xhigh` | Raisonnement poussé, recherche, gros contextes |
| `gemini-4-carbon-low/medium/high` | Sorties structurées, tâches courtes |
| `gemini-pro-orchestrator-neon` / `gemini-pro-orchestrator` (Carbon) / `-argon` | Tâches multi-étapes qui délèguent à des sous-agents |
| `claude-opus-5-5-low/medium/high`, `claude-sonnet-5-5-low/medium/high` | Claude via le quota « Claude and GPT » d'Antigravity |

Toujours passer `--model` explicitement (le défaut des réglages est l'Orchestrator Neon, qui
refuse `--effort`). `--effort low|medium|high|xhigh|max` ne marche qu'avec un ID **sans suffixe**
(ex. `--model gemini-4-hydrogen --effort low`) ; avec un ID suffixé, il y a conflit et erreur.
Les listes changent : relancer `agy models` en cas de doute.

## Quotas

```
agy usage
Gemini Models          Weekly / Five Hour Limit Remaining   NN%   reset ISO
Claude and GPT models  Weekly / Five Hour Limit Remaining   NN%   reset ISO
```
Vérifier avant une grosse tâche. Préférer Gemini (quota large) ; réserver Opus/Sonnet via agy aux
cas où c'est utile. Attention : les réglages d'Ahmi ont `useG1Credits: true`, donc au-delà du quota
des crédits Google One peuvent être consommés. Prévenir Ahmi avant une tâche lourde.

## Déroulé standard (consignes d'Ahmi, vérifiées en test)

1. **Se placer à la racine exacte du projet** (`Set-Location C:\chemin\projet`) : agy indexe le
   dossier courant et lit automatiquement `.agents/AGENTS.md` à la racine (vérifié : une règle
   écrite dedans est appliquée sans être répétée dans le prompt). Jamais depuis `C:\`, `~` ou `/`.
2. **`.antigravityignore`** : s'il manque à la racine, le créer avant le premier appel :
   ```text
   node_modules/
   .git/
   .venv/
   venv/
   dist/
   build/
   .next/
   __pycache__/
   *.log
   *.lock
   ```
   Mesure sur un projet Node qui a déjà un `.gitignore` : pas de gain sur un appel court
   (6,5 s sans, 7,3 s avec). Utile surtout pour un dossier sans `.gitignore` ou pour des
   recherches dans l'arborescence. Ça ne coûte rien, donc on le garde.
3. **`agy usage`** avant une série de tâches lourdes ou après une erreur de limite (ne consomme rien).
4. **Toujours `-p` / `--print`** (ou le prompt sur stdin) : `agy` seul ouvre l'interface
   interactive et bloque le terminal.
5. **Premier appel en `--output-format json`** : tout le contexte, les contraintes et les fichiers
   ciblés avec `@chemin/fichier` (vérifié : `@src/cfg.ts` est lu directement) dans ce premier prompt.
   Garder le `conversation_id` du JSON.
6. **Appels suivants : `--conversation <id>`** (alias `-r`) sans répéter le contexte. Éviter `-c`
   (« dernière conversation ») si plusieurs tâches tournent en parallèle. Remettre
   `--output-format json` seulement pour suivre les tokens ou diagnostiquer un échec.
7. **Temps et effort** : un appel court prend 4 à 13 s ici (pas 15 à 60 s), une vraie tâche
   bien plus ; prévoir `--print-timeout 180s` ou plus. **L'unité est obligatoire** :
   `--print-timeout 180` est refusé (`missing unit in duration`, code 2).
   `--effort low|medium` ne marche qu'avec un ID de modèle **sans suffixe**
   (`--model gemini-4-neon --effort low`) ; avec `gemini-4-neon-low` ou sans `--model`
   (Orchestrator par défaut), agy renvoie une erreur.

### Permissions en mode `-p` (vérifié avec un réglage strict `toolPermission: request-review`)

| Mode | Écrit des fichiers | Lance des commandes |
|---|---|---|
| `--mode plan` | non (plan dans `~/.gemini/antigravity-cli/brain/<id>/`) | non |
| `--mode accept-edits` | oui | **non** : refus automatique (« headless mode cannot prompt ») |
| `--mode accept-edits --dangerously-skip-permissions` | oui | oui |
| sans `--mode` | oui | oui (constaté même avec le réglage strict) |

Avec les réglages actuels d'Ahmi (`toolPermission: always-proceed`), tout passe sans flag
supplémentaire. Alternative plus fine que `--dangerously-skip-permissions` : une règle
`permissions.allow` dans les réglages, par ex. `command(<cible>)` (suggérée par agy lui-même).
N'utiliser `--dangerously-skip-permissions` que si Ahmi le demande ou dans un dossier jetable.

## Comment l'appeler

Depuis Claude, agy tourne sur le PC Windows d'Ahmi via le MCP shell (`shell__run_command`, PowerShell 5.1)
ou `start_job` pour les longues tâches. Méthode fiable, testée :

```powershell
$OutputEncoding = New-Object System.Text.UTF8Encoding $false   # UTF-8 sans BOM vers agy
Set-Location C:\chemin\du\projet                              # agy travaille dans le dossier courant
@'
Tâche complète, contexte, contraintes, et format de rendu attendu.
'@ | & agy.exe --model gemini-4-neon-medium --output-format json --print-timeout 300s 2>&1
```

Ou le script `C:\Users\Ahmi\Documents\agy-subagent-skill\skills\agy-subagent\scripts\agy-run.ps1`
(vérifie le quota, gère l'encodage, renvoie la réponse ; l'ID de conversation part sur stderr) :
```powershell
.\agy-run.ps1 -Prompt "..." -Model gemini-4-hydrogen-high -Cwd C:\projet -Timeout 600s
.\agy-run.ps1 -PromptFile tache.md -JsonSchema schema.json -Model gemini-4-carbon-low
.\agy-run.ps1 -Prompt "Ajoute maintenant les tests" -Resume <conversation_id>
```

### Pièges Windows (tous constatés en test)
- **Ne pas passer le prompt en argument `-p "..."` s'il contient des guillemets** : PowerShell 5.1
  les casse et agy répond `unexpected argument`. Passer le prompt par **stdin** (here-string `@' '@`).
- **BOM** : sans `$OutputEncoding` UTF-8 *sans BOM*, `--input-format stream-json` échoue
  (`invalid character '\ufeff'`) et les accents peuvent s'abîmer.
- **`--json-schema`** : donner un **chemin de fichier** ; le JSON inline est cassé par PS 5.1.
- Les messages de progression d'agy partent sur stderr : PowerShell les affiche comme
  `NativeCommandError` ; ce n'est pas une erreur, se fier au code de sortie et au JSON.
  Ne pas lancer agy sous `$ErrorActionPreference='Stop'` (la moindre ligne stderr lève une exception).
- Le MCP shell coupe à ~140 s d'attente côté appareil : pour plus long, `start_job` + `job_status`.

## Options utiles (toutes testées)

| Option | Effet |
|---|---|
| `--output-format json` | Une ligne JSON : `conversation_id`, `status` (`SUCCESS`/`ERROR`), `response`, `usage`, `error`, `finished_reason` |
| `--output-format stream-json` | NDJSON : `init` (modèle, outils, permission_mode), `step_update` (deltas), `result` |
| `--json-schema fichier.json` | Sortie validée, renvoyée dans `structured_output` |
| `--input-format stream-json` | Plusieurs tours sur stdin, une ligne par tour : `{"event":"user","message":{"role":"user","content":"..."}}` (exige `--output-format stream-json`) |
| `-r <id>` / `--conversation <id>` | Reprendre une conversation précise (mémoire conservée) |
| `-c` | Reprendre la dernière conversation du dossier |
| `--mode plan` | Ne modifie rien : écrit un plan dans `~/.gemini/antigravity-cli/brain/<id>/implementation_plan.md` et demande confirmation |
| `--sandbox` | Terminal restreint, **sans réseau** (curl échoue) : pour du code non fiable |
| `--add-dir <dossier>` | Donner accès à un dossier hors du dossier courant (répétable) |
| `--print-timeout 300s` | Limite (unité obligatoire) ; au dépassement : code de sortie **3**, `finished_reason: print_timeout`, réponse partielle |
| `--settings fichier.json` | Réglages pour cette session seulement (ex. `{"toolPermission":"request-review"}`) |
| `--project`, `--remote-agent` | Projets et agents distants Antigravity |

Codes de sortie observés : 0 succès, 1 erreur (modèle inconnu, effort invalide…), 2 argument
invalide, 3 timeout.

**Permissions** : voir le tableau du déroulé standard. Toujours fixer le dossier de travail,
`--mode plan` pour une analyse sans modification, `--sandbox` pour couper le réseau, et ne jamais
lancer agy dans un dossier de clés ou d'identifiants, `~/.ssh` ou la racine du disque.

## Capacités vérifiées (08/12/2026)

Réponse texte, JSON, JSON validé par schéma, streaming, multi-tours stdin, reprise de
conversation, `@fichier`, lecture auto de `.agents/AGENTS.md`, lecture/écriture de fichiers et exécution de commandes (création et exécution d'un
script Python), recherche web avec source, accès à un dossier ajouté, mode plan sans écriture,
sandbox sans réseau, sous-agent `invoke_subagent`, création d'image, Claude Opus 5.5 et Sonnet 5.5.
Outils exposés à l'agent : fichiers, `run_command`, `search_web`, `read_url_content`, navigateur
(`browser_*`, captures, JS), `generate_image`, `invoke_subagent`/`define_subagent`, `schedule`,
`manage_task`, `call_mcp_tool`, notebooks.

Autres commandes : `agy models`, `agy usage`, `agy conversations list|clean|compact`,
`agy mcp add|list|…`, `agy plugin list|install|…`, `agy acp` (serveur ACP stdio),
`agy remote-control start|status|stop`, `agy changelog`, `agy update`.

## Bonnes pratiques de délégation

1. Écrire un brief autonome : objectif, dossier, contraintes, critères de fin, format de sortie
   (agy ne voit pas ta conversation).
2. Commencer par `neon-medium` ; monter à `hydrogen-high` pour le raisonnement difficile.
3. Récupérer le `conversation_id` pour itérer avec `-r` au lieu de tout renvoyer.
4. **Vérifier le travail rendu** (diff, tests, sources) avant de le présenter comme fait.
5. Une tâche = un appel. Pas de boucle d'appels courts enchaînés.
6. Dire à Ahmi qu'une partie du travail a été faite par agy et avec quel modèle.
