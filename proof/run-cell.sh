#!/bin/bash
# usage: run-cell.sh <shard: build|https|rest1|rest2> <now | "YYYY-MM-DD HH:MM:SS" (UTC)> <output dir>
# Runs one part of the test suite with the machine's clock set to the given moment, then puts the clock back.
set -u
shard=$1 clock=$2 out=$3
cd "$(git rev-parse --show-toplevel)/test" || exit 1
mkdir -p "$out"
https="test_ssl test_fallback test_virtual-path test_headers test_trust-downstream-proxy test_external-ports test_keepalive test_resolvers test_workdir test_host-network-mode"
rest1="test_acme-http-challenge-location test_custom test_custom-error-page test_debug-endpoint test_default-host test_docker-unix-socket test_dockergen test_enable-http-on-missing-cert test_events"
case $shard in
  # test_build builds an image with apt and pip from the internet, which cannot work with a moved clock: always the real clock
  build) dirs=test_build clock=now;;
  https) dirs=$https;;
  rest1) dirs=$rest1;;
  rest2) dirs=$(for d in test_*; do case " test_build $https $rest1 " in *" $d "*) ;; *) echo "$d";; esac; done);;
esac
if sudo ss -ltnpH | grep -E ':(80|443) '; then echo "a port the containers publish is taken on this runner, nothing measured"; exit 1; fi
up() { cut -d' ' -f1 /proc/uptime; }
t0=$(date +%s) u0=$(up)
put_back() { [ "$clock" = now ] || sudo date -u -s "@$(awk -v t="$t0" -v a="$u0" -v b="$(up)" 'BEGIN{printf "%.0f", t+b-a}')" >/dev/null; }
trap put_back EXIT
[ "$clock" = now ] || sudo date -u -s "$clock" >/dev/null
a=$(date -u '+%F %T')
c=$(docker run --rm --entrypoint date web -u '+%F %T')
timeout 540 pytest --ignore-flaky --color=no --junitxml="$out/$shard.xml" $dirs >"$out/$shard.log" 2>&1
rc=$?
b=$(date -u '+%F %T')
put_back; trap - EXIT
echo "shard $shard: clock at start $a, inside a container $c, at end $b, pytest exit $rc; clock now $(date -u '+%F %T')" | tee "$out/$shard.clock"
tail -n 60 "$out/$shard.log" | cut -c1-200
[ -s "$out/$shard.xml" ]
