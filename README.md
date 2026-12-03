# 2627_FPGA_AVANCE_TOUIL_PRUM

# FPGA avancé – Processeur logiciel Nios V

**Réalisé par :** Tariq TOUIL, Quentin PRUM  
**Classe :** 2e année A  
**Document :** Rapport de travaux pratiques  
**Date :** 3 décembre 2026

## 1 Tutoriel Nios V

L'objectif de ce TP est de construire un système complet autour d'un processeur logiciel (« soft-processor ») : un microcontrôleur Nios V est synthétisé dans le FPGA Cyclone V de la carte DE10-Nano, et relié à une mémoire embarquée, à une JTAG UART et à une entrée/sortie parallèle (PIO) pilotant les 10 LED. Le logiciel exécuté par le processeur est écrit en C.

### 1.1 Organisation du projet

Un projet utilisant un processeur logiciel devient vite complexe : une hiérarchie claire est donc nécessaire. Nous avons créé un dossier `tp_nios_v` contenant les sous-dossiers suivants :

| Dossier | Contenu |
|---|---|
| `rtl` | Fichiers sources VHDL et Verilog |
| `synt` | Projet Quartus utilisé pour la synthèse |
| `sim` | Fichiers de simulation ModelSim |
| `sopc` | Configuration du processeur logiciel (Platform Designer) |
| `soft` | Code C exécuté par le processeur logiciel |

*Tableau 1 : Hiérarchie du projet*

<img width="361" height="113" alt="image" src="https://github.com/user-attachments/assets/d3f45977-be93-4fd7-aa8e-751781585543" />

*Figure 1 : Hiérarchie des dossiers du projet `tp_nios_v`*

### 1.2 Création du projet Quartus

Dans le dossier `synt`, nous avons créé les deux fichiers de projet `tp_nios_v.qpf` et `tp_nios_v.qsf`.

Le fichier de projet `tp_nios_v.qpf` contient uniquement la version de Quartus (24.1) et le nom de la révision (`tp_nios_v`).

Le fichier de réglages `tp_nios_v.qsf` définit le composant cible (Cyclone V 5CSEBA6U23I7), l'entité de plus haut niveau, le répertoire de sortie et le fichier source VHDL `../rtl/tp_nios_v.vhd`.

L'entité de plus haut niveau `tp_nios_v` (fichier `rtl/tp_nios_v.vhd`) expose au départ uniquement l'horloge, le reset actif à l'état bas et les 10 LED. Son architecture est pour l'instant vide.

Les affectations de broches et les standards d'E/S (3,3-V LVTTL) ont été ajoutés directement dans le fichier `.qsf` : chaque signal est affecté à sa broche du FPGA, et tous utilisent le standard 3,3-V LVTTL.

Enfin, le projet a été ouvert dans Quartus en double-cliquant sur `tp_nios_v.qpf`.

<img width="593" height="307" alt="image" src="https://github.com/user-attachments/assets/e55b30a3-de47-41ee-af80-7310854cecf2" />


*Figure 2 : Projet `tp_nios_v` ouvert dans Quartus Prime 24.1*

### 1.3 Conception du processeur logiciel avec Platform Designer

Platform Designer (*Tools > Platform Designer*) permet de construire son propre microcontrôleur en assemblant des blocs IP. Le système a été enregistré dans le dossier `sopc` sous le nom `nios.qsys`. Il est construit à partir des composants suivants, en partant de l'horloge déjà présente :

| Composant | Cœur IP | Configuration |
|---|---|---|
| Processeur | Microcontrôleur Nios V/m | `Enable Reset from Debug Module` |
| Mémoire | On-Chip Memory (RAM ou ROM) | `Total memory size = 131072 octets` |
| Terminal | JTAG UART | Par défaut |
| LED | PIO (E/S parallèle) | `Width = 10` |

*Tableau 2 : Composants du système Nios V*

<img width="303" height="158" alt="image" src="https://github.com/user-attachments/assets/ffe1bd53-a19b-4380-8ac4-8313a9df0979" />

*Figure 3 : Platform Designer : catalogue d'IP et contenu du système avec l'horloge, le processeur Nios V/m et la mémoire embarquée*

La JTAG UART a été ajoutée avec sa configuration par défaut (Figure 4), et la PIO a été configurée en sortie de 10 bits, un bit par LED (Figure 5).

<img width="488" height="325" alt="image" src="https://github.com/user-attachments/assets/208dc792-53bb-4a85-9b4f-1b6b26fbf96a" />

*Figure 4 : Configuration de l'IP JTAG UART (réglages par défaut)*

<img width="483" height="357" alt="image" src="https://github.com/user-attachments/assets/822c7eee-3e7f-4953-b6e1-0410c221c2c0" />

*Figure 5 : Configuration de la PIO : sortie de 10 bits*

L'interface `external_connection` de la PIO a été exportée afin de pouvoir être connectée aux LED au niveau supérieur du design (Figure 6).

<img width="592" height="92" alt="image" src="https://github.com/user-attachments/assets/175330fa-6d2b-4e0a-8dbd-4ee773cd4aed" />

*Figure 6 : Export de l'interface `external_connection` de la PIO*

Les interconnexions ont ensuite été réalisées comme suit :

1. **Horloge :** l'horloge est connectée à tous les composants (Figure 7).
2. **Reset :** le signal `clk_reset` et le signal `dbg_reset_out` du processeur sont connectés aux entrées de reset des composants (Figure 8).
3. **Instruction manager :** le bus `instruction_manager` du processeur est connecté au port `s1` de la mémoire (Figure 9).
4. **Data manager :** le bus `data_manager` est connecté aux autres composants, c'est-à-dire la mémoire, la JTAG UART, la PIO et le module de debug (Figure 10).

<img width="365" height="655" alt="image" src="https://github.com/user-attachments/assets/7e0d4140-d0e9-4282-8805-889b59613606" />

*Figure 7 : Connexions d'horloge*

<img width="362" height="331" alt="image" src="https://github.com/user-attachments/assets/52440a63-f35a-483b-bde1-9f1983af8131" />

*Figure 8 : Connexions de reset (`clk_reset` et `dbg_reset_out`)*

<img width="362" height="664" alt="image" src="https://github.com/user-attachments/assets/bfb9ef93-f14b-45fb-9ccf-749a58f99ff8" />

*Figure 9 : Connexion de l'instruction manager au port `s1` de la mémoire*

<img width="362" height="664" alt="image" src="https://github.com/user-attachments/assets/1e73bad9-9b28-4db4-8870-811b6d30dc78" />

*Figure 10 : Connexion du data manager aux autres composants*

Les adresses de base ont été générées avec *System > Assign Base Addresses*. Puis le vecteur de reset a été configuré : dans les paramètres du processeur, section *Traps, Exceptions and Interrupts*, le *Reset Agent* a été réglé sur `on_chip_memory2_0.s1`. Cela signifie qu'après un reset, le processeur commence à exécuter son programme depuis le début de la mémoire embarquée.

<img width="321" height="119" alt="image" src="https://github.com/user-attachments/assets/247e55ca-85fd-41c4-8309-51783ad4caea" />

*Figure 11 : Configuration du reset agent du processeur Nios V*

Enfin, le système a été enregistré et le HDL a été généré avec *Generate HDL*, en choisissant VHDL à la place de Verilog et en laissant les autres paramètres à leur valeur par défaut.

<img width="243" height="170" alt="image" src="https://github.com/user-attachments/assets/3544c947-9f04-4f23-8d09-82d3bb44bf16" />

*Figure 12 : Génération HDL du système en VHDL*

### 1.4 Intégration dans Quartus

De retour dans Quartus, le fichier `sopc/nios/synthesis/nios.qip` a été ajouté au projet. Dans `tp_nios_v.vhd`, la bibliothèque générée par Platform Designer a été déclarée avant l'entité.

Le processeur logiciel a ensuite été instancié dans l'architecture. Les noms des signaux ont été copiés depuis le fichier `sopc/nios/nios_inst.vhd`.

L'horloge et le reset de la carte sont directement connectés au processeur, et la sortie de la PIO pilote les 10 LED.

Nous avons compilé le projet et programmé la carte. Le système Nios V tourne maintenant dans le FPGA, mais n'exécute encore aucun programme.

<img width="321" height="191" alt="image" src="https://github.com/user-attachments/assets/e3a75cad-885f-4947-8a91-a7e39e1a603d" />

*Figure 13 : Compilation réussie du projet dans Quartus*

### 1.5 Création du projet logiciel

La partie logicielle est organisée en deux projets : le **BSP** (Board Support Package), qui contient les pilotes et les fichiers d'en-tête générés à partir de la description matérielle, et l'**application**, qui contient notre code.

Dans le dossier `soft`, nous avons créé un dossier `app` contenant un fichier `main.c` vide. Puis, dans le terminal `niosv-shell`, nous nous sommes placés dans le dossier de travail (`tp_nios_v`) avec `cd` et avons généré les deux projets :

1. Le BSP, généré avec `niosv-bsp` à partir du fichier `.sopcinfo` produit par Platform Designer (type HAL, sortie dans `soft/bsp`).
2. Le projet d'application, généré avec `niosv-app` à partir du dossier `soft/app`, du BSP et du fichier `main.c`.

L'IDE RiscFree a été lancé depuis le même terminal avec la commande `RiscFree`. Le dossier `soft` a été choisi comme espace de travail, et les deux projets (`bsp` puis `app`) ont été importés avec *File > Import Nios V CMake project…*.

<img width="440" height="333" alt="image" src="https://github.com/user-attachments/assets/b2fe4460-a43d-494f-ad42-f7ac1f85edac" />

*Figure 15 : Espace de travail RiscFree avec les projets `bsp` et `app` importés*

### 1.6 Hello, World !

Le premier programme affiche un message via la JTAG UART. Le programme placé dans `main.c` inclut `stdio.h` et affiche la chaîne « Hello, world! » avec `printf` dans la fonction `main`.

Le projet a été compilé dans RiscFree.

<img width="419" height="95" alt="image" src="https://github.com/user-attachments/assets/8e4d9589-fbad-414c-a52d-e8e7b8a1563b" />

*Figure 16 : Compilation réussie de l'application dans RiscFree*

Pour exécuter le programme sur le processeur logiciel, nous avons utilisé *Run > Run* avec la configuration *Ashling RISC-V Hardware Debugging* et l'exécutable `app.elf`. Dans l'onglet *Debugger*, nous avons cliqué sur *Auto-detect Scan Chain* et sélectionné le composant 5CSEBA6, puis cliqué sur *Run*.

<img width="446" height="239" alt="image" src="https://github.com/user-attachments/assets/21cfea9e-6f7f-447b-9309-2b82b2007da8" />

*Figure 17 : Configuration du debugger : détection de la scan chain et sélection du composant 5CSEBA6*

Une fois le processeur logiciel programmé, le debugger a été déconnecté afin de libérer la liaison JTAG pour le terminal UART.

Enfin, nous nous sommes connectés au processeur logiciel depuis le terminal `niosv-shell` avec la commande `juart-terminal`.

Le message envoyé par le `printf` apparaît dans le terminal.

Le processeur logiciel Nios V est donc correctement synthétisé dans le FPGA, programmé via le debugger, et exécute notre code C : la chaîne « Hello, world! » est reçue sur l'ordinateur hôte via la JTAG UART.

### 1.7 L'inévitable chenillard

L'étape suivante consiste à contrôler les LED depuis le code C. Les macros donnant accès aux registres de la PIO sont définies dans le fichier `bsp/drivers/inc/altera_avalon_pio_regs.h`. Celle dont nous avons besoin est `IOWR_ALTERA_AVALON_PIO_DATA`, qui écrit une valeur dans la PIO : `base` est l'adresse de la PIO telle que définie dans le processeur logiciel. Cette adresse est donnée dans `bsp/system.h` sous le nom `PIO_0_BASE`. Elle est générée automatiquement à partir du système Platform Designer, elle est donc toujours cohérente avec le matériel. Un délai entre deux étapes s'obtient avec `usleep(useconds_t usec)` de `unistd.h`.

<img width="445" height="60" alt="image" src="https://github.com/user-attachments/assets/d8ee0fa1-bdf6-45a4-b487-b3e5dd1dd271" />

*Figure 18 : Définition de `PIO_0_BASE` dans le fichier `bsp/system.h`*

Le principe du chenillard est d'allumer une seule LED et de la décaler d'une position toutes les 100 ms. La variable `led` contient la valeur écrite dans la PIO : un seul bit est à 1, et il est décalé vers la gauche à chaque itération. Lorsqu'il dépasse la 10e LED (0x200), il revient à la première.

Le programme a été compilé et exécuté avec la même procédure que pour Hello, World!. Le matériel n'a pas à être modifié, seulement le logiciel.

Les LED de la carte s'allument les unes après les autres, ce qui confirme que le processeur peut piloter la PIO.

<img width="368" height="538" alt="image" src="https://github.com/user-attachments/assets/6595fa10-372f-4a3c-af4a-0ae5c7979e6d" />

*Figure 19 : Chenillard en fonctionnement sur la carte : la LED allumée se déplace le long des 10 LED*

## 2 Petit projet : écran magique piloté par accéléromètre

Sur un vrai écran magique, le dessin ne s'efface pas avec un bouton-poussoir mais en retournant l'écran. La carte est équipée d'un accéléromètre ADXL345 (Analog Devices) connecté par un bus I2C, que nous utilisons comme signal d'effacement. Le processeur logiciel Nios V lit l'accéléromètre et pilote le matériel.

### 2.1 Niveau à bulle

Avant l'écran magique, nous avons commencé par une application plus simple : un niveau à bulle, qui affiche sur les LED l'angle d'inclinaison de la carte. Nous sommes partis du projet chenillard.

#### 2.1.1 Contrôleur I2C

Nous avons modifié le processeur logiciel dans Platform Designer et ajouté un contrôleur maître I2C : *Interface Protocols > Serial > Avalon I2C (Master) Intel FPGA IP*. Comme les autres périphériques, il est connecté à l'horloge, au reset et au `data_manager`, et son interface `i2c_serial` est exportée.

#### 2.1.2 Modifications VHDL

Les lignes I2C sont à drain ouvert : le contrôleur ne force pas les lignes à '1', il se contente de les tirer à '0' (signaux `oe`), et les résistances de pull-up du bus font le reste. Dans l'entité de plus haut niveau, les broches SDA et SCL sont donc bidirectionnelles et pilotées avec un tri-state : la ligne est forcée à '0' lorsque le signal d'autorisation de sortie du contrôleur est activé, et laissée en haute impédance sinon. La valeur de la ligne est également relue et renvoyée au contrôleur.

La broche nCS est mise à '1' pour sélectionner le mode I2C de l'ADXL345, et SDO est mise à '0', ce qui donne au composant l'adresse I2C 0x53. Les nouvelles broches ont été ajoutées à l'entité et contraintes dans le fichier `.qsf` d'après le schéma de la carte :

| ADXL345 | GPIO | Broche FPGA | Port VHDL | Direction |
|---|---|---|---|---|
| SCL | J2:37 | Y11 | `io_i2c_scl` | inout |
| SDA | J2:36 | AB26 | `io_i2c_sda` | inout |
| SDO | J2:35 | AB25 | `o_i2c_sdo` | out |
| nCS | J2:32 | W14 | `o_i2c_ncs` | out |

*Tableau 3 : Connexion de l'ADXL345 au FPGA*

#### 2.1.3 Régénération des projets logiciels

Le BSP est généré à partir de la description matérielle : il doit donc être régénéré à chaque modification du processeur logiciel. Nous avons supprimé le dossier `bsp` et tous les fichiers du dossier `app` sauf `main.c`, régénéré les deux projets avec `niosv-bsp` et `niosv-app` comme précédemment, puis les avons importés dans RiscFree. Le chenillard fonctionne toujours après cette étape, ce qui confirme que la modification du système n'a rien cassé.

#### 2.1.4 Communication avec l'ADXL345

Le pilote I2C est inclus avec `altera_avalon_i2c.h`. Le contrôleur est ouvert grâce à son nom donné dans `system.h`, puis l'adresse de l'accéléromètre est sélectionnée. Pour tester la connexion, nous avons lu le registre DEVID (adresse 0x00), qui renvoie toujours 0xE5. L'adresse du registre est écrite et un octet est relu en une seule transaction (`alt_avalon_i2c_master_tx_rx`).

La valeur 0xE5 est affichée dans `juart-terminal` : la liaison I2C fonctionne donc. Pour démarrer les mesures, il faut mettre à 1 le bit Measure (bit 3) du registre POWER_CTL (0x2D). Ensuite, les six registres de DATAX0 à DATAZ1 sont lus en une seule transaction et combinés en trois valeurs signées de 16 bits (x, y, z).

Avec la configuration par défaut de l'ADXL345 (plage ±2 g), un g correspond à environ 256 LSB. Lorsque la carte est posée à plat, x et y sont proches de 0 et z est proche de +256. La Figure 20 montre les valeurs lues sur l'accéléromètre et affichées dans le terminal : carte immobile à plat, on obtient x ≈ −12, y ≈ 0 et z ≈ 238, ce qui est cohérent avec les valeurs attendues (les petits décalages viennent de l'étalonnage du capteur et du fait que la carte n'est pas parfaitement horizontale). Lorsque la carte est déplacée à la main, les valeurs varient rapidement, par exemple y passe d'environ −186 à +174.

<img width="389" height="199" alt="image" src="https://github.com/user-attachments/assets/14880c06-332b-48d6-940b-8507555a201d" />

*Figure 20 : Valeurs d'accélération x, y et z lues sur l'ADXL345 et affichées dans le terminal*

#### 2.1.5 Niveau à bulle

L'axe x est utilisé pour l'inclinaison. Sa valeur, comprise entre −256 et +256 (soit ±1 g), est mise à l'échelle vers une position entre 0 et 9, et seule la LED correspondante est allumée. Lorsque la carte est horizontale, la LED du milieu de la barrette est allumée, et la LED allumée se déplace vers le bord lorsque la carte est inclinée. L'accélération est lue toutes les 20 ms et la LED correspondante est écrite dans la PIO. La position est limitée à l'intervalle [0, 9] afin qu'une inclinaison de plus de 1 g ne fasse pas sortir la valeur des 10 LED.

<img width="249" height="339" alt="image" src="https://github.com/user-attachments/assets/01049031-9530-4357-b9b1-8667b32b3448" />

<img width="157" height="214" alt="image" src="https://github.com/user-attachments/assets/a910dae9-26eb-4450-b890-f73f813414a6" />

*Figure 21 : Niveau à bulle sur la carte : la LED allumée suit l'inclinaison*

### 2.2 Retour de l'écran magique

Nous avons ensuite intégré l'écran magique du TP précédent (encodeurs, contrôleur HDMI et framebuffer) dans l'entité de plus haut niveau de ce projet, à côté du processeur logiciel. L'effacement matériel du framebuffer, déclenché par `LEFT_PB`, est conservé tel quel. Nous ajoutons seulement un deuxième moyen de le déclencher, commandé par le logiciel.

#### 2.2.1 Signal d'effacement depuis le processeur

Une seconde PIO (`pio_1`, `Width = 1`, sortie) a été ajoutée au processeur logiciel, et son `external_connection` a été exportée. C'est le signal d'effacement de l'écran magique. Il est combiné avec le bouton-poussoir, actif à l'état bas, de sorte que les deux peuvent toujours effacer l'écran : le signal d'effacement est bas lorsque le bouton est appuyé ou lorsque la sortie de la PIO est haute. Ce signal remplace le signal du bouton à l'entrée de la logique d'effacement du framebuffer. Le système ayant changé, le BSP et l'application ont été supprimés puis régénérés, comme pour le niveau à bulle.

#### 2.2.2 Détection du retournement

L'accéléromètre est lu de la même façon que pour le niveau à bulle. Lorsque la carte est à plat, z ≈ +256 ; lorsqu'elle est retournée, z ≈ −256. L'écran est effacé lorsque z passe sous −128 (environ −0,5 g). Un drapeau `flipped` évite d'effacer l'écran en continu tant que la carte reste retournée : il n'est remis à zéro que lorsque la carte revient dans sa position normale, ce qui donne une certaine hystérésis.

Lorsqu'un retournement est détecté, le processeur met la sortie de la PIO à '1' pendant 10 ms puis la remet à '0'. Cette impulsion est plus longue que les 6,91 ms nécessaires pour balayer tout le framebuffer du TP précédent, l'effacement est donc toujours complet.

#### 2.2.3 Vérification sur la carte

Après avoir généré le matériel et le logiciel, nous avons dessiné un motif avec les deux encodeurs puis retourné la carte. Le dessin disparaît de la capture VLC dès que la carte est retournée, et il est possible de dessiner à nouveau lorsque la carte revient dans sa position normale, comme sur un vrai écran magique.

## 3 Conclusion

Dans ce TP, nous avons construit un système complet autour d'un processeur logiciel Nios V sur le Cyclone V : le processeur, sa mémoire, une JTAG UART, une PIO et un contrôleur I2C ont été assemblés dans Platform Designer, et le logiciel C a été développé et débogué avec RiscFree. Le processeur logiciel est bien plus simple à modifier qu'une machine à états VHDL dédiée pour la partie commande : lire un accéléromètre I2C et traiter ses valeurs n'a demandé que quelques lignes de C. La partie matérielle reste en VHDL là où le timing est critique, comme le contrôleur HDMI et le framebuffer. L'écran magique final combine les deux : la génération des pixels est faite en matériel, et l'effacement est décidé par le logiciel à partir de l'accéléromètre.
