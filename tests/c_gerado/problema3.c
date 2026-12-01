#include "runtime.h"



Vetor* lerMatriz(int linhas, int colunas) {
Vetor *matriz = vetor_criar(sizeof(Vetor*));vetor_registrar(matriz);
{
int i = 0;
inicio_loop_1: ;
if (!(i < linhas)) goto fim_loop_1;
{
Vetor *linha = vetor_criar(sizeof(double));vetor_registrar(linha);
{
int j = 0;
inicio_loop_3: ;
if (!(j < colunas)) goto fim_loop_3;
{
double valor;
scanf("%lf", &valor);
if (!vetor_inserir(linha, &(double){valor})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
}
continuar_3:
j++;
goto inicio_loop_3;
fim_loop_3: ;
};
if (!vetor_inserir(matriz, &(Vetor*){linha})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
}
continuar_1:
i++;
goto inicio_loop_1;
fim_loop_1: ;
};
return matriz;
};
void imprimirMatriz(Vetor* matriz, int linhas, int colunas) {
{
int i = 0;
inicio_loop_5: ;
if (!(i < linhas)) goto fim_loop_5;
{
{
int j = 0;
inicio_loop_7: ;
if (!(j < colunas)) goto fim_loop_7;
{
printf("%lf%s", *((double*)vetor_obter(*((Vetor**)vetor_obter(matriz, i)), j)), " ");
}
continuar_7:
j++;
goto inicio_loop_7;
fim_loop_7: ;
};
printf("%s", "\n");
}
continuar_5:
i++;
goto inicio_loop_5;
fim_loop_5: ;
};
};
Vetor* somarMatrizes(Vetor* matrizA, Vetor* matrizB, int linhas, int colunas) {
Vetor *resultado = vetor_criar(sizeof(Vetor*));vetor_registrar(resultado);
{
int i = 0;
inicio_loop_9: ;
if (!(i < linhas)) goto fim_loop_9;
{
Vetor *linha = vetor_criar(sizeof(double));vetor_registrar(linha);
{
int j = 0;
inicio_loop_11: ;
if (!(j < colunas)) goto fim_loop_11;
{
double soma = *((double*)vetor_obter(*((Vetor**)vetor_obter(matrizA, i)), j)) + *((double*)vetor_obter(*((Vetor**)vetor_obter(matrizB, i)), j));
if (!vetor_inserir(linha, &(double){soma})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
}
continuar_11:
j++;
goto inicio_loop_11;
fim_loop_11: ;
};
if (!vetor_inserir(resultado, &(Vetor*){linha})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
}
continuar_9:
i++;
goto inicio_loop_9;
fim_loop_9: ;
};
return resultado;
};
Vetor* multiplicarMatrizes(Vetor* matrizA, Vetor* matrizB, int linhasA, int colunasA, int colunasB) {
Vetor *resultado = vetor_criar(sizeof(Vetor*));vetor_registrar(resultado);
{
int i = 0;
inicio_loop_13: ;
if (!(i < linhasA)) goto fim_loop_13;
{
Vetor *linha = vetor_criar(sizeof(double));vetor_registrar(linha);
{
int j = 0;
inicio_loop_15: ;
if (!(j < colunasB)) goto fim_loop_15;
{
double acumulador = 0.000000;
{
int k = 0;
inicio_loop_17: ;
if (!(k < colunasA)) goto fim_loop_17;
{
acumulador = acumulador + (*((double*)vetor_obter(*((Vetor**)vetor_obter(matrizA, i)), k)) * *((double*)vetor_obter(*((Vetor**)vetor_obter(matrizB, k)), j)));
}
continuar_17:
k++;
goto inicio_loop_17;
fim_loop_17: ;
};
if (!vetor_inserir(linha, &(double){acumulador})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
}
continuar_15:
j++;
goto inicio_loop_15;
fim_loop_15: ;
};
if (!vetor_inserir(resultado, &(Vetor*){linha})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
}
continuar_13:
i++;
goto inicio_loop_13;
fim_loop_13: ;
};
return resultado;
};

int main() {
printf("%s", "Insira o numero de linhas e colunas da primeira matriz:\n");
int linhas_a;
int colunas_a;
scanf("%d%d", &linhas_a, &colunas_a);
if (!(linhas_a <= 0 || colunas_a <= 0)) goto se_1_1;
{
printf("%s", "Dimensoes invalidas para a primeira matriz!");
exit(0);
}
goto fim_se_1;
se_1_1: ;
fim_se_1: ;;
printf("%s", "Insira os elementos da primeira matriz:\n");
Vetor *matriz_a = lerMatriz(linhas_a, colunas_a);
printf("%s", "\nInsira o numero de linhas e colunas da segunda matriz:\n");
int linhas_b;
int colunas_b;
scanf("%d%d", &linhas_b, &colunas_b);
if (!(linhas_b <= 0 || colunas_b <= 0)) goto se_3_1;
{
printf("%s", "Dimensoes invalidas para a segunda matriz!");
exit(0);
}
goto fim_se_3;
se_3_1: ;
fim_se_3: ;;
printf("%s", "Insira os elementos da segunda matriz:\n");
Vetor *matriz_b = lerMatriz(linhas_b, colunas_b);
printf("%s", "\nPrimeira matriz:\n");
imprimirMatriz(matriz_a, linhas_a, colunas_a);
printf("%s", "\nSegunda matriz:\n");
imprimirMatriz(matriz_b, linhas_b, colunas_b);
printf("%s", "\nResultado da soma:\n");
if (!(linhas_a == linhas_b && colunas_a == colunas_b)) goto se_5_1;
{
Vetor *resultado_soma = somarMatrizes(matriz_a, matriz_b, linhas_a, colunas_a);
imprimirMatriz(resultado_soma, linhas_a, colunas_a);
}
goto fim_se_5;
se_5_1: ;
{
printf("%s", "Nao e possivel realizar a soma: as matrizes possuem dimensoes diferentes.\n");
}
fim_se_5: ;;
printf("%s", "\nResultado do produto:\n");
if (!(colunas_a == linhas_b)) goto se_7_1;
{
Vetor *resultado_produto = multiplicarMatrizes(matriz_a, matriz_b, linhas_a, colunas_a, colunas_b);
imprimirMatriz(resultado_produto, linhas_a, colunas_b);
}
goto fim_se_7;
se_7_1: ;
{
printf("%s", "Nao e possivel realizar o produto: o numero de colunas da primeira matriz difere do numero de linhas da segunda.\n");
}
fim_se_7: ;;
vetor_liberar_todos();};
