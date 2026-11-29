#!/bin/sh
# CI egress guard: stop job containers from reaching Azure platform endpoints.
#   169.254.169.254  Instance Metadata Service (IMDS): VM details, tokens
#   168.63.129.16    WireServer: platform agent (also serves DNS)
# DNS to 168.63.129.16 stays allowed so jobs can still resolve names.
# Rules hook into DOCKER-USER, which Docker evaluates for container traffic.
set -e

iptables -N CI-EGRESS 2>/dev/null || iptables -F CI-EGRESS
iptables -C DOCKER-USER -j CI-EGRESS 2>/dev/null || iptables -I DOCKER-USER 1 -j CI-EGRESS

iptables -A CI-EGRESS -d 168.63.129.16 -p udp --dport 53 -j RETURN   # keep Azure DNS
iptables -A CI-EGRESS -d 168.63.129.16 -p tcp --dport 53 -j RETURN
iptables -A CI-EGRESS -d 168.63.129.16 -j DROP                       # block WireServer
iptables -A CI-EGRESS -d 169.254.169.254 -j DROP                     # block IMDS
iptables -A CI-EGRESS -j RETURN
