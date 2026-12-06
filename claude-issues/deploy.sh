#!/usr/bin/env bash
# Installe / met à jour le workflow claude-issues.yml dans tous les dépôts actifs
# des trois organisations. Sans effet si le fichier est déjà à jour.
# Le message de commit contient [skip ci] : aucun workflow de release ne se déclenche.
set -uo pipefail
ORGS="${ORGS:-maison-graciet ocade-graciet-system ocade-graciet-sites}"
SRC="$(cd "$(dirname "$0")" && pwd)/claude-issues.yml"
DEST=".github/workflows/claude-issues.yml"
B64=$(base64 < "$SRC" | tr -d '\n')
ok=0; same=0; ko=0
for org in $ORGS; do
  for repo in $(gh repo list "$org" --limit 500 --no-archived --json name -q '.[].name'); do
    r="$org/$repo"
    branch=$(gh api "repos/$r" -q .default_branch 2>/dev/null)
    [ -z "$branch" ] && { echo "SAUTÉ (vide) $r"; continue; }
    cur=$(gh api "repos/$r/contents/$DEST?ref=$branch" 2>/dev/null)
    sha=$(echo "$cur" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("sha",""))' 2>/dev/null)
    old=$(echo "$cur" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("content","").replace("\n",""))' 2>/dev/null)
    if [ -n "$sha" ] && [ "$(echo "$old" | base64 -d 2>/dev/null)" = "$(cat "$SRC")" ]; then same=$((same+1)); continue; fi
    args=(-X PUT "repos/$r/contents/$DEST" -f branch="$branch" -f content="$B64"
          -f message="ci: Claude développe automatiquement les issues [skip ci]")
    [ -n "$sha" ] && args+=(-f sha="$sha")
    if gh api "${args[@]}" >/dev/null 2>/tmp/claude-deploy-err; then echo "OK $r"; ok=$((ok+1))
    else echo "ÉCHEC $r : $(head -c 200 /tmp/claude-deploy-err)"; ko=$((ko+1)); fi
  done
done
echo "Installés/mis à jour : $ok · déjà à jour : $same · échecs : $ko"
