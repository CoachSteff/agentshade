#!/bin/bash
# g.sh run <cmd> | put <files> (to /tmp in the guest) | get <remote> <local> | adopt. "admin" is the public image's documented login.
# Other Tart VMs may run on this Mac, so every call first checks the token that `adopt` wrote into this VM.
. "$(dirname "$0")/common.sh"; m=$1; shift; token=$(cat "$WORK/vm-token" 2>/dev/null)
o="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o PreferredAuthentications=password -o PubkeyAuthentication=no -o ConnectTimeout=8"
try() { for n in 1 2 3 4 5 6 7 8; do ip=$(tart ip "$VM" --wait 90); "$@"; r=$?; [ $r -eq 255 ] || [ $r -eq 5 ] || return $r; sleep 3; done; return $r; }
sh_() { sshpass -p admin ssh $o admin@$ip "$1"; }
put_() { sshpass -p admin scp $o "$@" admin@$ip:/tmp/; }
get_() { sshpass -p admin scp $o "admin@$ip:$1" "$2"; }
if [ "$m" = adopt ]; then uuidgen > "$WORK/vm-token"; try sh_ "[ -e /etc/agentshade-demo-vm ] || echo $(cat "$WORK/vm-token") | sudo tee /etc/agentshade-demo-vm >/dev/null"; exit; fi
mine="grep -qx '$token' /etc/agentshade-demo-vm || { echo 'NOT THE DEMO VM' >&2; exit 97; }"
[ -n "$token" ] || { echo "no vm-token: run g.sh adopt" >&2; exit 97; }
case $m in
  run) try sh_ "$mine
$1";;
  put) try sh_ "$mine" && try put_ "$@";;
  get) try sh_ "$mine" && try get_ "$@";;
esac
