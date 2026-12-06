#!/usr/bin/env bash
# À lancer par Valentin dans son terminal. Demande les valeurs (saisie masquée),
# envoie un e-mail de test, puis enregistre les secrets dans chaque dépôt actif
# (plan GitHub Free : les secrets d'organisation ne sont pas lus par les dépôts privés).
# Les valeurs ne sont écrites nulle part sur le disque.
set -uo pipefail
ORGS="${ORGS:-maison-graciet ocade-graciet-system ocade-graciet-sites}"
echo "1/6 Jeton Claude (résultat de « claude setup-token », commence par sk-ant-oat) :"; read -rs CLAUDE_TOKEN; echo
echo "2/6 Serveur SMTP (ex. smtp.ionos.fr) :"; read -r SMTP_HOST
echo "3/6 Port SMTP (465 = SSL, 587 = STARTTLS) [465] :"; read -r SMTP_PORT; SMTP_PORT=${SMTP_PORT:-465}
echo "4/6 Adresse e-mail expéditrice (identifiant SMTP) :"; read -r SMTP_USER
echo "5/6 Mot de passe de cette boîte :"; read -rs SMTP_PASS; echo
echo "6/6 Adresse qui reçoit les récaps :"; read -r NOTIFY
for v in CLAUDE_TOKEN SMTP_HOST SMTP_USER SMTP_PASS NOTIFY; do
  if [ -z "${!v}" ]; then echo "❌ Une réponse est vide (${v}). Relance le script et réponds aux 6 questions."; exit 1; fi
done
case "${CLAUDE_TOKEN}" in sk-ant-oat*) ;; *) echo "❌ Le jeton doit commencer par sk-ant-oat (résultat de « claude setup-token »)."; exit 1;; esac
SMTP_URL=$(SMTP_USER="${SMTP_USER}" SMTP_PASS="${SMTP_PASS}" SMTP_HOST="${SMTP_HOST}" SMTP_PORT="${SMTP_PORT}" python3 -c '
import os, urllib.parse as u
e = os.environ
sch = "smtps" if e["SMTP_PORT"] == "465" else "smtp"
print(sch + "://" + u.quote(e["SMTP_USER"], safe="") + ":" + u.quote(e["SMTP_PASS"], safe="") + "@" + e["SMTP_HOST"] + ":" + e["SMTP_PORT"])')
echo "Envoi d'un e-mail de test à ${NOTIFY}…"
if ! SMTP_URL="${SMTP_URL}" NOTIFY="${NOTIFY}" python3 -c '
import os,smtplib,ssl,urllib.parse as up
from email.message import EmailMessage
u=up.urlparse(os.environ["SMTP_URL"]); user=up.unquote(u.username); ctx=ssl.create_default_context()
s=smtplib.SMTP_SSL(u.hostname,u.port,context=ctx) if u.scheme=="smtps" else smtplib.SMTP(u.hostname,u.port)
u.scheme=="smtps" or s.starttls(context=ctx)
s.login(user,up.unquote(u.password))
m=EmailMessage(); m["Subject"]="[Claude] Test des récaps automatiques"; m["From"]=f"Claude Ocade <{user}>"; m["To"]=os.environ["NOTIFY"]
m.set_content("Si tu lis ceci, les e-mails de récap fonctionnent."); s.send_message(m); s.quit()'; then
  echo "❌ L'e-mail de test a échoué : vérifie serveur, port, identifiant et mot de passe, puis relance."; exit 1
fi
echo "✅ E-mail de test envoyé. Enregistrement des secrets dans les dépôts…"
n=0; ko=0
for org in ${ORGS}; do
  for repo in $(gh repo list "${org}" --limit 500 --no-archived --json name -q '.[].name'); do
    r="${org}/${repo}"
    if printf %s "${CLAUDE_TOKEN}" | gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo "${r}" >/dev/null 2>&1 \
      && printf %s "${SMTP_URL}" | gh secret set SMTP_URL --repo "${r}" >/dev/null 2>&1 \
      && printf %s "${NOTIFY}" | gh secret set NOTIFY_EMAIL --repo "${r}" >/dev/null 2>&1; then
      n=$((n+1)); printf "."
    else ko=$((ko+1)); echo; echo "ÉCHEC ${r}"; fi
  done
done
echo; echo "✅ Secrets enregistrés dans ${n} dépôts (${ko} échecs)."
unset CLAUDE_TOKEN SMTP_PASS SMTP_URL
