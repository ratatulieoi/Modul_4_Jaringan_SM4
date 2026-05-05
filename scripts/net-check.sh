#!/bin/bash
# net-check.sh — audit cepat status network sebuah host di lab Modul 4.
# Dipakai di srv01 / adm01 / cli01. Tidak butuh argumen.
# Output ringkas, ramah copy-paste ke evidence/.

set -u
HOST=$(hostname)
TS=$(date -Is)

echo "=== net-check $HOST $TS ==="

echo "--- IP ---"
ip -brief addr show | awk '$1!="lo"{print}'

echo "--- ROUTE ---"
ip route

echo "--- IP FORWARD ---"
sysctl -n net.ipv4.ip_forward

echo "--- GATEWAY REACHABLE ---"
GW=$(ip route | awk '/^default/ {print $3; exit}')
if [ -n "$GW" ]; then
    ping -c 2 -W 1 "$GW" >/dev/null && echo "gw $GW OK" || echo "gw $GW FAIL"
else
    echo "no default gateway (oke kalau ini srv01 sebagai router)"
fi

echo "--- REMOTE SUBNET PROBE ---"
case "$HOST" in
    adm01) TARGET=10.20.10.2 ;;   # cli01
    cli01) TARGET=10.10.10.10 ;;  # adm01
    srv01) TARGET=10.20.10.2 ;;
    *)     TARGET=10.20.10.2 ;;
esac
ping -c 2 -W 1 "$TARGET" >/dev/null && echo "$TARGET OK" || echo "$TARGET FAIL"

echo "=== end ==="
