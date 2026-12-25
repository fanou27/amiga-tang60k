<img src="img/logo-fanou.png" width="110" align="right">

# Amiga AGA (NanoMig) sur Tang Console 60K

*by Fanou & Claude — 25 décembre 2026*

Un **Amiga 1200 gonflé** (68020 à 41 MHz, AGA, Kickstart 3.1) sur la **Sipeed Tang Console 60K** (sérigraphiée « Console NEO »), avec le core **NanoMig** et le companion **BL616 intégré**. Workbench, Turrican, OutRun et Les Reliques de Ramsès tournent.

Ce dépôt contient la procédure complète, les photos annotées de la carte, **le correctif qui fait démarrer NanoMig sur la 60K** et les pièges rencontrés.

> 📄 Version PDF en gros caractères : [`docs/NanoMig_Tang_Console60K.pdf`](docs/NanoMig_Tang_Console60K.pdf)  
> 🎬 Vidéo explicative (1 min 35) : [`docs/Amiga_Tang_Console60K.mp4`](docs/Amiga_Tang_Console60K.mp4)

| ![Kickstart 3.1](img/04_kickstart31.png) | ![SysInfo](img/05_sysinfo.png) |
|---|---|
| Kickstart 3.1 et le menu NanoMig (F12) | SysInfo : 68EC020 à 41,6 MHz, AGA, 8,4 × un A600 |

---

## 1. Le matériel

| Élément | Détail |
|---|---|
| Carte | Tang Console 60K (Console NEO), FPGA **GW5AT-LV60PG484** (GW5AT-60B) |
| Mémoire | Module **Tang SDRAM V1.3** (2 × Winbond W9825G6KH) |
| Flash | XTX 128 Mbit (Jedec `0b 40 18`, « flash chip unknown » pour openFPGALoader) |
| Companion | BL616 intégré, **FPGA-Companion v1.4.38** |
| Kickstart | 3.1 **40.068 A1200**, 512 Ko (votre propre ROM, non fournie) |
| Clavier, manette | Sur un **hub USB branché au port DEBUG \| OTG** |

### Les repères de la carte

![Recto de la Tang Console](img/01_recto_reperes.jpg)

| N° | Élément | À retenir |
|---|---|---|
| 1 | **USB-C DEBUG \| OTG** | Programmation depuis le PC (câble direct) **et** hub clavier/manette au quotidien. Alimente aussi la carte. |
| 2 | **Bouton BOOT** | À maintenir en branchant le câble pour flasher le BL616. |
| 3 | USB-C USB-SOFT | Géré par le core FPGA. **Pas** pour programmer. |
| 4 | HDMI | Sortie vidéo et son. |
| 5 | micro-SD | Disquettes `.adf`, disques `.hdf`, réglages. |
| 6 | 2 × USB-A bleus | Reliés aux SerDes du FPGA : **le companion ne les voit pas**. Pas de clavier ici. |
| 7 | RECONFIG | Relance le chargement du core depuis la flash. |

### Le module SDRAM

| ![Verso](img/02_verso_module_sdram.jpg) | ![Module](img/03_module_tang_sdram_v13.jpg) |
|---|---|
| Au verso, sur le connecteur 40 broches **du haut** | La face « THIS SIDE FACES DOWNWARD » vers la carte |

⚠️ Toujours **débrancher l'USB** avant de toucher au module.

---

## 2. Les deux modes du BL616

Le BL616 a deux personnalités :

- **PC branché** sur DEBUG : il sert de **programmateur JTAG/UART** (vu comme `0403:6010`). **Le companion ne tourne pas** : écran noir, clavier inerte. C'est normal.
- **Pas de PC** (hub ou chargeur sur DEBUG) : il lance **FPGA-Companion** (clavier, manette, SD, menu F12).

Donc : **on programme en câble direct**, et **on teste en flash, sur le hub, sans PC**.

---

## 3. Mettre à jour le companion (v1.4.38 minimum)

Le companion d'octobre (v1.4.30) est trop ancien pour NanoMig actuel.

```bash
mkdir -p ~/amiga/bl616/nouveau && cd ~/amiga/bl616/nouveau
curl -s https://api.github.com/repos/MiSTle-Dev/FPGA-Companion/releases/latest | grep -E '"tag_name"|console60k'
wget https://github.com/MiSTle-Dev/FPGA-Companion/releases/latest/download/fpga_companion_console60k.bin
cp ~/amiga/trv/amiga-tang60k/bl616/flash_companion_seul.ini .
```

L'outil de flashage est `BLFlashCommand-ubuntu`, dans `bouffalo_sdk/tools/bflb_tools/bouffalo_flash_cube/`.

Le `.ini` fourni ici ([`bl616/flash_companion_seul.ini`](bl616/flash_companion_seul.ini)) n'écrit **que le companion à `0x40000`**. Le pont JTAG à `0x0` n'est pas touché.

**Mode BOOT** : débrancher → **maintenir BOOT** (repère 2) → brancher DEBUG sur le PC → relâcher après 2 s.

```bash
sudo systemctl stop ModemManager
lsusb | grep 349b:6160          # « Bouffalo CDC DEMO » = mode BOOT
ls /dev/ttyACM*
~/amiga/bl616/bouffalo_flash_cube/BLFlashCommand-ubuntu --interface=uart --baudrate=2000000 \
  --port=/dev/ttyACM0 --chipname=bl616 --config=flash_companion_seul.ini
sudo systemctl start ModemManager
```

Attendu : `Verification succeeded` puis `All programming completed successfully`. Débrancher, rebrancher sans BOOT.

---

## 4. Compiler NanoMig avec le correctif 60K

**Le bug :** dans `src/scripts/build.tcl`, la section `console60k` contient `FLASH_READ_DELAY 1`, recopiée de la Console **138K** (le commentaire au-dessus parle de la 138K). Sur la 60K, chaque mot du Kickstart est alors lu avec un cycle de décalage : **signal HDMI présent, écran noir sans aucune couleur, aucun menu**. La retirer suffit.

```bash
cd ~/amiga/nanomig-src && git pull
bash ~/amiga/trv/amiga-tang60k/patches/console60k-flash-read-delay.sh .
cd src
~/gowin/gw_sh.sh scripts/build.tcl console60k 2>&1 | tail -5
grep FLASH tang/console60k/config_tang_console60k.vh   # doit montrer FLASH_CLOCK_NO_SHIFT seul
```

Compilation testée avec le code du 22/12/2026 (commit `fce228c`) : timing respecté sur toutes les horloges. Il faut une licence Gowin (nodelock gratuite).

---

## 5. Plan de la flash et Kickstart

| Adresse | Contenu |
|---|---|
| `0x000000` | Bitstream (NanoMig ou CPC, environ 2,3 Mo) |
| `0x400000` | Kickstart 3.1 A1200, 512 Ko |

```bash
openFPGALoader -b tangconsole --external-flash -o 0x400000 kick31.rom
```

Le nom de carte est **`tangconsole`**, pas `tangconsole60k`.

---

## 6. ⚠️ Le piège : NanoMig en flash bloque la reprogrammation

Dès que NanoMig démarre depuis la flash, il occupe la flash SPI :

- `openFPGALoader` reste figé sur **`Erase SRAM`**, LED de couleur bizarre ;
- le Programmer Gowin répond `SPI Flash not found`.

Rien n'est effacé : **Ctrl+C sans risque**.

**La méthode qui marche à chaque fois :**

1. Câble direct PC → DEBUG.
2. Charger un **autre core en SRAM** avec le Programmer Gowin :
   ```bash
   sudo systemctl stop ModemManager; sudo rmmod ftdi_sio
   cd ~/gowin/Programmer/bin && LD_LIBRARY_PATH=~/gowin/Programmer/lib:~/gowin/IDE/lib \
     QT_PLUGIN_PATH=~/gowin/IDE/plugins/qt ./programmer &
   ```
   Appareil **GW5AT-60B**, mode **SRAM Program**, un fichier contenant un autre core (ici la sauvegarde CPC `flash_cpc_complete.bin`), **Program**. Attendre que cet autre core s'affiche.
3. **Fermer le Programmer sans débrancher**, puis **une seule** écriture :
   ```bash
   openFPGALoader -b tangconsole -f impl/pnr/nanomig_tang_console60k.fs
   sudo modprobe ftdi_sio; sudo systemctl start ModemManager
   ```
4. Pour enchaîner deux écritures, ajouter `--skip-reset` à la première, sinon la carte redémarre sur NanoMig et la seconde bloque.

Le Programmer Gowin **ne sait pas écrire cette flash XTX** : il sert seulement à charger la SRAM. Pour la flash, toujours openFPGALoader.

---

## 7. Premier démarrage et réglages

Console sur le **hub** (port DEBUG), SD dedans, puis **F12** :

![Menus OSD](img/06_menus_osd.png)

- **System** : CPU 68020, Chipset AGA, Kickstart 3.1, Fastmem 4 Mo.
- **Storage** : DH0 = `dh0.hdf` (Workbench), DH1 selon vos disques.
- **Settings → Save settings** pour garder les réglages.

---

## 8. Ce qui n'a pas marché (pour ne pas recommencer)

| Essai | Résultat | Pourquoi |
|---|---|---|
| NanoMig chargé en SRAM avec le PC branché | Écran noir | Le companion ne tourne pas en mode programmateur |
| Clavier sur les USB-A | Rien | Ports reliés au FPGA, pas au companion |
| NanoMig compilé sans correctif | Noir, pas de menu | `FLASH_READ_DELAY` de la 138K |
| Release officielle | Aucun fichier Console 60K depuis la v0.10-beta (janvier 2026) | Cible non publiée |
| v0.10-beta `osd_loader_tc60k` | Menu OK, pas de SD, redémarrages | Trop ancienne pour le companion v1.4.38, core OCS 68000 |
| Module SDRAM sur l'autre connecteur | Aucun changement | Ce n'était pas la cause |

---

## 9. Reste à faire

- **Manette THEA (THEGamepad, `1c59:0026`, firmware 0x0110)** : gauche/droite OK, **haut/bas inertes**. Son descripteur USB annonce `X, Y, Y, Y, Y` ; le companion retient le premier Y, la croix est sur un Y suivant. Brouillon de signalement : [`upstream/issue-fpga-companion-thegamepad.md`](upstream/issue-fpga-companion-thegamepad.md).
- Proposer le correctif à NanoMig : [`upstream/issue-nanomig-console60k.md`](upstream/issue-nanomig-console60k.md).
- Garder le CPC en flash et charger NanoMig depuis la SD.

---

## Ce que ce dépôt ne contient pas

Pas de Kickstart, pas d'image disque, pas de jeu, pas de bitstream compilé : utilisez vos propres ROM et disques. NanoMig et FPGA-Companion sont des projets de **MiSTle-Dev** (Till Harbaum et contributeurs) ; ce dépôt ne fait que documenter leur usage sur cette carte.
