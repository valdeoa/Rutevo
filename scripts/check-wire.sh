#!/usr/bin/env bash
# check-wire.sh - invariante de wire de Rutevo.
#
# Rutevo no tiene generador versionado: el HTML sale de la exportacion de Claude
# Design y los bloques rt-* se inyectan en sesion. Este script comprueba que esos
# bloques siguen PRESENTES y BYTE-IDENTICOS en todas las paginas.
#
# Correr SIEMPRE despues de regenerar cualquier HTML y antes de commitear:
#     bash scripts/check-wire.sh
#
# Sale 0 si todo esta en verde, 1 si algun bloque falta o difiere.
#
# Nota: rt-guard no lleva marcadores de comentario (no se toca), asi que se
# delimita por su etiqueta <script id="rt-guard"> ... </script>.

set -u
cd "$(dirname "$0")/.." || exit 1

APP='agenda.html agenda-estado.html incidencias.html gestionar-incidencia.html clientes-plantillas.html pedidos-entrantes.html panel-estados.html'
OCHO="$APP login.html"

VACIO='d41d8cd98f00b204e9800998ecf8427e'   # md5 de la cadena vacia = el rango no existe
fallo=0

hash_stdin() {
  if command -v md5sum >/dev/null 2>&1; then md5sum | cut -d' ' -f1
  else md5 -q
  fi
}

# comprueba <nombre> <patron-sed-inicio> <patron-sed-fin> <marca-grep> <ficheros...>
comprueba() {
  nombre="$1"; ini="$2"; fin="$3"; marca="$4"; shift 4
  echo "--- $nombre ---"
  ref=''
  for f in "$@"; do
    if [ ! -f "$f" ]; then
      printf '  %-26s FALTA (no existe el fichero)\n' "$f"; fallo=1; continue
    fi
    if ! grep -qF -- "$marca" "$f"; then
      printf '  %-26s FALTA\n' "$f"; fallo=1; continue
    fi
    h=$(sed -n "/$ini/,/$fin/p" "$f" | hash_stdin)
    if [ "$h" = "$VACIO" ]; then
      printf '  %-26s FALTA (rango vacio)\n' "$f"; fallo=1; continue
    fi
    if [ -z "$ref" ]; then ref="$h"; fi
    if [ "$h" = "$ref" ]; then
      printf '  %-26s OK        %s\n' "$f" "$h"
    else
      printf '  %-26s DISTINTO  %s  (esperado %s)\n' "$f" "$h" "$ref"
      fallo=1
    fi
  done
}

echo "check-wire - $(pwd)"
echo

comprueba 'rt-guard (7 paginas de app)' \
  '<script id="rt-guard">' '<\/script>' '<script id="rt-guard">' $APP
echo
comprueba 'rt-pwa (8 paginas: 7 app + login)' \
  '<!-- rt-pwa -->' '<!-- \/rt-pwa -->' '<!-- rt-pwa -->' $OCHO
echo
comprueba 'rt-install (7 paginas de app)' \
  '<!-- rt-install -->' '<!-- \/rt-install -->' '<!-- rt-install -->' $APP
echo

if [ "$fallo" -eq 0 ]; then
  echo 'VERDE: los tres bloques estan en todas sus paginas y son byte-identicos.'
  exit 0
fi
echo 'ROJO: hay bloques que faltan o difieren. NO commitear sin arreglarlo.'
exit 1
