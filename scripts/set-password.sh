#!/usr/bin/env bash
# Define o usuário e a senha de acesso ao app e aplica a mudança.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "Crie o .env a partir do .env.example primeiro." >&2; exit 1; }

read -rp "Usuário: " user
[[ "$user" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "Use só letras, números, ponto, _ ou -." >&2; exit 1; }
read -rsp "Senha (mínimo 12 caracteres): " pass; echo
read -rsp "Repita a senha: " again; echo
[ "$pass" = "$again" ] || { echo "As senhas não conferem." >&2; exit 1; }
[ "${#pass}" -ge 12 ] || { echo "Senha curta demais." >&2; exit 1; }

# A senha vai por stdin para não aparecer na lista de processos.
hash=$(printf '%s' "$pass" | docker run --rm -i httpd:2-alpine htpasswd -niB "$user" | head -n1 | cut -d: -f2-)
[ -n "$hash" ] || { echo "Falha ao gerar o hash." >&2; exit 1; }

umask 077
{ grep -vE '^AUTH_(USER|HASH)=' .env; printf "AUTH_USER=%s\nAUTH_HASH='%s'\n" "$user" "$hash"; } > .env.tmp
mv .env.tmp .env
docker compose up -d
echo "Pronto: acesso atualizado."
