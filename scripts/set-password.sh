#!/usr/bin/env bash
# Define o usuário e a senha de acesso ao app, aplica a mudança e testa o login.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "Crie o .env a partir do .env.example primeiro." >&2; exit 1; }

while true; do
  read -rp "Usuário: " user
  [[ "$user" =~ ^[A-Za-z0-9._@+-]+$ ]] && break
  echo "  ✗ Use só letras sem acento, números e . _ @ + - (sem espaços). Tente de novo."
done

echo "A senha não aparece enquanto você digita."
while true; do
  IFS= read -rsp "Senha (mínimo 12 caracteres): " pass; echo
  if [ "${#pass}" -lt 12 ]; then
    echo "  ✗ Senha curta: ${#pass} caracteres, o mínimo é 12. Tente de novo."; continue
  fi
  IFS= read -rsp "Repita a senha: " again; echo
  [ "$pass" = "$again" ] && break
  echo "  ✗ As senhas não conferem. Tente de novo."
done

echo "Aplicando..."
# A senha vai por stdin para não aparecer na lista de processos.
hash=$(printf '%s' "$pass" | docker run --rm -i httpd:2-alpine htpasswd -niB "$user" | head -n1 | cut -d: -f2-)
[ -n "$hash" ] || { echo "✗ Falha ao gerar o hash; nada foi alterado." >&2; exit 1; }

umask 077
{ grep -vE '^AUTH_(USER|HASH)=' .env; printf "AUTH_USER=%s\nAUTH_HASH='%s'\n" "$user" "$hash"; } > .env.tmp
mv .env.tmp .env
docker compose up -d

url="https://$(grep '^DOMAIN=' .env | cut -d= -f2-)/"
escaped=${pass//\\/\\\\}; escaped=${escaped//\"/\\\"}
echo "Testando o login..."
for _ in $(seq 20); do
  code=$(printf 'user = "%s:%s"\n' "$user" "$escaped" | curl -s -o /dev/null -m 10 -w '%{http_code}' -K - "$url" || true)
  if [ "$code" = 200 ]; then
    echo "✓ SENHA SALVA. Entre em $url com o usuário: $user"
    exit 0
  fi
  sleep 2
done
echo "✗ A senha foi salva, mas o teste de login falhou (HTTP $code)." >&2
exit 1
