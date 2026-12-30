#!/usr/bin/env bash
# Installa il server di REMOTO ELETTRIKA (server libero RustDesk) su Ubuntu o Debian.
# Uso: sudo bash installa-server.sh
set -euo pipefail

[ "$(id -u)" = 0 ] || { echo "Esegui: sudo bash installa-server.sh"; exit 1; }
DATI=/opt/remoto-elettrika
IMMAGINE=rustdesk/rustdesk-server:latest

if ! command -v docker >/dev/null; then
  apt-get update
  apt-get install -y docker.io
fi
systemctl enable --now docker
mkdir -p "$DATI"; chmod 700 "$DATI"
docker pull "$IMMAGINE"

# "-k _" fa accettare solo i programmi che hanno la tua chiave
docker rm -f elettrika-id elettrika-relay >/dev/null 2>&1 || true
docker run -d --name elettrika-id --restart unless-stopped --net=host \
  -v "$DATI:/root" "$IMMAGINE" hbbs -k _
for _ in $(seq 30); do [ -s "$DATI/id_ed25519.pub" ] && break; sleep 1; done
[ -s "$DATI/id_ed25519.pub" ] || { echo "Il server non parte. Controlla: docker logs elettrika-id"; exit 1; }
docker run -d --name elettrika-relay --restart unless-stopped --net=host \
  -v "$DATI:/root" "$IMMAGINE" hbbr -k _

if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
  ufw allow 21115:21117/tcp
  ufw allow 21116/udp
fi

# Le immagini Ubuntu di Oracle Cloud bloccano tutto tranne SSH con regole iptables proprie
if [ -f /etc/iptables/rules.v4 ] && iptables -S INPUT | grep -q -- "-j REJECT"; then
  cp /etc/iptables/rules.v4 "/etc/iptables/rules.v4.copia-$(date +%s)"
  for regola in "tcp 21115:21117" "udp 21116"; do
    read -r proto porte <<<"$regola"
    iptables -C INPUT -p "$proto" --dport "$porte" -j ACCEPT 2>/dev/null \
      || iptables -I INPUT 1 -p "$proto" --dport "$porte" -j ACCEPT
    # Nel file salvato si aggiunge solo la nostra riga, senza le regole temporanee di Docker
    riga="-A INPUT -p $proto -m $proto --dport $porte -j ACCEPT"
    grep -qxF -- "$riga" /etc/iptables/rules.v4 \
      || sed -i "0,/^-A INPUT/s//$riga\n-A INPUT/" /etc/iptables/rules.v4
  done
fi

echo
echo "Server attivo. Copia questa chiave in configurazione.json, alla voce \"chiave\":"
echo
cat "$DATI/id_ed25519.pub"; echo
echo
echo "Apri anche nel firewall del fornitore: TCP 21115, 21116, 21117 e UDP 21116."
echo "Fai una copia riservata della cartella $DATI: contiene la chiave privata."
