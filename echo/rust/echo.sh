# Source this file from Bash.
_ECHO_RUST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo_rust() { "${ECHO_BIN:-$_ECHO_RUST_DIR/target/release/echo-cli}" "$@"; }
ECHO-INFO() { echo_rust info "$@"; }
ECHO-SUCCESS() { echo_rust success "$@"; }
ECHO-WARN() { echo_rust warn "$@"; }
ECHO-ERROR() { echo_rust error "$@"; }
ECHO-DETAIL() { echo_rust detail "$@"; }
ECHO-COLOR() { echo_rust color "$@"; }
ECHO-LOAD() { echo_rust load "$@"; }
ECHO-SPIN() { echo_rust spin "$@"; }
