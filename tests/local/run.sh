#!/usr/bin/env bash
# Tests isolés, avec environnement Python temporaire. Ajouter --keep pour conserver les fichiers.
set -u
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
MODE=${1:-normal}
KEEP=${2:-}
if [ -n "$KEEP" ] && [ "$KEEP" != --keep ]; then echo "Option inconnue : $KEEP" >&2; exit 2; fi
case "$MODE" in normal|corruption|transfert-echec|noeud-indisponible|dependance-manquante|benchmark|all) ;; *) echo "Mode inconnu: $MODE" >&2; exit 2;; esac
WORK=$(mktemp -d "${TMPDIR:-/tmp}/scrapping-local.XXXXXXXX") || exit 1
SCRAPE="$WORK/scraping"; IA="$WORK/ia"
cleanup() {
    trap - EXIT INT TERM
    for pid in "${P1:-}" "${P2:-}"; do
        if [ -n "$pid" ]; then kill "$pid" 2>/dev/null || :; wait "$pid" 2>/dev/null || :; fi
    done
    if [ "$KEEP" = --keep ]; then echo "Fichiers conservés : $WORK"; else rm -rf "$WORK"; echo "Fichiers temporaires supprimés"; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
TEST_PYTHON=${SCRAPPING_TEST_PYTHON:-python3}
if ! "$TEST_PYTHON" -c 'import ssl,sys; sys.exit(not (ssl.OPENSSL_VERSION.startswith("OpenSSL ") and ssl.OPENSSL_VERSION_INFO >= (1,1,1)))' 2>/dev/null; then
    if [ -z "${SCRAPPING_TEST_PYTHON:-}" ] && [ -x /opt/homebrew/bin/python3 ] && /opt/homebrew/bin/python3 -c 'import ssl,sys; sys.exit(not (ssl.OPENSSL_VERSION.startswith("OpenSSL ") and ssl.OPENSSL_VERSION_INFO >= (1,1,1)))'; then
        TEST_PYTHON=/opt/homebrew/bin/python3
    else
        echo 'Python avec OpenSSL 1.1.1 ou plus récent requis (SCRAPPING_TEST_PYTHON).' >&2; exit 1
    fi
fi
"$TEST_PYTHON" -m venv "$WORK/venv" || exit 1
"$WORK/venv/bin/python" -m pip install -q -r "$ROOT/tests/local/requirements.txt" || exit 1
PATH="$WORK/venv/bin:$PATH"; export PATH
mkdir -p "$SCRAPE/script" "$IA/resultats"
cp "$ROOT/main.py" "$ROOT/pipeline.sh" "$ROOT/script.sh" "$ROOT/liens.txt" "$SCRAPE/"
cp "$ROOT"/script/{verifier,lancer,informations,transfert}.sh "$SCRAPE/script/"
cp -R "$ROOT/echo" "$SCRAPE/echo"
cp "$ROOT/script.sh" "$IA/"
cp -R "$ROOT/echo" "$IA/echo"
PORT=$((20000 + $$ % 30000)); CLUSTER="local-test-$$"
printf 'Répertoire isolé : %s\n' "$WORK"
PIPI_LISTEN_PORT="$PORT" PIPI_DIR="$SCRAPE" bash "$SCRAPE/script.sh" scraping --port "$((PORT+1))" --broadcast 127.0.0.1 --cluster "$CLUSTER" > "$WORK/pipi-scraping.log" 2>&1 & P1=$!
PIPI_LISTEN_PORT="$((PORT+1))" PIPI_DIR="$IA" bash "$IA/script.sh" receiver --port "$PORT" --broadcast 127.0.0.1 --cluster "$CLUSTER" > "$WORK/pipi-ia.log" 2>&1 & P2=$!
ready=0
for n in 1 2 3 4 5 6 7 8 9 10; do
    if python3 - "$SCRAPE/pipi" "$IA/pipi" <<'PY'
import json,sys
try:
    states=[json.load(open(p)) for p in sys.argv[1:]]
    assert all(s['ready'] and len(s['nodes']) == 2 for s in states)
    assert states[0]['nodes'][0]['id'] == states[1]['nodes'][0]['id']
except (OSError,ValueError,AssertionError,KeyError): sys.exit(1)
PY
    then ready=1; break; fi
    sleep 1
done
if [ "$ready" != 1 ]; then echo 'Échec découverte UDP locale'; exit 1; fi
echo 'Découverte UDP locale des deux nœuds : OK'
run_pipeline() { (cd "$SCRAPE" && SCRAPPING_LOCAL_TRANSFER=1 SCRAPPING_DEST="$IA/resultats" bash pipeline.sh); }
expect_failure() {
    local expected="$1" log="$2" code
    shift 2
    "$@" > "$log" 2>&1; code=$?
    if [ "$code" -eq 0 ] || ! grep -F "$expected" "$log" >/dev/null; then
        cat "$log"; echo "Échec attendu absent (code $code)"; return 1
    fi
    echo "Échec attendu : code $code, $expected"
}
case "$MODE" in
 normal|all) run_pipeline || exit $? ;;
 benchmark) for repetition in 1 2 3 4 5; do echo "Répétition $repetition/5"; run_pipeline || exit $?; done ;;
esac
if [ "$MODE" = corruption ] || [ "$MODE" = all ]; then
    mv "$SCRAPE/script/transfert.sh" "$SCRAPE/script/transfert-reel.sh"
    cat > "$SCRAPE/script/transfert.sh" <<'SH'
#!/usr/bin/env bash
bash "$(dirname "$0")/transfert-reel.sh" "$@" || exit $?
printf 'corruption\n' >> "$SCRAPPING_DEST/$(basename "$1")/Composanto.xlsx"
SH
    expect_failure 'computed checksum did NOT match' "$WORK/corruption.log" run_pipeline || exit 1
    if grep -F 'Pipeline terminé et validé' "$WORK/corruption.log" >/dev/null; then echo 'Pipeline poursuivi après corruption'; exit 1; fi
    mv "$SCRAPE/script/transfert-reel.sh" "$SCRAPE/script/transfert.sh"
fi
if [ "$MODE" = transfert-echec ] || [ "$MODE" = all ]; then
    SCRAPPING_DEST=/dev/null/impossible
    export SCRAPPING_DEST
    run_transfer_failure() { (cd "$SCRAPE" && SCRAPPING_LOCAL_TRANSFER=1 SCRAPPING_DEST=/dev/null/impossible bash pipeline.sh); }
    expect_failure 'Not a directory' "$WORK/transfert-echec.log" run_transfer_failure || exit 1
    if grep -F '[8/8]' "$WORK/transfert-echec.log" >/dev/null; then echo 'Pipeline poursuivi après échec de transfert'; exit 1; fi
fi
if [ "$MODE" = noeud-indisponible ] || [ "$MODE" = all ]; then
    kill "$P2"; wait "$P2" 2>/dev/null || :; P2=''; sleep 10
    expect_failure "réseau indisponible" "$WORK/noeud.log" run_pipeline || exit 1
    echo 'Nœud indisponible détecté : OK'
fi
if [ "$MODE" = dependance-manquante ] || [ "$MODE" = all ]; then
    mkdir -p "$WORK/bin"
    cat > "$WORK/bin/python3" <<'SH'
#!/usr/bin/env bash
exit 1
SH
    chmod +x "$WORK/bin/python3"
    run_missing() { (cd "$SCRAPE" && PATH="$WORK/bin:$PATH" SCRAPPING_LOCAL_TRANSFER=1 SCRAPPING_DEST="$IA/resultats" bash pipeline.sh); }
    expect_failure "manquant" "$WORK/dependance.log" run_missing || exit 1
    echo 'Dépendance manquante détectée : OK'
fi
