/*
 * TP FPGA avance - Petit projet
 *  Partie 1 : niveau a bulle   -> inclinaison de la carte (ADXL345 / I2C) sur les 10 LEDs
 *  Partie 2 : ecran magique    -> effacement du telecran quand on retourne la carte
 */
#include <stdio.h>
#include <unistd.h>
#include "system.h"
#include "altera_avalon_pio_regs.h"
#include "altera_avalon_i2c.h"
#include "altera_avalon_jtag_uart_regs.h"
#include <stdarg.h>

/*
 * Trace NON bloquante sur le JTAG UART.
 * Le pilote "small" du JTAG UART attend indefiniment de la place dans la FIFO
 * quand aucun PC ne lit les messages : un printf bloquerait alors la boucle
 * (LEDs figees). Ici, si la FIFO est pleine, les caracteres sont abandonnes.
 */
static void log_msg(const char *fmt, ...)
{
    char buf[80];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(buf, sizeof(buf), fmt, ap);
    va_end(ap);

    for (const char *p = buf; *p; p++) {
        alt_u32 ctrl = IORD_ALTERA_AVALON_JTAG_UART_CONTROL(JTAG_UART_0_BASE);
        if ((ctrl & ALTERA_AVALON_JTAG_UART_CONTROL_WSPACE_MSK) == 0)
            return;                                  /* FIFO pleine : on abandonne */
        IOWR_ALTERA_AVALON_JTAG_UART_DATA(JTAG_UART_0_BASE, *p);
    }
}

/* ---------- ADXL345 ---------- */
#define ADXL345_ADDR        0x53    /* SDO = 0 (o_i2c_sdo <= '0')          */
#define ADXL345_DEVID       0x00
#define ADXL345_DEVID_VAL   0xE5
#define ADXL345_POWER_CTL   0x2D
#define ADXL345_MEASURE     0x08    /* bit Measure de POWER_CTL             */
#define ADXL345_DATAX0      0x32    /* DATAX0..DATAZ1 : 6 octets consecutifs */

/* ---------- Application ---------- */
#define NB_LEDS             PIO_0_DATA_WIDTH
#define ONE_G               256     /* ~256 LSB/g en +/-2g                  */
#define FLIP_ON             (-ONE_G / 2)   /* z < -0.5 g  : carte retournee  */
#define FLIP_OFF            ( ONE_G / 2)   /* z > +0.5 g  : carte a l'endroit */
#define FLIP_SAMPLES        5       /* filtrage : 5 mesures consecutives    */
#define PERIOD_US           20000   /* 50 mesures par seconde               */

static ALT_AVALON_I2C_DEV_t *i2c;

static int adxl_write(alt_u8 reg, alt_u8 val)
{
    alt_u8 buf[2] = { reg, val };
    return alt_avalon_i2c_master_tx(i2c, buf, 2, ALT_AVALON_I2C_NO_INTERRUPTS);
}

static int adxl_read(alt_u8 reg, alt_u8 *data, alt_u32 len)
{
    /* Ecriture de l'adresse du registre, restart, puis lecture de len octets */
    return alt_avalon_i2c_master_tx_rx(i2c, &reg, 1, data, len,
                                       ALT_AVALON_I2C_NO_INTERRUPTS);
}

/* Lecture des 3 axes en une seule transaction (recommande par la datasheet) */
static int adxl_read_xyz(alt_16 *x, alt_16 *y, alt_16 *z)
{
    alt_u8 d[6];
    int st = adxl_read(ADXL345_DATAX0, d, 6);
    *x = (alt_16)((d[1] << 8) | d[0]);
    *y = (alt_16)((d[3] << 8) | d[2]);
    *z = (alt_16)((d[5] << 8) | d[4]);
    return st;
}

/* Niveau a bulle : une LED dont la position suit l'inclinaison (-1 g .. +1 g) */
static alt_u32 bubble(alt_16 a)
{
    int v = a;
    if (v < -ONE_G) v = -ONE_G;
    if (v >  ONE_G) v =  ONE_G;
    int idx = ((v + ONE_G) * NB_LEDS) / (2 * ONE_G + 1);   /* 0 .. NB_LEDS-1 */
    return 1u << idx;
}

/* Impulsion sur pio_1 : le telecran detecte le front montant et efface la RAM */
static void erase_screen(void)
{
    IOWR_ALTERA_AVALON_PIO_DATA(PIO_1_BASE, 1);
    usleep(1000);
    IOWR_ALTERA_AVALON_PIO_DATA(PIO_1_BASE, 0);
}

int main(void)
{
    alt_u8 devid = 0;
    alt_16 x, y, z;
    int flipped = 0, cnt = 0, n = 0;
    alt_u32 nb_mesures = 0;

    IOWR_ALTERA_AVALON_PIO_DATA(PIO_1_BASE, 0);
    log_msg("TP Nios V : niveau a bulle + telecran\n");

    i2c = alt_avalon_i2c_open(I2C_0_NAME);
    if (i2c == NULL) {
        log_msg("Erreur : impossible d'ouvrir %s\n", I2C_0_NAME);
        while (1);
    }
    alt_avalon_i2c_master_target_set(i2c, ADXL345_ADDR);

    /* Test de la connexion : DEVID doit valoir 0xE5 */
    if (adxl_read(ADXL345_DEVID, &devid, 1) != ALT_AVALON_I2C_SUCCESS
        || devid != ADXL345_DEVID_VAL) {
        log_msg("Erreur ADXL345 : DEVID = 0x%02X (attendu 0xE5)\n", devid);
        while (1) {   /* toutes les LEDs clignotent */
            IOWR_ALTERA_AVALON_PIO_DATA(PIO_0_BASE, 0x3FF); usleep(200000);
            IOWR_ALTERA_AVALON_PIO_DATA(PIO_0_BASE, 0x000); usleep(200000);
        }
    }
    log_msg("ADXL345 detecte : DEVID = 0x%02X\n", devid);

    /* Demarrage des mesures */
    adxl_write(ADXL345_POWER_CTL, ADXL345_MEASURE);

    while (1)
    {
        nb_mesures++;
        if (adxl_read_xyz(&x, &y, &z) == ALT_AVALON_I2C_SUCCESS)
        {
            /* Partie 1 : niveau a bulle sur l'axe X (remplacer par y si besoin).
               Carte retournee : toutes les LEDs allumees (retour visuel). */
            IOWR_ALTERA_AVALON_PIO_DATA(PIO_0_BASE,
                                        flipped ? ((1u << NB_LEDS) - 1) : bubble(x));

            /* Partie 2 : detection du retournement (z negatif), avec hysteresis */
            if (!flipped && z < FLIP_ON) {
                if (++cnt >= FLIP_SAMPLES) {
                    flipped = 1; cnt = 0;
                    erase_screen();
                    log_msg("Carte retournee : effacement de l'ecran\n");
                }
            } else if (flipped && z > FLIP_OFF) {
                if (++cnt >= FLIP_SAMPLES) { flipped = 0; cnt = 0; }
            } else {
                cnt = 0;
            }

            if (++n >= 25) {   /* trace toutes les 0,5 s */
                n = 0;
                log_msg("#%lu x=%5d y=%5d z=%5d\n",
                        (unsigned long)nb_mesures, x, y, z);
            }
        }
        usleep(PERIOD_US);
    }

    return 0;
}
