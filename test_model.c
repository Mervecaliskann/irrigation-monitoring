#include <string.h>
void score(double * input, double * output) {
    double var0[2];
    if (input[0] <= 1.050000011920929) {
        if (input[0] <= 0.550000011920929) {
            if (input[0] <= 0.15000000223517418) {
                memcpy(var0, (double[]){0.020805551257696918, 0.9791944487423031}, 2 * sizeof(double));
            } else {
                memcpy(var0, (double[]){0.1293420129409152, 0.8706579870590847}, 2 * sizeof(double));
            }
        } else {
            if (input[3] <= 24.15000057220459) {
                memcpy(var0, (double[]){0.2688560120266662, 0.7311439879733338}, 2 * sizeof(double));
            } else {
                memcpy(var0, (double[]){0.6897465062628133, 0.31025349373718675}, 2 * sizeof(double));
            }
        }
    } else {
        if (input[0] <= 1.3499999642372131) {
            if (input[2] <= 20.5) {
                memcpy(var0, (double[]){0.8846682378669116, 0.11533176213308831}, 2 * sizeof(double));
            } else {
                memcpy(var0, (double[]){0.1831275809890939, 0.816872419010906}, 2 * sizeof(double));
            }
        } else {
            if (input[0] <= 1.75) {
                memcpy(var0, (double[]){0.8973150910653928, 0.10268490893460724}, 2 * sizeof(double));
            } else {
                memcpy(var0, (double[]){1.0, 0.0}, 2 * sizeof(double));
            }
        }
    }
    memcpy(output, var0, 2 * sizeof(double));
}

#include <stdio.h>

int main(void) {
    double girdiler[6][5] = {
        {1.40, 0.50, 22.00, 20.60, 6.58},
        {1.00, 0.20, 23.00, 18.90, 6.58},
        {0.50, -0.50, 0.00, 17.80, 7.21},
        {7.10, -0.70, 0.00, 17.50, 7.69},
        {6.60, -1.20, 1.00, 16.50, 7.69},
        {7.60, -0.10, 2.00, 16.40, 7.69},
    };
    double cikti[2];
    for (int i = 0; i < 6; i++) {
        score(girdiler[i], cikti);
        printf("Satir %d: sulama gerekecek mi? %s\n", i + 1, cikti[1] > cikti[0] ? "EVET" : "HAYIR");
    }
    return 0;
}
