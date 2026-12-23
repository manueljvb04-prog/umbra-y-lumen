#!/bin/sh
# Lanza todas las pruebas en paralelo. Uso: sh tests/run.sh [ruta a godot]
cd "$(dirname "$0")/.." || exit 1
G=${1:-godot}
out=$(mktemp -d); pids=""
for t in "rules" "new" "training" "frames" "trials" "arcade" "luck" "extras" "tower" "climb 1 6" "climb 2 6" "chaos" "chaos 1" "boss 1" "flow" "net 1" "net 2" "lobby host" "lobby join" "soak 1 1" "soak 1 2" "soak 2 1" "soak 2 2" "soak 1 3" "soak 1 4" "soak 1 5" "soak 2 5" "soak 1 6" "soak 1 7" "soak 1 8" "soak 2 8" "soak 1 9" "mail" "alive"; do
  n=$(echo "$t" | tr ' ' '_')
  # La sala mide tiempos reales, así que no puede ir acelerada.
  case $t in lobby*) speed="";; *) speed="--fixed-fps 60";; esac
  timeout 100 "$G" --headless $speed --path . res://tests/tests.tscn -- $t >"$out/$n" 2>&1 & pids="$pids $!:$n"
done
rc=0
for p in $pids; do wait "${p%%:*}" || { rc=1; echo "FALLA ${p##*:}"; }; grep -q "SCRIPT ERROR" "$out/${p##*:}" && { rc=1; echo "FALLA ${p##*:}: error interno"; }; cat "$out/${p##*:}" | grep -v '^$' | grep -v '^Godot Engine'; done
rm -r "$out"; exit $rc
