#!/bin/sh
# The only way out for sandboxes. Each sandbox sits alone in an internal network where this proxy has a leg; whatever a
# sandbox asks, the kernel of this container refuses the destinations below (DNS rebinding included), then GOST relays the
# rest. Rules live in this container's own network namespace, never on the host. Every rule is a REJECT: their order does not matter.
set -eu
# Written by parpaing once it has refused the host's addresses (src/network.ts); a leftover from a previous start does not count.
rm -f /run/parpaing/host-blocked
reject() { for target; do iptables -w -A OUTPUT -d "$target" -j REJECT; done; }
iptables -w -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
# Never: loopback, link-local and cloud metadata (169.254.169.254; 100.100.100.200 sits in 100.64/10), reserved and multicast ranges.
reject 0.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16 192.0.0.0/24 198.18.0.0/15 224.0.0.0/4 240.0.0.0/4
# Never: the other sandboxes (their whole range, the proxy's legs included), and this proxy's own addresses. parpaing's API is
# out of reach by another wall: it sits on another Docker network than this proxy (compose.yml).
reject "${PARPAING_SUBNETS:-10.89.0.0/16}" $(ip -4 -o addr show | sed -n 's/.* inet \([0-9.]*\)\/.*/\1/p')
# PARPAING_BLOCK, comma-separated CIDRs: refused even with the local network open (a hypervisor, a box). A malformed one stops
# the proxy: sandboxes get no way out rather than a hole.
reject $(echo "${PARPAING_BLOCK:-}" | tr ',' ' ')
# The local network (and Docker's networks): refused unless PARPAING_ALLOW_LOCAL=1. Open, the host stays refused: parpaing adds
# its addresses, private ones included, and GOST starts only once they are in.
if [ "${PARPAING_ALLOW_LOCAL:-}" = 1 ]; then
  until [ -e /run/parpaing/host-blocked ]; do sleep 1; done
else
  reject 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16
fi
ip6tables -w -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
ip6tables -w -A OUTPUT -o lo -j ACCEPT
ip6tables -w -A OUTPUT -j REJECT
exec gost -C /etc/gost/gost.yaml
