#!/bin/bash
# Reinicia o wa-bridge se o WhatsApp ficar sem conexao por 3 checagens seguidas.
# Limites: 3 reinicios em 24h, 20 min entre eles. QR pendente ou container parado: nao mexe.
set -u
C=mass-sender-wa-bridge-1
D=${WD_DIR:-/var/lib/wa-bridge-watchdog}
LOG=${WD_LOG:-/var/log/wa-bridge-watchdog.log}
mkdir -p "$D"
exec 9>"$D/lock"; flock -n 9 || exit 0
log(){ echo "$(date '+%F %T %Z') $*" >> "$LOG"; }

running=$(timeout 15 docker inspect -f '{{.State.Running}}' "$C" 2>/dev/null) || exit 0
[ "$running" = true ] || exit 0

st=$(timeout 30 docker exec "$C" node -e 'fetch("http://127.0.0.1:3010/health",{headers:{"x-api-key":process.env.WA_BRIDGE_API_KEY||""},signal:AbortSignal.timeout(10000)}).then(r=>r.json()).then(j=>console.log(j.state)).catch(()=>console.log("sem_resposta"))' </dev/null 2>/dev/null) || st=sem_resposta

case "$st" in
  ready|connected) echo 0 > "$D/falhas"; exit 0 ;;
  qr_ready) echo 0 > "$D/falhas"; log "QR pendente: precisa ler no celular, nada a fazer"; exit 0 ;;
esac

n=$(( $(cat "$D/falhas" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$D/falhas"
log "estado=$st falha $n/3"
[ "$n" -ge 3 ] || exit 0

now=$(date +%s); touch "$D/reinicios"
awk -v t=$((now-86400)) '$1>t' "$D/reinicios" > "$D/reinicios.tmp"; mv "$D/reinicios.tmp" "$D/reinicios"
total=$(wc -l < "$D/reinicios"); ultimo=$(tail -n1 "$D/reinicios")
if [ "$total" -ge 3 ]; then log "LIMITE de 3 reinicios em 24h atingido: precisa de gente"; exit 0; fi
if [ -n "$ultimo" ] && [ $((now-ultimo)) -lt 1200 ]; then exit 0; fi

log "reiniciando $C (estado=$st)"
echo "$now" >> "$D/reinicios"; echo 0 > "$D/falhas"
timeout 90 docker restart -t 30 "$C" >> "$LOG" 2>&1 || log "ERRO no docker restart"
