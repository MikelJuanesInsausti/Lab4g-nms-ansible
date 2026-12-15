#!/bin/sh
# Crea las interfaces TUN de los APN de Open5GS (idempotente). Gestionado por Lab-4g-nms-ansible.
set -e
mk() { # nombre ipv4/prefijo [ipv6/prefijo]
  ip link show "$1" >/dev/null 2>&1 || ip tuntap add name "$1" mode tun
  ip addr replace "$2" dev "$1"
  [ -n "$3" ] && ip -6 addr replace "$3" dev "$1" || true
  ip link set "$1" mtu 1400 up
}
mk ogstun  10.45.0.1/16 2001:db8:cafe::1/48
mk ogstun2 10.46.0.1/16
