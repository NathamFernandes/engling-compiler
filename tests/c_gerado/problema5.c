#include "runtime.h"



int mdc(int n, int m) {
if (!(m % n == 0)) goto se_1_1;
{
return n;
}
goto fim_se_1;
se_1_1: ;
fim_se_1: ;;
if (!(n % m == 0)) goto se_3_1;
{
return m;
}
goto fim_se_3;
se_3_1: ;
fim_se_3: ;;
if (!(m > n)) goto se_5_1;
{
return mdc(n, m % n);
}
goto fim_se_5;
se_5_1: ;
{
return mdc(m, n % m);
}
fim_se_5: ;;
};

int main() {
int n;
int m;
printf("%s", "Digite dois numeros naturais estritamente positivos (n e m):\n");
scanf("%d%d", &n, &m);
if (!(n <= 0 || m <= 0)) goto se_7_1;
{
printf("%s", "Os numeros devem ser estritamente positivos.\n");
exit(0);
}
goto fim_se_7;
se_7_1: ;
fim_se_7: ;;
int r = mdc(n, m);
printf("%s%d%s%d%s%d%s", "MDC(", n, ", ", m, ") = ", r, "\n");
vetor_liberar_todos();};
