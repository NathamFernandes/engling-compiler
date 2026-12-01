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
rational_t soma(rational_t numero1, rational_t numero2) {
rational_t novo_numero;
novo_numero.denominador = numero1.denominador * numero2.denominador;
novo_numero.numerador = ((novo_numero.denominador / numero1.denominador) * numero1.numerador) + ((novo_numero.denominador / numero2.denominador) * numero2.numerador);
return novo_numero;
};
rational_t negacao(rational_t numero) {
rational_t novo_numero;
novo_numero.numerador = -numero.numerador;
novo_numero.denominador = numero.denominador;
return novo_numero;
};
rational_t subtracao(rational_t numero1, rational_t numero2) {
rational_t novo_numero;
novo_numero.denominador = numero1.denominador * numero2.denominador;
novo_numero.numerador = ((novo_numero.denominador / numero1.denominador) * numero1.numerador) - ((novo_numero.denominador / numero2.denominador) * numero2.numerador);
return novo_numero;
};
rational_t multiplicacao(rational_t numero1, rational_t numero2) {
rational_t novo_numero;
novo_numero.numerador = numero1.numerador * numero2.numerador;
novo_numero.denominador = numero1.denominador * numero2.denominador;
return novo_numero;
};
rational_t inverso(rational_t numero) {
rational_t novo_numero;
novo_numero.numerador = numero.denominador;
novo_numero.denominador = numero.numerador;
return novo_numero;
};
rational_t divisao(rational_t numero1, rational_t numero2) {
rational_t novo_numero;
novo_numero.numerador = numero1.numerador * numero2.denominador;
novo_numero.denominador = numero1.denominador * numero2.numerador;
return novo_numero;
};

int main() {
printf("%s", "Insira, nessa sequência: \n\n- numerador do primeiro rational_t\n- denominador do primeiro rational_t\n- numerador do segundo rational_t\n- denominador do segundo rational_t\n\n");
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
printf("%s%d%s%d", "\nprimeiro rational_t: ", primeiro_numero.numerador, " ", primeiro_numero.denominador);
printf("%s%d%s%d", "\nsegundo rational_t: ", segundo_numero.numerador, " ", segundo_numero.denominador);
printf("%s", "\n\nsão o mesmo numero rational_t? \n\n");
int sao_o_mesmo = subprogramaB(primeiro_numero, segundo_numero);
if (!(sao_o_mesmo)) goto se_3_1;
{
printf("%s", "São os mesmos!");
}
goto fim_se_3;
se_3_1: ;
{
printf("%s", "Não são os mesmos!");
}
fim_se_3: ;;
printf("%s", "\n\n=== resultado soma: \n\n");
rational_t resultado_soma = soma(primeiro_numero, segundo_numero);
printf("%s%d%s%d", "numerador: ", resultado_soma.numerador, " denominador: ", resultado_soma.denominador);
printf("%s", "\n\n=== resultado negacao (primeiro rational_t): \n\n");
rational_t resultado_negacao = negacao(primeiro_numero);
printf("%s%d%s%d", "numerador: ", resultado_negacao.numerador, " denominador: ", resultado_negacao.denominador);
printf("%s", "\n\n=== resultado negacao (segundo rational_t): \n\n");
rational_t resultado_negacao_2 = negacao(segundo_numero);
printf("%s%d%s%d", "numerador: ", resultado_negacao_2.numerador, " denominador: ", resultado_negacao_2.denominador);
printf("%s", "\n\n=== resultado subtracao: \n\n");
rational_t resultado_subtracao = subtracao(primeiro_numero, segundo_numero);
printf("%s%d%s%d", "numerador: ", resultado_subtracao.numerador, " denominador: ", resultado_subtracao.denominador);
printf("%s", "\n\n=== resultado multiplicacao: \n\n");
rational_t resultado_multiplicacao = multiplicacao(primeiro_numero, segundo_numero);
printf("%s%d%s%d", "numerador: ", resultado_multiplicacao.numerador, " denominador: ", resultado_multiplicacao.denominador);
printf("%s", "\n\n=== resultado inverso (primeiro rational_t): \n\n");
if (!(primeiro_numero.numerador == 0)) goto se_5_1;
{
printf("%s", "Não é possível inverter um número racional com numerador 0!");
}
goto fim_se_5;
se_5_1: ;
{
rational_t resultado_inverso = inverso(primeiro_numero);
printf("%s%d%s%d", "numerador: ", resultado_inverso.numerador, " denominador: ", resultado_inverso.denominador);
}
fim_se_5: ;;
printf("%s", "\n\n=== resultado inverso (segundo rational_t): \n\n");
if (!(segundo_numero.numerador == 0)) goto se_7_1;
{
printf("%s", "Não é possível inverter um número racional com numerador 0!");
}
goto fim_se_7;
se_7_1: ;
{
rational_t resultado_inverso_2 = inverso(segundo_numero);
printf("%s%d%s%d", "numerador: ", resultado_inverso_2.numerador, " denominador: ", resultado_inverso_2.denominador);
}
fim_se_7: ;;
printf("%s", "\n\n=== resultado divisao: \n\n");
if (!(segundo_numero.numerador == 0)) goto se_9_1;
{
printf("%s", "Não é possível dividir por um número racional com numerador 0!");
}
goto fim_se_9;
se_9_1: ;
{
rational_t resultado_divisao = divisao(primeiro_numero, segundo_numero);
printf("%s%d%s%d", "numerador: ", resultado_divisao.numerador, " denominador: ", resultado_divisao.denominador);
}
fim_se_9: ;;
vetor_liberar_todos();};
