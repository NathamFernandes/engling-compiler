#include "runtime.h"


typedef struct {
    int numerador;
    int denominador;
} rational_t;

rational_t criarRacional(int a, int b) {
rational_t r;
r.numerador = a;
r.denominador = b;
return r;
};
int saoIguais(rational_t n1, rational_t n2) {
return (n1.numerador == n2.numerador) && (n1.denominador == n2.denominador);
};

int main() {
int i = 10;
float f = i + 2.500000;
double d = f * 2.000000 - 1;
int resto = 17 % 5;
float pot = pow(2, 3);
int neg = -i;
int b1 = 1;
int b2 = !b1;
int cmpChar = 'a' < 'z';
int cmpTexto = (strcmp("abc", "abc") == 0);
int cmpBool = b1 != b2;
int tamTexto = (int)strlen("algoritmo");
if (!(tamTexto != 9)) goto se_1_1;
{
exit(0);
}
goto fim_se_1;
se_1_1: ;
fim_se_1: ;;
rational_t r1 = criarRacional(3, 4);
rational_t r2 = criarRacional(3, 4);
int iguais = saoIguais(r1, r2);
printf("%f%s%lf%s%d%s%d%s%d", f, " ", d, " ", resto, " ", tamTexto, " ", iguais);
};
