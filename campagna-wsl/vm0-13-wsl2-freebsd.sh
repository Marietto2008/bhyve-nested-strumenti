#!/bin/sh
# vm0-13-wsl2-freebsd.sh -- Claude 01/11/2026. Definizione della VM Windows CLONE per WSL2-FreeBSD (vm0:13).
# Deriva da vm0-12-wsl.sh con le STESSE periferiche, tranne:
#   - immagine clonata Windows11-wsl2-freebsd.img; NESSUN disco dati (il WD Elements e' solo della vm0:12);
#   - tap13 e VNC 127.0.0.1:5913;
#   - parte SOLO se non c'e' nessun'altra VM: la vm0:12 ha lo stesso nome Windows e usa lo stesso disco USB.
# Gira come ROOT e finisce con `exec bhyve`. Con --prova stampa il comando e NON avvia niente.
# Il MAC di virtio-net lo genera bhyve da md5("13-0-vm0:13"): 00:a0:98:a1:73:65 (vm0:12 = 00:a0:98:53:6b:2d).
set -u
PATH=/bin:/usr/bin:/sbin:/usr/sbin
PROVA=0; [ "${1:-}" = --prova ] && PROVA=1
C=/mnt/linuxulator2/vm/wsl2/fbsd/campagna-wsl/macchina-vm13.conf
# 05/12/2026 (claude): bhyve di vmm-main bdc197daf633 (= GitHub vmm-nested-16-lavoro), smoke test ALL PASSED;
# prima: stage/current (build del 16/10 da 10c84f4f con 2 file non committati), sha d393103a.
BHYVE=/mnt/linuxulator2/vm/wsl2/fbsd/stage/20261205-214658/sbin/bhyve
BHYVE_SHA=e9c992fcd83bb31e9e3f1cb3ca6479ad9feca23efae992680b49c448aa5c5b08
UEFI=/usr/local/share/uefi-firmware/BHYVE_UEFI_CODE.fd
v() { sed -n "s/^$1=//p" "$C" | head -1; }
VM=$(v vm); [ "$VM" = vm0:13 ] || { echo "VM '$VM': solo vm0:13"; exit 4; }
[ "$(sha256 -q "$BHYVE")" = "$BHYVE_SHA" ] || { echo "bhyve diverso da quello della serie"; exit 4; }
# niente vm0:12 ne' vm0:13 gia' accese (stesso nome Windows, stesso disco USB), e niente QEMU.
# 25/11/2026 (utente: avviare la vm0:13 lasciando accesa la VM di prova HAMMER2 h2prova): le ALTRE VM bhyve
# sono ammesse; prima il controllo rifiutava qualunque VM.  [claude]
altre=$(ls /dev/vmm 2>/dev/null | grep -E '^vm0:1[23]$' | tr '\n' ' ')
[ -z "$altre" ] || { echo "STOP: c'e' gia' la VM $altre: la vm0:13 non parte accanto a vm0:12/vm0:13"; exit 4; }
# pgrep -x bhyve NON basta: i binari della serie si chiamano anche bhyve-hlt-mirrorfix ecc.; il titolo e' «bhyve: <vm>»
ps -ax -o args= | grep -qE '^bhyve[^ ]*: vm0:1[23]( |$)' && { echo "STOP: un bhyve di vm0:12/vm0:13 e' vivo"; exit 4; }
ps -ax -o comm= | grep -qiE 'qemu-system' && { echo "STOP: un processo qemu e' vivo"; exit 4; }
disco() { geom disk list | awk -v id="$1" '/^Geom name: /{d=$NF} $1 == "ident:" && $2 == id && d {print d; exit}'; }
DI=$(disco "$(v disco_immagine_ident)")
[ -n "$DI" ] || { echo "disco dell'immagine assente"; exit 4; }
if [ $PROVA = 0 ]; then
	mount | grep -q " on /mnt/${DI}p2 " || { mkdir -p "/mnt/${DI}p2" && mount -t ufs "/dev/${DI}p2" "/mnt/${DI}p2"; } || { echo "mount di /dev/${DI}p2 non riuscito"; exit 4; }
fi
IMG=/mnt/${DI}p2/$(v immagine)
# 17/11 (utente): immagine di lavoro su ZFS se macchina-vm13.conf ha immagine_percorso; il G-DRIVE resta copia di sicurezza
IP=$(v immagine_percorso); if [ -n "$IP" ]; then [ -f "$IP" ] || { echo "manca l'immagine $IP"; exit 4; }; IMG=$IP; fi
[ -f "$IMG" ] || { echo "immagine assente: $IMG"; exit 4; }
REC=$(awk -F: '/^pcm[0-9]+:/ && /rec/ {sub("pcm","",$1); print "/dev/dsp" $1; exit}' /dev/sndstat); [ -n "$REC" ] || REC=/dev/null
set -- "$BHYVE" -S -c "$(v cpu)" -m "$(v memoria)" -w -H -A \
	-o x86.nested_virt=true \
	-s 0,hostbridge \
	-s 1,ahci-hd,"$IMG",bootindex=1 \
	-s 11,hda,play=/dev/dsp,rec="$REC" \
	-s 13,virtio-net,"$(v tap)" \
	-s 29,fbuf,tcp="$(v vnc)",w=1600,h=950 \
	-s 30,xhci,tablet \
	-s 31,lpc \
	-l bootrom,"$UEFI" \
	"$VM"
echo "vm0-13: immagine $IMG, nessun disco dati, rete $(v tap), VNC $(v vnc) (vncviewer localhost:13)"
[ $PROVA = 1 ] && { echo "PROVA, non avvio:"; echo "$@"; exit 0; }
# bhyve esce a ogni riavvio del sistema ospite: 0 = riavvio (si riparte), 1 spento, 2 arresto, 3 triplo errore,
# 4 errore (ci si ferma). L'istanza si distrugge solo DOPO l'uscita del NOSTRO bhyve.
while :; do
	"$@"; rc=$?
	bhyvectl --destroy --vm="$VM" >/dev/null 2>&1
	echo "vm0-13: bhyve uscito rc=$rc $(date '+%F %T')"
	[ $rc -eq 0 ] || exit $rc
	echo "vm0-13: riavvio del sistema ospite, riparto"
	sleep 2
done
