#!/usr/bin/env bash
set -euo pipefail

# Keep the registry next to this script, or override with PIPI_DIR.
BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
exec python3 - "$BASE_DIR" "$@" <<'PY'
import argparse
import fcntl
import ipaddress
import json
import os
import select
import signal
import socket
import sys
import tempfile
import time
import uuid
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(sys.argv[1]) / "echo"))
import echo

ROLES = ("receiver", "scraping")
BASE = Path(os.environ.get("PIPI_DIR", sys.argv[1]))
if not BASE.is_absolute():
    BASE = Path(sys.argv[1]) / BASE
BASE = BASE.resolve()
parser = argparse.ArgumentParser(description="Discovery and registration of a Mac and a Raspberry Pi on a trusted LAN")
parser.add_argument("role", nargs="?", choices=(*ROLES, "ia"), help="Role of this machine; saved locally")
parser.add_argument("--port", type=int, default=os.environ.get("PIPI_PORT", "45875"))
parser.add_argument("--broadcast", default=os.environ.get("PIPI_BROADCAST", "255.255.255.255"))
parser.add_argument("--cluster", default=os.environ.get("PIPI_CLUSTER", "intelligent-scrapping"))
args = parser.parse_args(sys.argv[2:])
if not 1024 <= args.port <= 65535:
    parser.error("port must be between 1024 and 65535")
try:
    ipaddress.IPv4Address(args.broadcast)
except ValueError:
    parser.error("broadcast must be an IPv4 address")
if not 1 <= len(args.cluster) <= 80:
    parser.error("cluster name must contain 1 to 80 characters")

BASE.mkdir(parents=True, exist_ok=True)
lock = (BASE / ".pipi.lock").open("a")
try:
    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
except BlockingIOError:
    sys.exit("PIPI: discovery already running in this directory")


def write_json(path, data):
    # Atomic replacement prevents other programs from reading a half-written file.
    temp = None
    try:
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent,
                                         prefix=".pipi-", delete=False) as f:
            temp = Path(f.name)
            json.dump(data, f, ensure_ascii=False, indent=2)
            f.write("\n")
        os.replace(temp, path)
    finally:
        if temp is not None:
            temp.unlink(missing_ok=True)


def utc():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


identity_path = BASE / ".pipi-identity.json"
try:
    identity = json.loads(identity_path.read_text(encoding="utf-8")) if identity_path.exists() else {}
    role = args.role or identity.get("role")
    if role == "ia":
        role = "receiver"
    if role not in ROLES:
        parser.error("first launch requires a role: receiver or scraping")
    node_id = str(uuid.UUID(identity["id"])) if "id" in identity else str(uuid.uuid4())
except (ValueError, KeyError, TypeError) as exc:
    sys.exit(f"PIPI: invalid local identity: {exc}")
identity = {"id": node_id, "role": role}
write_json(identity_path, identity)

INTERVAL = 2.0
TIMEOUT = 8.0
DEST = (args.broadcast, args.port)
HOSTNAME = socket.gethostname()[:253]

# The route toward the selected broadcast tells us our outgoing IPv4 address.
def local_ip():
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
            probe.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
            probe.connect(DEST)
            return probe.getsockname()[0]
    except OSError:
        return None

sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
sock.bind(("0.0.0.0", int(os.environ.get("PIPI_LISTEN_PORT", args.port))))
sock.setblocking(False)

peers = {}
running = True


def stop(signum, frame):
    global running
    running = False


signal.signal(signal.SIGINT, stop)
signal.signal(signal.SIGTERM, stop)


def announce():
    payload = {"protocol": "PIPI/1", "cluster": args.cluster, "id": node_id,
               "hostname": HOSTNAME, "role": role}
    sock.sendto(json.dumps(payload, separators=(",", ":")).encode("utf-8"), DEST)


def receive():
    # Limit work per iteration so unrelated LAN traffic cannot delay heartbeats indefinitely.
    for _ in range(64):
        try:
            raw, addr = sock.recvfrom(2048)
        except BlockingIOError:
            break
        try:
            data = json.loads(raw.decode("utf-8"))
            if not isinstance(data, dict):
                continue
            if data.get("protocol") != "PIPI/1" or data.get("cluster") != args.cluster:
                continue
            peer_id = str(uuid.UUID(data["id"]))
            peer_role = data["role"]
            if peer_role == "ia":
                peer_role = "receiver"
            name = data["hostname"]
            if peer_id == node_id or peer_role not in ROLES:
                continue
            if not isinstance(name, str) or not 1 <= len(name) <= 253 or not name.isprintable():
                continue
        except (ValueError, KeyError, TypeError, AttributeError):
            continue
        if peer_id not in peers and len(peers) >= 64:
            continue
        peers[peer_id] = {"id": peer_id, "hostname": name, "role": peer_role,
                          "ip": addr[0], "last_seen": utc(), "_monotonic": time.monotonic()}


def registry(active=True):
    now = time.monotonic()
    nodes = [{"id": node_id, "hostname": HOSTNAME, "role": role,
              "ip": local_ip(), "status": "online" if active else "stopped",
              "last_seen": utc(), "self": True}]
    for peer in peers.values():
        item = {k: v for k, v in peer.items() if not k.startswith("_")}
        item["status"] = "online" if now - peer["_monotonic"] < TIMEOUT else "offline"
        item["self"] = False
        nodes.append(item)
    nodes.sort(key=lambda n: (ROLES.index(n["role"]), n["id"]))
    counts = {r: sum(n["role"] == r and n["status"] == "online" for n in nodes) for r in ROLES}
    state = {"protocol": "PIPI/1", "cluster": args.cluster, "updated_at": utc(),
             "discovery_running": active, "nodes": nodes,
             "missing_roles": [r for r in ROLES if counts[r] == 0],
             "duplicate_roles": [r for r in ROLES if counts[r] > 1],
             "ready": active and all(counts[r] == 1 for r in ROLES)}
    write_json(BASE / "pipi", state)
    return state


echo.info("PIPI — Découverte réseau")
for label, value in (("Machine", HOSTNAME), ("Rôle", role), ("Protocole", "PIPI/1"), ("Port UDP", args.port), ("Broadcast", args.broadcast), ("Intervalle", f"{INTERVAL:g} s")):
    echo.detail(f"{label} : {value}", level=1, last=label == "Intervalle")
echo.success("Service de découverte démarré")
echo.detail(f"Registre : {BASE / 'pipi'}")
next_tick = 0.0
previous = None
previous_nodes = {}
try:
    while running:
        now = time.monotonic()
        if now >= next_tick:
            try:
                announce()
            except OSError as exc:
                echo.error(f"PIPI: broadcast unavailable: {exc}", stream=sys.stderr)
            state = registry()
            summary = (tuple((n["id"], n["role"], n["ip"], n["status"]) for n in state["nodes"]),
                       state["ready"])
            if summary != previous:
                for n in state["nodes"]:
                    old = previous_nodes.get(n["id"])
                    if n["self"]:
                        continue
                    if n["status"] == "online" and (old is None or old["status"] != "online"):
                        echo.success(("Nouvelle machine détectée" if old is None else "Machine reconnectée") + f" : {n['hostname']}")
                        echo.detail(f"Rôle : {n['role']}", level=1)
                        echo.detail(f"Adresse : {n['ip']}", level=1, last=True)
                    elif old and old["status"] == "online" and n["status"] == "offline":
                        echo.error(f"Connexion perdue : {n['hostname']}")
                    elif old and (old["ip"], old["role"]) != (n["ip"], n["role"]):
                        echo.info(f"Machine mise à jour : {n['hostname']} | {n['role']} | {n['ip']}")
                if state["ready"]:
                    echo.success("Réseau opérationnel")
                    echo.detail("Nœuds disponibles : 2/2", level=1, last=True)
                else:
                    if state["missing_roles"]:
                        echo.warning("En attente : " + ", ".join(state["missing_roles"]))
                    if state["duplicate_roles"]:
                        echo.warning("Rôles en double : " + ", ".join(state["duplicate_roles"]))
                previous_nodes = {n["id"]: n for n in state["nodes"]}
                previous = summary
            next_tick = now + INTERVAL
        if select.select([sock], [], [], max(0, min(0.5, next_tick - time.monotonic())))[0]:
            receive()
finally:
    sock.close()
    registry(active=False)
    echo.info("PIPI : service arrêté")
PY
