# 2627_FPGA_AVANCE_TOUIL_PRUM

# Nios V sur DE10-Nano : écran magique piloté par accéléromètre

TP de FPGA avancé (ENSEA, 2e année) : construction d'un système complet autour d'un processeur logiciel **Nios V** synthétisé dans le FPGA 

Le projet va d'un simple « Hello, World! » jusqu'à un écran magique dont l'effacement est déclenché en retournant la carte.

## Fonctionnalités

- Processeur **Nios V/m** avec mémoire embarquée (128 Ko), JTAG UART et PIO
- **Chenillard** sur les 10 LED, piloté depuis le code C
- **Niveau à bulle** : l'inclinaison lue sur l'accéléromètre **ADXL345** (bus I2C) allume la LED correspondante
- **Écran magique** : encodeurs, contrôleur HDMI et framebuffer en VHDL ; l'effacement est décidé par le logiciel lorsque la carte est retournée (z < −0,5 g, avec hystérésis)

## Architecture

| Partie | Technologie | Rôle |
|---|---|---|
| Processeur et périphériques | Platform Designer | Nios V/m, mémoire, JTAG UART, PIO, contrôleur I2C |
| Logique temps réel | VHDL | Top-level, contrôleur HDMI, framebuffer, tri-state I2C |
| Application | C (HAL, RiscFree) | Lecture de l'ADXL345, chenillard, niveau à bulle, détection du retournement |

## Structure du dépôt

```
tp_nios_v/
├── rtl/    # Sources VHDL / Verilog
├── synt/   # Projet Quartus (.qpf, .qsf)
├── sim/    # Simulation ModelSim
├── sopc/   # Système Platform Designer (nios.qsys)
└── soft/   # Code C (app/) et BSP (bsp/, régénéré)
```

## Prérequis

- Carte Terasic **DE10-Nano** + carte fille ENSEA (ADXL345, encodeurs, HDMI)
- Quartus Prime Lite **24.1** (avec Platform Designer)
- Nios V : `niosv-shell`, **RiscFree** (Ashling), `juart-terminal`

## Compilation et exécution

1. **Matériel** : ouvrir `synt/tp_nios_v.qpf`, compiler, puis programmer le FPGA.
2. **Logiciel** : dans `niosv-shell`, générer le BSP et l'application :
   ```
   niosv-bsp ...   # à partir du fichier .sopcinfo (type HAL, sortie soft/bsp)
   niosv-app -a=soft/app/ -b=soft/bsp/ -s=soft/app/main.c
   ```
3. Lancer `RiscFree` depuis le même terminal, importer `bsp` puis `app` (*File > Import Nios V CMake project…*), compiler.
4. Exécuter `app.elf` avec la configuration *Ashling RISC-V Hardware Debugging* (scan chain → `5CSEBA6`).
5. Déconnecter le debugger, puis ouvrir la console avec `juart-terminal`.

> ⚠️ Le BSP est généré à partir de la description matérielle : il faut le **supprimer et le régénérer** à chaque modification du système dans Platform Designer.

## Brochage de l'ADXL345

| ADXL345 | GPIO | Broche FPGA | Port VHDL |
|---|---|---|---|
| SCL | J2:37 | Y11 | `io_i2c_scl` |
| SDA | J2:36 | AB26 | `io_i2c_sda` |
| SDO | J2:35 | AB25 | `o_i2c_sdo` |
| nCS | J2:32 | W14 | `o_i2c_ncs` |

`nCS = '1'` sélectionne le mode I2C et `SDO = '0'` donne l'adresse `0x53`.

## Points techniques

- Lignes I2C à drain ouvert : tri-state en VHDL, le contrôleur tire à '0' et les pull-up font le reste.
- Détection du retournement avec un drapeau `flipped` (hystérésis) pour éviter un effacement continu.
- Impulsion d'effacement de 10 ms, supérieure aux 6,91 ms nécessaires pour balayer le framebuffer.

## Rapport

Le rapport complet est disponible dans [`docs/`](docs/) (versions anglaise et française).

## Auteurs

Younès Achbad, Thomas Couderc, ENSEA, 2026
