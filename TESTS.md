# Rapport de tests — agy 1.5.25, Windows 11 (PowerShell 5.1), 08/12/2026

Compte Google personnel. Quotas au départ : Gemini 97 % hebdo / 100 % 5 h ; Claude-GPT 40 % hebdo / 80 % 5 h.
Appels volontairement courts pour économiser le quota.

| # | Test | Commande (résumé) | Résultat |
|---|---|---|---|
| 1 | Texte simple | `-p` + `gemini-4-neon-low` | OK, 6,6 s |
| 2 | Sortie JSON | `--output-format json`, `gemini-4-hydrogen-low` | OK (`conversation_id`, `status`, `response`, `usage`) |
| 3 | Schéma JSON inline | `--json-schema '{...}'` | Échec : PS 5.1 casse les guillemets |
| 3b | Schéma JSON fichier | `--json-schema schema.json`, `gemini-4-carbon-low` | OK, `structured_output` = `{capitale: Paris, population_millions: 68.4}` |
| 4 | Streaming | `--output-format stream-json` | OK : événements `init`, `step_update`, `result` |
| 5 | Prompt via stdin | `'...' \| agy` | OK |
| 6 | Reprise par ID | `-r <conversation_id>` | OK, mémoire conservée |
| 7 | Reprise dernière | `-c` | OK |
| 8 | Prompt avec guillemets en `-p` | | Échec `unexpected argument` (exit 2) → passer par stdin |
| 8b | Écrire + exécuter | stdin, `gemini-4-neon-medium` | OK, `hello.py` créé et exécuté |
| 9 | Mode plan | `--mode plan` | OK, aucun fichier écrit, plan dans `brain/<id>/` |
| 10 | Sandbox | `--sandbox` | OK, commandes locales OK, réseau bloqué (curl 000) |
| 11 | Effort + modèle suffixé | `--model gemini-4-hydrogen-medium --effort low` | Erreur de conflit |
| 11b | Effort + modèle de base | `--model gemini-4-hydrogen --effort low` + recherche web | OK, réponse sourcée |
| 11c | Effort sans modèle | défaut Orchestrator | Erreur : effort non supporté |
| 12 | Claude Sonnet 5.5 | `claude-sonnet-5-5-low` | OK |
| 13 | Orchestrator | `gemini-pro-orchestrator-neon` | OK |
| 14 | Dossier additionnel | `--add-dir` | OK |
| 15 | Multi-tours stdin | `--input-format stream-json` | OK avec `{"event":"user","message":{"role":"user","content":"..."}}` et UTF-8 sans BOM |
| 16 | Sous-agent | `invoke_subagent` | OK (sous-agent de type research) |
| 17 | Accents | stdin UTF-8 | OK |
| 18 | Image | « génère cercle.png » | OK, PNG créé |
| 19 | Claude Opus 5.5 | `claude-opus-5-5-low` | OK |
| 20 | Modèle inconnu | `--model gemini-9-foo` | exit 1, liste des modèles valides |
| 21 | Timeout | `--print-timeout 3s` | exit 3, `finished_reason: print_timeout` |
| 22 | `--mode` et permissions | accept-edits / auto / plan | `permission_mode` reste `always-proceed` (réglage utilisateur) |
| 23 | `--settings` toolPermission | `request-review` accepté, `ask`/autres refusés | En mode `-p`, les outils s'exécutent quand même |

## Deuxième série : consignes du .md d'Ahmi (08/12/2026, soir)

| # | Consigne testée | Résultat |
|---|---|---|
| U0 | `--print-timeout 180` (sans unité) | Refusé : `missing unit in duration` (exit 2). Il faut `180s` |
| U1 | `@src/cfg.ts` dans le prompt + `.agents/AGENTS.md` à la racine | OK : fichier lu, règle d'AGENTS.md appliquée automatiquement |
| U2 | `--model gemini-4-neon --effort low` | OK (effort accepté avec un ID sans suffixe) |
| U3a | Réglage strict, sans `--mode` | Fichier écrit et commande lancée |
| U3b | Réglage strict, `--mode accept-edits` | Fichier écrit, commande refusée automatiquement (« headless mode cannot prompt ») |
| U3c | Réglage strict, `--mode plan` | Rien d'écrit ni lancé, plan produit |
| U4 | Réglage strict, `accept-edits` + `--dangerously-skip-permissions` | Commande lancée |
| U5 | `.antigravityignore` sur un projet Node avec `.gitignore` | 6,5 s sans, 7,3 s avec : pas de gain mesurable sur un appel court |
| U6 | Durée d'un appel court | 4 à 13 s observés (pas 15 à 60 s) |

## Troisième série : audit contre la doc officielle (08/12/2026)

| # | Point de la doc | Résultat |
|---|---|---|
| V1 | Règles `permissions.allow`/`deny` par `--settings`, regex pleine ligne sous Windows | OK : `hostname` autorisé, `whoami` refusé par la règle |
| V2 | `--json-schema integer` (type nu, annoncé par la doc) | Refusé en 1.5.25 (`schema is not valid JSON`) |
| V3 | Refus silencieux en headless | `status: SUCCESS`, exit 0, `response` vide, champ `denied_actions` rempli, explication sur stderr |
| V4 | `agy-run.ps1` sur un refus silencieux | Code 4 et message clair (voir script) |

Non testé volontairement : `--dangerously-skip-permissions` (inutile vu les réglages),
`remote-control start` (expose la machine), installation de plugins/MCP (modifie la config),
génération en masse (quota).
