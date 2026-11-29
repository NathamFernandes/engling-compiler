#include "runtime.h"


typedef struct {
    int numerador;
    int denominador;
} rational_t;

rational_t subprogramaA(int a, int b) {
rational_t numero;
numero.numerador = a;
numero.denominador = b;
return numero;
};
int subprogramaB(rational_t numero1, rational_t numero2) {
int mesmo_numerador = numero1.numerador == numero2.numerador;
int mesmo_denominador = numero1.denominador == numero2.denominador;
return (mesmo_numerador) && (mesmo_denominador);
};

int main() {
printf("%s", "Insira, nessa sequência: \n- numerador do primeiro rational_t\n\n- denominador do primeiro rational_t\n\n-numerador do segundo rational_t\n\n-denominador do segundo rational_t");
int num_1;
int den_1;
int num_2;
int den_2;
scanf("%d%d%d%d", &num_1, &den_1, &num_2, &den_2);
if (!(den_1 == 0 || den_2 == 0)) goto se_1_1;
{
printf("%s", "Denominadores com valor 0 não são permitidos!");
exit(0);
}
goto fim_se_1;
se_1_1: ;
fim_se_1: ;;
rational_t primeiro_numero = subprogramaA(num_1, den_1);
rational_t segundo_numero = subprogramaA(num_2, den_2);
printf("%s%d%s%d", "\n\nprimeiro rational_t: ", primeiro_numero.numerador, " ", primeiro_numero.denominador);
printf("%s%d%s%d", "\nsegundo rational_t: ", segundo_numero.numerador, " ", segundo_numero.denominador);
printf("%s", "são o mesmo numero rational_t? \n\n");
int sao_o_mesmo = subprogramaB(primeiro_numero, segundo_numero);
};
