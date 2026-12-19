#!/usr/bin/env bash
# Opruimen op de huis-server, 19 december 2026, akkoord Joshua.
# Oude kopieën die sinds november op de VPS draaien en hier al stilstaan:
#   ~/apps (portaal, verhuur, Klusbon, modules), ~/status (statuspagina) en ~/intranet (bestelsysteem horeca).
# Eerst een reservekopie naar P: (mappen + Docker-volumes), daarna containers, volumes en mappen weg.
# Blijft staan: het dashboard (~/huis), cloud (Immich, Nextcloud), het keursysteem, Pixeldijk en cloudflared.
#
# Draaien op de huis-server:  cd ~/huis && git pull && sudo bash cloud/opruimen-1219.sh
set -uo pipefail
[ "$(id -u)" = 0 ] || { echo "Draai dit met sudo."; exit 1; }
DOEL=/mnt/backup/huis/opruimen-1219
mountpoint -q /mnt/backup || { echo "Schijf P: (/mnt/backup) is niet gekoppeld. Eerst koppelen, dan opnieuw."; exit 1; }
mkdir -p "$DOEL"

MAPPEN=()
for naam in apps status intranet; do
  for h in /home/claude /home/joshua; do [ -d "$h/$naam" ] && MAPPEN+=("$h/$naam"); done
done
[ ${#MAPPEN[@]} -gt 0 ] || { echo "Geen van de mappen apps, status of intranet gevonden. Niets te doen."; exit 0; }

echo "== Gevonden"
for m in "${MAPPEN[@]}"; do
  echo "-- $m ($(du -sh "$m" 2>/dev/null | cut -f1))"
  docker ps -a --filter "label=com.docker.compose.project.working_dir=$m" --format '   container {{.Names}} ({{.Status}})'
done
if docker ps --format '{{.Names}}' | grep -qE '^(apps|status|intranet)-'; then
  echo; echo "Let op: er draaien nog containers van deze projecten (zie hierboven). Die worden gestopt."
fi
echo
read -rp "Doorgaan met reservekopie en opruimen? Typ JA: " ok; [ "$ok" = "JA" ] || { echo "Gestopt, niets veranderd."; exit 0; }

fout=0
for m in "${MAPPEN[@]}"; do
  n=$(basename "$m")
  echo "== $m"
  tar -czf "$DOEL/$n-map.tar.gz" -C "$(dirname "$m")" "$n" && echo "   map bewaard ($(du -h "$DOEL/$n-map.tar.gz" | cut -f1))" || fout=1
  proj=$(docker ps -a --filter "label=com.docker.compose.project.working_dir=$m" --format '{{.Label "com.docker.compose.project"}}' | head -1)
  [ -n "$proj" ] || proj=$n
  for v in $(docker volume ls -q --filter "label=com.docker.compose.project=$proj"); do
    docker run --rm -v "$v":/v:ro -v "$DOEL":/b alpine tar -czf "/b/$n-volume-$v.tar.gz" -C /v . && echo "   volume $v bewaard" || fout=1
  done
  if [ $fout -ne 0 ]; then echo "Reservekopie van $m mislukt; gestopt (niets verwijderd van $m)."; exit 1; fi
  ids=$(docker ps -aq --filter "label=com.docker.compose.project.working_dir=$m")
  [ -n "$ids" ] && docker rm -f $ids >/dev/null && echo "   containers weg"
  for v in $(docker volume ls -q --filter "label=com.docker.compose.project=$proj"); do docker volume rm "$v" >/dev/null && echo "   volume $v weg"; done
  docker network ls -q --filter "label=com.docker.compose.project=$proj" | xargs -r docker network rm >/dev/null 2>&1
  rm -rf "$m" && echo "   map weg"
done
docker image prune -f >/dev/null && echo "== Ongebruikte image-lagen opgeruimd"

echo
echo "Klaar. Reservekopieën: P:\\huis\\opruimen-1219 (bewaar ze minstens 3 maanden)."
docker ps --format '   draait nog: {{.Names}}'
