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
| `--print-timeout 300s` | Limite ; au dépassement : code de sortie **3**, `finished_reason: print_timeout`, réponse partielle |
| `--settings fichier.json` | Réglages pour cette session seulement (ex. `{"toolPermission":"request-review"}`) |
| `--project`, `--remote-agent` | Projets et agents distants Antigravity |

Codes de sortie observés : 0 succès, 1 erreur (modèle inconnu, effort invalide…), 2 argument
invalide, 3 timeout.

**Permissions** : en mode `-p`, les réglages d'Ahmi (`toolPermission: always-proceed`) font que
l'agent **écrit des fichiers et lance des commandes sans demander**, même avec `request-review`.
Donc : toujours fixer le dossier de travail, utiliser `--mode plan` pour une analyse sans
modification, `--sandbox` pour isoler le réseau, et ne jamais le lancer dans un dossier sensible
(dossiers de clés ou d'identifiants, `~/.ssh`, racine du disque) sans raison.

## Capacités vérifiées (08/12/2026)

Réponse texte, JSON, JSON validé par schéma, streaming, multi-tours stdin, reprise de
conversation, lecture/écriture de fichiers et exécution de commandes (création et exécution d'un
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
