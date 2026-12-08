# agy-subagent-skill

Skill pour Claude (Claude Code, Cowork, claude.ai) qui délègue des tâches complètes au
sous-agent **Google Antigravity** (`agy`, CLI officielle) avec le compte Google de l'utilisateur :
Gemini 4 Neon / Hydrogen / Carbon, Orchestrators, Claude Opus 5.5 et Sonnet 5.5.

- [`skills/agy-subagent/SKILL.md`](skills/agy-subagent/SKILL.md) : le skill (modèles, options, pièges Windows, règles d'usage).
- [`skills/agy-subagent/scripts/agy-run.ps1`](skills/agy-subagent/scripts/agy-run.ps1) : lanceur PowerShell (quota, encodage UTF-8, JSON).
- [`TESTS.md`](TESTS.md) : rapport des tests réalisés le 08/12/2026 avec agy 1.5.25.

## Installation

Claude Code :
```powershell
git clone https://github.com/Yormede/agy-subagent-skill
Copy-Item -Recurse agy-subagent-skill\skills\agy-subagent $env:USERPROFILE\.claude\skills\
```

## Comment le skill est utilisé

Le skill ne s'exécute pas tout seul : c'est un mode d'emploi que Claude charge quand la demande
correspond à sa description (déléguer à agy, « demande à Gemini », deuxième avis, audit…).
Claude lance alors `agy` sur le PC où il est installé, dans le dossier du projet, lit le JSON
rendu, vérifie le travail et le présente en disant ce qu'agy a fait.

- **Claude Code sur le PC** : copier `skills/agy-subagent` dans `~/.claude/skills/`.
- **claude.ai, Cowork, projets** : enregistrer le skill depuis la carte proposée ; Claude appelle
  agy à travers l'outil shell du PC connecté.

## Conditions d'utilisation

Conçu pour rester dans la Section 6 des conditions d'Antigravity (révision de décembre 2026) :
appel de la CLI officielle non modifiée comme sous-agent, sans réutiliser ses jetons, sans proxy
de modèle brut, sans partage de compte, en respectant les quotas. Voir https://antigravity.google/terms.
