#!/bin/bash
# Levanta todo Pipit en orden. Si un proceso termina, se detiene el contenedor.
set -u

pids=""

stop() {
	kill $pids 2>/dev/null
	wait
}
trap 'stop; exit 0' TERM INT

wait_for() {
	for _ in $(seq 50); do
		wget -Y off -q -O /dev/null "$1" 2>/dev/null && return
		sleep 0.2
	done
	echo "no respondió: $1" >&2
	stop
	exit 1
}

pipit-shards -listen 127.0.0.1:7000 -dsn file:/data/pipit.db &
pids="$!"
wait_for http://127.0.0.1:7000/health

pipit-api -listen 127.0.0.1:8081 &
pids="$pids $!"
pipit-api -listen 127.0.0.1:8082 &
pids="$pids $!"
wait_for http://127.0.0.1:8081/health
wait_for http://127.0.0.1:8082/health

pipit-balancer -listen :8080 &
pids="$pids $!"
pipit-client -listen :3000 -api http://127.0.0.1:8080 &
pids="$pids $!"

wait -n
echo "un proceso terminó, se detiene Pipit" >&2
stop
exit 1
