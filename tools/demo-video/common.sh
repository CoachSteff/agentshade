# Sourced by the host scripts. WORK holds the takes and binaries, outside the repository.
VM=${VM:-agentshade-b033}
WORK=${WORK:-/tmp/agentshade-demo}
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; export WORK
mkdir -p "$WORK/takes" "$WORK/bin"
g() { "$HERE/g.sh" "$@"; }
vnc() { python3 -I "$HERE/vnc.py" "$@"; }
