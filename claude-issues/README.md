# Claude développe automatiquement les issues

Source unique du workflow installé dans tous les dépôts actifs de **maison-graciet**,
**ocade-graciet-system** et **ocade-graciet-sites**.

| Fichier | Rôle |
|---|---|
| `claude-issues.yml` | Le workflow (copié dans `.github/workflows/` de chaque dépôt) |
| `deploy.sh` | Installe ou met à jour le workflow partout (commit `[skip ci]`, aucune release) |
| `ajouter-secrets.sh` | À lancer par Valentin : enregistre les secrets dans chaque dépôt |

## Fonctionnement
1. Une issue est ouverte par un membre (ou par `bot-ocade-fusion`) → Claude la lit.
2. Demande claire → branche `claude/issue-N-…`, développement, tests, PR vers la branche
   par défaut, relecteur `valentincharrier`.
3. Demande ambiguë → commentaire avec questions + label `claude:question` ; la réponse
   (commentaire d'un membre) relance Claude.
4. CI en échec → Claude lit le log, corrige, repousse (3 tentatives).
5. Fin → e-mail de récap (lien de la PR + ce qui a été fait, comment vérifier).
6. Claude ne fusionne jamais. `@claude` dans une PR = demande de retouche.

Exclure une issue : label `no-claude`. Relancer : onglet Actions → « Claude - issues
automatiques » → Run workflow → numéro d'issue.

## Secrets (par dépôt : plan Free)
`CLAUDE_CODE_OAUTH_TOKEN` (abonnement Claude, jamais de clé d'API), `SMTP_URL`, `NOTIFY_EMAIL`.

## Nouveau dépôt
Relancer `deploy.sh` puis `ajouter-secrets.sh`.
