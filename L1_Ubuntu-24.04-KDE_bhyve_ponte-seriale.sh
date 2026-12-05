#!/bin/sh
# L1_Ubuntu-24.04-KDE_bhyve_ponte-seriale.sh -- Claude 22/11/2026. Avvia la VM Ubuntu 24.04 (KDE neon) col solo scopo
# di servire la seriale della Cubie: dentro gira ponte_seriale.py (ponte-seriale.service) su IP-LAN:7000,
# che registra sempre in /var/log/seriale-cubie.log. Vedi la memoria reference-ponte-seriale-vm.
# Differenze dal lanciatore nested_nvidia (stessa immagine, stesso MAC quindi stesso indirizzo):
#   - tap17 invece di tap16 (tap16 e' della VM di prova HAMMER2, h2prova, che deve restare accesa);
#   - niente RTX;
#   - il controller USB Fresco Logic FL1100 (host pci0:7:0:0: ci stanno SOLO l'hub Terminus e il CH340) passato
#     allo slot 7: l'host smette di avere un nodo seriale, e con lui il congelamento al distacco del CH340.
# Da lanciare come marietto (usa sudo -n per le parti da root).
#
#   sh L1_Ubuntu-24.04-KDE_bhyve_ponte-seriale.sh            avvia (seriale VM + bhyve + finestra VNC)
#   sh L1_Ubuntu-24.04-KDE_bhyve_ponte-seriale.sh --spegni   spegnimento pulito (tasto ACPI, poi distrugge l'istanza)
#   sh L1_Ubuntu-24.04-KDE_bhyve_ponte-seriale.sh --stato    dice se gira
#
# Il Fresco resta su ppt anche a VM spenta (rimetterlo all'host riporterebbe il nodo seriale sull'host):
#   sudo devctl clear driver pci0:7:0:0      lo restituisce a xhci
set -u
NOME=l1ubuntu
# il G-DRIVE cambia nome fra un avvio e l'altro (da1 fino a novembre, da0 il 04/12/2026): si prende quello montato
IMG=/mnt/da1p2/bhyve/img/Linux/Ubuntu-2404-KDE6-Wayland-nested.img
for d in /mnt/da0p2 /mnt/da1p2; do
	[ -f $d/bhyve/img/Linux/Ubuntu-2404-KDE6-Wayland-nested.img ] && { IMG=$d/bhyve/img/Linux/Ubuntu-2404-KDE6-Wayland-nested.img; break; }
done
# 05/12/2026 (claude): bhyve di vmm-main bdc197daf633 (= GitHub vmm-nested-16-lavoro), smoke test ALL PASSED;
# prima: stage/current (build del 16/10 da 10c84f4f con 2 file non committati), sha d393103a.
BHYVE=/mnt/linuxulator2/vm/wsl2/fbsd/stage/20261205-214658/sbin/bhyve
BHYVE_SHA=e9c992fcd83bb31e9e3f1cb3ca6479ad9feca23efae992680b49c448aa5c5b08
CODE=/usr/local/share/uefi-firmware/BHYVE_UEFI_CODE.fd
FRESCO=7/0/0		# Fresco Logic FL1100 (vendor 0x1b73 device 0x1100)
TAP=tap17
MAC=58:9c:fc:00:16:01
VNC=127.0.0.1:5916
CPU=4
MEM=8G
REG=/mnt/linuxulator2/vm/nested-work/l1-ubuntu

# bhyve si rinomina in "bhyve: <nome>"; prima di farlo ha la riga di comando intera
pid_bhyve() { pgrep -f "bhyve(: | .* )$NOME( |\$)" | head -1; }

case "${1:-}" in
--stato)
	if [ -n "$(pid_bhyve)" ]; then echo "$NOME gira (bhyve pid $(pid_bhyve))"
	elif [ -e /dev/vmm/$NOME ]; then echo "$NOME spenta, ma e' rimasta l'istanza /dev/vmm/$NOME (la ripulisce il prossimo avvio)"
	else echo "$NOME spenta"; fi
	exit 0 ;;
--spegni)
	[ -n "$(pid_bhyve)" ] || { echo "$NOME non gira"; exit 0; }
	# prima il ciclo che la ripartirebbe, poi il tasto ACPI
	for p in $(pgrep -f "L1_Ubuntu-24.04-KDE_bhyve_ponte-seriale.sh --ciclo"); do sudo -n kill "$p"; done
	p=$(pid_bhyve); [ -n "$p" ] && sudo -n kill -TERM "$p"
	echo "spegnimento ACPI inviato, attendo (max 180 s)..."
	T0=$(date +%s)
	while [ -n "$(pid_bhyve)" ] && [ $(( $(date +%s) - T0 )) -lt 180 ]; do sleep 2; done
	[ -n "$(pid_bhyve)" ] && echo "ATTENZIONE: bhyve ancora vivo dopo 180 s (pid $(pid_bhyve)); non lo forzo"
	[ -z "$(pid_bhyve)" ] && sudo -n bhyvectl --destroy --vm=$NOME 2>/dev/null
	[ -e /dev/vmm/$NOME ] && echo "istanza ancora presente" || echo "$NOME spenta"
	exit 0 ;;
--ciclo)
	# interno: gira come root sotto daemon(8); riparte bhyve ai riavvii dell'ospite
	LOG=$2
	while :; do
		"$BHYVE" -S -c $CPU -m $MEM -w -H -A \
			-s 0,hostbridge \
			-s 3,ahci-hd,"$IMG",bootindex=1 \
			-s 5,virtio-net,$TAP,mac=$MAC \
			-s 7,passthru,$FRESCO \
			-s 29,fbuf,tcp=$VNC,w=1600,h=950 \
			-s 30,xhci,tablet \
			-s 31,lpc \
			-l com1,/dev/nmdm16A \
			-l bootrom,"$CODE" \
			$NOME
		rc=$?
		bhyvectl --destroy --vm=$NOME >/dev/null 2>&1
		echo "$(date '+%F %T') bhyve uscito rc=$rc (0 riavvio, 1 spento, 2 arresto, 3 triplo errore, 4 errore)" >> "$LOG"
		[ $rc -eq 0 ] || exit $rc
		sleep 2
	done ;;
"") ;;
*) echo "uso: $0 [--spegni | --stato]"; exit 4 ;;
esac

# ---- controlli ----
sudo -n true 2>/dev/null || { echo "serve sudo non interattivo"; exit 4; }
[ -n "$(pid_bhyve)" ] && { echo "$NOME gira gia' (per spegnerla: $0 --spegni)"; exit 4; }
if [ -e /dev/vmm/$NOME ]; then
	echo "istanza residua /dev/vmm/$NOME senza bhyve (ospite spento da dentro): la distruggo"
	sudo -n bhyvectl --destroy --vm=$NOME || { echo "distruzione fallita"; exit 4; }
fi
[ -f "$IMG" ] || { echo "manca l'immagine: $IMG (G-DRIVE montato su /mnt/da1p2?)"; exit 4; }
[ "$(sha256 -q "$BHYVE")" = "$BHYVE_SHA" ] || { echo "bhyve diverso da quello atteso: $BHYVE"; exit 4; }
ifconfig $TAP >/dev/null 2>&1 || { echo "manca l'interfaccia $TAP"; exit 4; }
ifconfig $TAP | grep -q 'Opened by' && { echo "$TAP e' gia' usata da un'altra VM"; exit 4; }

# ---- il Fresco su ppt ----
# Solo se e' davvero il FL1100 e se sul suo bus c'e' al massimo l'hub e il CH340: se un giorno ci finissero
# tastiera o mouse, sparirebbero dentro la VM.
B=pci0:$(echo $FRESCO | tr / :)
pciconf -l $B 2>/dev/null | grep -q 'vendor=0x1b73 device=0x1100' || { echo "$B non e' il Fresco FL1100"; exit 4; }
if ! pciconf -l $B | grep -q '^ppt'; then
	XHCI=$(pciconf -l $B | sed 's/@.*//')
	BUS=$(sysctl -a 2>/dev/null | sed -n "s/^dev\.usbus\.\([0-9]*\)\.%parent: $XHCI\$/usbus\1/p")
	ALTRI=$(sysctl -a 2>/dev/null | grep -E '^dev\.[a-z]+\.[0-9]+\.%desc: ' | grep -v -E '^dev\.(uhub|uchcom|usbus)\.' | sed 's/\.%desc.*//' |
		while read d; do p=$(sysctl -n $d.%parent 2>/dev/null); while [ -n "$p" ] && [ "$p" != "$BUS" ]; do
			case $p in uhub*) p=$(sysctl -n dev.uhub.${p#uhub}.%parent 2>/dev/null) ;; *) p= ;; esac; done
			[ "$p" = "$BUS" ] && echo "$d"; done)
	[ -n "$ALTRI" ] && { echo "sul bus del Fresco ($BUS) ci sono altri dispositivi: $ALTRI -- non lo passo"; exit 4; }
	sudo -n devctl detach $B && sudo -n devctl set driver $B ppt || { echo "non riesco a mettere $B su ppt"; exit 4; }
	sleep 1
fi
pciconf -l $B | grep -q '^ppt' || { echo "$B non e' su ppt"; exit 4; }
SE=$(readlink -f "$0")

TS=$(date +%Y%m%d-%H%M%S)
# ---- seriale della VM: un solo lettore sul lato B (due lettori si dividono i byte) ----
if fstat /dev/nmdm16B 2>/dev/null | grep -q nmdm16B || sudo -n fstat /dev/nmdm16B 2>/dev/null | grep -q nmdm16B; then
	echo "seriale VM: lettore gia' presente su /dev/nmdm16B"
else
	sudo -n daemon -o "$REG/seriale-$TS.log" /bin/sh -c 'exec < /dev/nmdm16B; stty raw -echo; exec cat'
	echo "seriale VM: $REG/seriale-$TS.log"
fi

# ---- bhyve ----
sudo -n daemon -o "$REG/bhyve-$TS.log" /bin/sh "$SE" --ciclo "$REG/bhyve-$TS.log"
echo "bhyve: $REG/bhyve-$TS.log"
T0=$(date +%s)
until nc -z 127.0.0.1 ${VNC##*:} 2>/dev/null || [ $(( $(date +%s) - T0 )) -gt 60 ]; do sleep 1; done
if nc -z 127.0.0.1 ${VNC##*:} 2>/dev/null; then
	DISPLAY=${DISPLAY:-:0} daemon -f vncviewer $VNC
	echo "$NOME avviata: VNC $VNC; ponte seriale della Cubie: nc IP-LAN 7000 (dopo l'avvio)"
else
	echo "ERRORE: il VNC non risponde dopo 60 s; vedi $REG/bhyve-$TS.log"; exit 1
fi
