#include "runtime.h"




int main() {
int numero;
int intervalo_0_25 = 0;
int intervalo_26_50 = 0;
int intervalo_51_75 = 0;
int intervalo_76_100 = 0;
scanf("%d", &numero);
inicio_loop_1:
if (!(numero >= 0)) goto fim_loop_1;
if (!(0 <= numero && numero <= 25)) goto se_1_1;
{
intervalo_0_25++;
}
goto fim_se_1;
se_1_1: ;
if (!(26 <= numero && numero <= 50)) goto se_1_2;
{
intervalo_26_50++;
}
goto fim_se_1;
se_1_2: ;
if (!(51 <= numero && numero <= 75)) goto se_1_3;
{
intervalo_51_75++;
}
goto fim_se_1;
se_1_3: ;
if (!(76 <= numero && numero <= 100)) goto se_1_4;
{
intervalo_76_100++;
}
goto fim_se_1;
se_1_4: ;
fim_se_1: ;;
scanf("%d", &numero);

goto inicio_loop_1;
fim_loop_1: ;;
int total = intervalo_0_25 + intervalo_26_50 + intervalo_51_75 + intervalo_76_100;
printf("%s%d%s", "Total de números lidos: ", total, "\n");
printf("%s%d%s", "Total de números no intervalo [0, 25]: ", intervalo_0_25, "\n");
printf("%s%d%s", "Total de números no intervalo [26, 50]: ", intervalo_26_50, "\n");
printf("%s%d%s", "Total de números no intervalo [51, 75]: ", intervalo_51_75, "\n");
printf("%s%d%s", "Total de números no intervalo [76, 100]: ", intervalo_76_100, "\n");
vetor_liberar_todos();};
