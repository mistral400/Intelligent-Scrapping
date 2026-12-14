#!/usr/bin/env bash
# Tests isolés, avec environnement Python temporaire. Ajouter --keep pour conserver les fichiers.
set -u
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
MODE=${1:-normal}
KEEP=${2:-}
if [ -n "$KEEP" ] && [ "$KEEP" != --keep ]; then echo "Option inconnue : $KEEP" >&2; exit 2; fi
case "$MODE" in normal|corruption|transfert-echec|noeud-indisponible|dependance-manquante|pipi-dir|benchmark|all) ;; *) echo "Mode inconnu: $MODE" >&2; exit 2;; esac
WORK=$(mktemp -d "${TMPDIR:-/tmp}/scrapping-local.XXXXXXXX") || exit 1
SCRAPE="$WORK/scraping"; IA="$WORK/ia"
REG_SCRAPE="$WORK/state-scraping"; REG_IA="$WORK/state-receiver"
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
TEST_BASE_PYTHON=$("$TEST_PYTHON" -c 'import sys; print(sys.executable)') || exit 1
"$TEST_PYTHON" -m venv "$WORK/venv" || exit 1
"$WORK/venv/bin/python" -m pip install -q -r "$ROOT/tests/local/requirements.txt" || exit 1
PATH="$WORK/venv/bin:$PATH"; export PATH
mkdir -p "$SCRAPE/script" "$IA/resultats" "$REG_SCRAPE" "$REG_IA"
cp "$ROOT/main.py" "$ROOT/pipeline.sh" "$ROOT/script.sh" "$ROOT/liens.txt" "$SCRAPE/"
cp "$ROOT"/script/{verifier,lancer,informations,transfert}.sh "$SCRAPE/script/"
cp -R "$ROOT/echo" "$SCRAPE/echo"
cp "$ROOT/script.sh" "$IA/"
cp -R "$ROOT/echo" "$IA/echo"
PORT=$((20000 + $$ % 30000)); CLUSTER="local-test-$$"
printf 'Répertoire isolé : %s\n' "$WORK"
PIPI_LISTEN_PORT="$PORT" PIPI_DIR="$REG_SCRAPE" bash "$SCRAPE/script.sh" scraping --port "$((PORT+1))" --broadcast 127.0.0.1 --cluster "$CLUSTER" > "$WORK/pipi-scraping.log" 2>&1 & P1=$!
PIPI_LISTEN_PORT="$((PORT+1))" PIPI_DIR="$REG_IA" bash "$IA/script.sh" receiver --port "$PORT" --broadcast 127.0.0.1 --cluster "$CLUSTER" > "$WORK/pipi-receiver.log" 2>&1 & P2=$!
ready=0
for n in 1 2 3 4 5 6 7 8 9 10; do
    if python3 - "$REG_SCRAPE/pipi" "$REG_IA/pipi" <<'PY'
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
if [ -e "$SCRAPE/pipi" ] || [ -e "$IA/pipi" ]; then
    echo 'Le registre PIPI a été écrit dans le dépôt au lieu du chemin personnalisé' >&2
    exit 1
fi
echo 'Registres PIPI hors des répertoires de projet : OK'
run_pipeline() { (cd "$SCRAPE" && PIPI_DIR="$REG_SCRAPE" SCRAPPING_LOCAL_TRANSFER=1 SCRAPPING_DEST="$IA/resultats" bash pipeline.sh); }
expect_failure() {
    local expected="$1" log="$2" code
    shift 2
    "$@" > "$log" 2>&1; code=$?
    if [ "$code" -eq 0 ] || ! grep -F "$expected" "$log" >/dev/null; then
        cat "$log"; echo "Échec attendu absent (code $code)"; return 1
    fi
    echo "Échec attendu : code $code, $expected"
}
test_pi_launcher_pipi_dir() {
    local launch_dir="$WORK/pi-launcher" registry="$WORK/state-pi-launcher" expected="$WORK/pi-launcher-pipi-dir.txt" launch_real n
    kill "$P1"; wait "$P1" 2>/dev/null || :; P1=''
    mkdir -p "$launch_dir"
    launch_real=$(cd "$launch_dir" && pwd)
    mkdir -p "$launch_dir/.venv/bin"
    ln -s "$TEST_BASE_PYTHON" "$launch_dir/.venv/bin/python3"
    cp "$ROOT/pi.bash" "$ROOT/script.sh" "$launch_dir/"
    cp -R "$ROOT/echo" "$launch_dir/echo"
    cat > "$launch_dir/pipeline.sh" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$PIPI_DIR" "$PATH" "$PIPI_PORT" "$PIPI_LISTEN_PORT" \
    "$PIPI_CLUSTER" "$PIPI_BROADCAST" "$SCRAPPING_MAC_USER" \
    "$SCRAPPING_SSH_PORT" "$SCRAPPING_DEST" "$MAC_RESULTS_DIR" \
    > "$TEST_EXPECTED_PIPI_DIR"
SH
    chmod +x "$launch_dir/pipeline.sh"

    {
        printf 'PIPI_DIR=%q\n' "$registry"
        printf 'PIPI_PORT=%q\n' "$((PORT+1))"
        printf 'PIPI_LISTEN_PORT=%q\n' "$PORT"
        printf 'PIPI_CLUSTER=%q\n' "$CLUSTER"
        printf 'PIPI_BROADCAST=%q\n' '127.0.0.1'
        printf 'SCRAPPING_MAC_USER=%q\n' 'pi-local-user'
        printf 'SCRAPPING_SSH_PORT=%q\n' '2222'
        printf 'SCRAPPING_DEST=%q\n' '~/pi-local-resultats'
        printf 'MAC_RESULTS_DIR=%q\n' '/mac-local-results'
    } > "$launch_dir/config.local.env"
    TEST_EXPECTED_PIPI_DIR="$expected" bash "$launch_dir/pi.bash" \
        > "$WORK/pi-launcher.log" 2>&1 || {
            cat "$WORK/pi-launcher.log"
            echo 'Échec du lanceur Pi avec PIPI_DIR personnalisé' >&2
            return 1
        }

    if [ ! -s "$registry/pipi" ] || [ -e "$launch_dir/pipi" ] || \
       ! grep -Fx "$registry" "$expected" >/dev/null || \
       ! grep -Fx "$launch_real/.venv/bin:$PATH" "$expected" >/dev/null || \
       ! grep -Fx "$((PORT+1))" "$expected" >/dev/null || \
       ! grep -Fx "$PORT" "$expected" >/dev/null || \
       ! grep -Fx "$CLUSTER" "$expected" >/dev/null || \
       ! grep -Fx '127.0.0.1' "$expected" >/dev/null || \
       ! grep -Fx 'pi-local-user' "$expected" >/dev/null || \
       ! grep -Fx '2222' "$expected" >/dev/null || \
       ! grep -Fx "$HOME/pi-local-resultats" "$expected" >/dev/null || \
       ! grep -Fx '/mac-local-results' "$expected" >/dev/null; then
        cat "$WORK/pi-launcher.log"
        echo 'Le lanceur Pi n’a pas chargé sa configuration locale ou choisi le bon Python' >&2
        return 1
    fi
    echo 'Configuration locale, venv et PIPI_DIR du lanceur Pi : OK'

    PIPI_LISTEN_PORT="$PORT" PIPI_DIR="$REG_SCRAPE" bash "$SCRAPE/script.sh" \
        scraping --port "$((PORT+1))" --broadcast 127.0.0.1 --cluster "$CLUSTER" \
        > "$WORK/pipi-scraping.log" 2>&1 & P1=$!
    for n in 1 2 3 4 5 6 7 8 9 10; do
        if python3 - "$REG_SCRAPE/pipi" "$REG_IA/pipi" <<'PY'
import json,sys
try:
    states=[json.load(open(p)) for p in sys.argv[1:]]
    assert all(s['ready'] and len([n for n in s['nodes'] if n['status']=='online']) == 2 for s in states)
except (OSError,ValueError,AssertionError,KeyError): sys.exit(1)
PY
        then return 0; fi
        sleep 1
    done
    echo 'Échec du redémarrage de la découverte après le test PIPI_DIR' >&2
    return 1
}
case "$MODE" in
 all|pipi-dir) test_pi_launcher_pipi_dir || exit 1 ;;
 normal|all|pipi-dir) run_pipeline || exit $? ;;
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
    run_transfer_failure() { (cd "$SCRAPE" && PIPI_DIR="$REG_SCRAPE" SCRAPPING_LOCAL_TRANSFER=1 SCRAPPING_DEST=/dev/null/impossible bash pipeline.sh); }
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
    run_missing() { (cd "$SCRAPE" && PIPI_DIR="$REG_SCRAPE" PATH="$WORK/bin:$PATH" SCRAPPING_LOCAL_TRANSFER=1 SCRAPPING_DEST="$IA/resultats" bash pipeline.sh); }
    expect_failure "manquant" "$WORK/dependance.log" run_missing || exit 1
    echo 'Dépendance manquante détectée : OK'
fi
