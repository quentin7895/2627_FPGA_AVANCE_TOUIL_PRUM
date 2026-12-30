/*
 * TP FPGA avance - Chenillard
 * Une LED allumee parcourt les LEDs reliees a pio_0, en aller-retour.
 */
#include <unistd.h>
#include "system.h"
#include "altera_avalon_pio_regs.h"

#define NB_LEDS    PIO_0_DATA_WIDTH
#define PERIOD_US  100000            /* 100 ms par pas */

int main(void)
{
    int pos = 0;      /* LED allumee : 0 .. NB_LEDS-1 */
    int dir = 1;      /* +1 : vers la gauche, -1 : vers la droite */

    while (1)
    {
        IOWR_ALTERA_AVALON_PIO_DATA(PIO_0_BASE, 1u << pos);
        usleep(PERIOD_US);

        if (pos == NB_LEDS - 1)
            dir = -1;
        else if (pos == 0)
            dir = 1;
        pos += dir;
    }

    return 0;
}
