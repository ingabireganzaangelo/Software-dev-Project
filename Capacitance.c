#include <stdio.h>
#include <stdlib.h>
#include <math.h>

int main(int argc, char *argv[])
{
    double r, cuf, v, c, tc, t;
    int i;

    if (argc == 1) {
        printf("Resistance : ");
        scanf("%lf", &r);
        printf("Capacitance(uF) : ");
        scanf("%lf", &cuf);
        printf("Supply voltage(V) : ");
        scanf("%lf", &v);
    } else if (argc >= 4) {
        r = atof(argv[1]);
        cuf = atof(argv[2]);
        v = atof(argv[3]);
    } else {
        printf("usage: %s R C V \n", argv[0]);
        return 1;
    }

    if (r <= 0 || cuf <= 0) {
        printf("R and C must be positive.\n");
        return 1;
    }

    c = cuf / 1000000.0;
    tc = r * c;

    printf("\nTime constant = %g s\n", tc);
    printf("Fully charged after about %g s (5 tc)\n", 5 * tc);
    printf("Max charge = %g C\n", c * v);
    printf("Starting current = %g A\n\n", v / r);

    printf("%-10s %-12s %-12s\n", "time(s)", "Vc(V)", "I(A)");
    for (int n = 0; n <= 5; n++) {
        t = n * tc;
        printf("%-10.4g %-12.4f %-12.6f\n", t, v * (1 - exp(-t / tc)), (v / r) * exp(-t / tc));
    }

    if (argc == 1) {
        printf("\nTry a custom time in seconds (negative number to quit)\n");
        while (1) {
            printf("t = ");
            if (scanf("%lf", &t) != 1 || t < 0)
                break;
            printf("  Capacitor voltage: %.4f V\n", v * (1 - exp(-t / tc)));
            printf("  Current: %.6f A\n", (v / r) * exp(-t / tc));
            printf("  Charge: %g C\n", c * v * (1 - exp(-t / tc)));
        }
    } else {
        for (i = 4; i < argc; i++) {
            t = atof(argv[i]);
            printf("\nt = %g s\n", t);
            printf("  Capacitor voltage: %.4f V\n", v * (1 - exp(-t / tc)));
            printf("  Current: %.6f A\n", (v / r) * exp(-t / tc));
            printf("  Charge: %g C\n", c * v * (1 - exp(-t / tc)));
        }
    }

    return 0;
}