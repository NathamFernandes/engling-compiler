#include "runtime.h"



int soma(int a, int b) {
return a + b;
};
int fatorial(int n) {
if (!(n <= 1)) goto se_1_1;
{
return 1;
}
goto fim_se_1;
se_1_1: ;
fim_se_1: ;;
return n * fatorial(n - 1);
};

int main() {
int x = soma(10, 20);
int f = fatorial(5);
printf("%d%s%d", x, " ", f);
};
