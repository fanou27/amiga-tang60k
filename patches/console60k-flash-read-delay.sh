#!/bin/bash
# Correctif NanoMig pour Tang Console 60K — by Fanou & Claude, 25/12/2026
# Retire FLASH_READ_DELAY 1 de la section console60k de src/scripts/build.tcl
# (ligne recopiée de la Console 138K : sur la 60K le Kickstart est lu décalé -> écran noir).
# Usage : bash console60k-flash-read-delay.sh [dossier_nanomig]   (défaut : .)
set -e
R="${1:-.}"; F="$R/src/scripts/build.tcl"
[ -f "$F" ] || { echo "Introuvable : $F"; exit 1; }
if awk '/dev eq "console60k"/{c=1} /dev eq "console138k"/{c=0} c && /^[[:space:]]*lappend defines "FLASH_READ_DELAY 1"/{f=1} END{exit !f}' "$F"; then
  [ -f "$F.orig" ] || cp "$F" "$F.orig"
  sed -i '/dev eq "console60k"/,/dev eq "console138k"/ s/^\([[:space:]]*\)lappend defines "FLASH_READ_DELAY 1"/\1# lappend defines "FLASH_READ_DELAY 1"  ;# console60k: copie de la 138K, retire/' "$F"
  echo "Correctif appliqué :"; diff "$F.orig" "$F" || true
else
  echo "Rien à faire : FLASH_READ_DELAY absent de la section console60k (déjà corrigé ?)"
fi
