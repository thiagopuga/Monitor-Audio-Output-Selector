#!/bin/bash
# Coloca bkp_init.lua em uso no Hammerspoon e guarda a configuração anterior.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
FOLDER="${HAMMERSPOON_DIR:-$HOME/.hammerspoon}"
CURRENT="$FOLDER/init.lua"

usage() {
  cat <<EOF
Uso: $0 [--check | --replace]
Sem opções: testa bkp_init.lua, guarda a configuração em uso, instala a nova e reabre o Hammerspoon.
--check: só diz se a configuração em uso é a mesma daqui, uma versão anterior ou outra.
--replace: instala mesmo que a configuração em uso não seja uma versão deste projeto.
EOF
}

MODE="${1:-}"
if (( $# > 1 )) || [[ -n "$MODE" && "$MODE" != "--check" && "$MODE" != "--replace" ]]; then
  if [[ "$MODE" == "--help" ]]; then usage; exit 0; fi
  usage >&2
  exit 2
fi

# Uma configuração feita à mão nunca passou pelo Git deste projeto.
if [[ ! -e "$CURRENT" ]]; then
  STATE=ausente
elif cmp -s "$CURRENT" bkp_init.lua; then
  STATE=igual
elif git cat-file -e "$(git hash-object "$CURRENT")" 2>/dev/null; then
  STATE=anterior
else
  STATE=outra
fi

case "$STATE" in
  igual) echo "A configuração em uso já é igual a bkp_init.lua. Nada mudou."; exit 0 ;;
  ausente) echo "Não há configuração em uso em $CURRENT." ;;
  anterior) echo "A configuração em uso é uma versão anterior deste projeto." ;;
  outra) echo "A configuração em uso não é uma versão deste projeto. Compare com: diff \"$CURRENT\" bkp_init.lua" ;;
esac
if [[ "$MODE" == "--check" ]]; then exit 0; fi
if [[ "$STATE" == outra && "$MODE" != "--replace" ]]; then
  echo "Nada mudou. Para substituir mesmo assim, use --replace; a configuração atual será guardada." >&2
  exit 3
fi

if ! python3 -B Tests/run.py; then
  echo "O teste falhou. Nada mudou." >&2
  exit 4
fi

mkdir -p "$FOLDER"
SAVED=
if [[ -e "$CURRENT" ]]; then
  SAVED="$FOLDER/init-$(date +%Y%m%d-%H%M%S).lua"
  cp -pn "$CURRENT" "$SAVED"
  if ! cmp -s "$CURRENT" "$SAVED"; then
    echo "Não foi possível guardar a configuração anterior. Nada mudou." >&2
    exit 5
  fi
fi
# A troca é feita de uma vez: o Hammerspoon nunca lê um arquivo pela metade.
cp bkp_init.lua "$CURRENT.novo"
mv -f "$CURRENT.novo" "$CURRENT"
echo "Configuração instalada em $CURRENT."
if [[ -n "$SAVED" ]]; then
  echo "A anterior está em $SAVED. Para voltar, copie esse arquivo para $CURRENT e reabra o Hammerspoon."
fi

# As escolhas do menu ficam nas preferências do Hammerspoon e continuam valendo.
if pgrep -xq Hammerspoon; then
  pkill -x Hammerspoon
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    pgrep -xq Hammerspoon || break
    sleep 0.5
  done
fi
if open -g -a Hammerspoon; then
  echo "Hammerspoon reaberto."
else
  echo "Abra o Hammerspoon para a configuração valer." >&2
  exit 6
fi
