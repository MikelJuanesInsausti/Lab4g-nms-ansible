#!/usr/bin/env bash
# Crea (o rehace) group_vars/all/vault.yml cifrado, sin editor.
# - Pide la contraseña del admin del NMS (no se muestra al teclear).
# - Genera aleatoriamente el resto de secretos.
# - Cifra con la contraseña del vault guardada en ~/.vault_pass_lab4g
#   (o la ruta de la variable VAULT_PASS_FILE).
set -euo pipefail

cd "$(dirname "$0")/.."
VAULT_FILE="group_vars/all/vault.yml"
PASS_FILE="${VAULT_PASS_FILE:-$HOME/.vault_pass_lab4g}"

if [[ ! -s "$PASS_FILE" ]]; then
  echo "No existe $PASS_FILE. Créalo antes con:" >&2
  echo "  read -rsp 'Vault password: ' p && printf '%s\n' \"\$p\" > ~/.vault_pass_lab4g && chmod 600 ~/.vault_pass_lab4g && unset p" >&2
  exit 1
fi

if [[ -f "$VAULT_FILE" ]] && \
   ansible-vault view --vault-password-file "$PASS_FILE" "$VAULT_FILE" 2>/dev/null | grep -q '^vault_'; then
  read -rp "$VAULT_FILE ya tiene contenido. ¿Sobrescribir? [s/N] " r
  [[ "$r" == [sS] ]] || { echo "Cancelado."; exit 0; }
fi

read -rsp 'Contraseña del admin del NMS: ' nms1; echo
read -rsp 'Repítela: ' nms2; echo
[[ -n "$nms1" && "$nms1" == "$nms2" ]] || { echo "No coinciden o está vacía." >&2; exit 1; }

gen() { openssl rand -base64 24 | tr -d '/+=' | cut -c1-24; }

# Escapa comillas dobles y barras para YAML entre comillas
esc() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; }

umask 077
{
  printf 'vault_nms_admin_password: "%s"\n' "$(esc "$nms1")"
  printf 'vault_grafana_admin_password: "%s"\n' "$(gen)"
  printf 'vault_sas_admin_password: "%s"\n' "$(gen)"
  printf 'vault_genieacs_jwt_secret: "%s"\n' "$(gen)$(gen)"
  printf 'vault_radio_credentials_key: "%s"\n' "$(gen)$(gen)"
} | ansible-vault encrypt --vault-password-file "$PASS_FILE" --output "$VAULT_FILE" -
unset nms1 nms2

echo "OK: $VAULT_FILE creado y cifrado."
