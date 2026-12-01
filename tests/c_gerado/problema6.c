#include "runtime.h"



int criarNo(Vetor* chaves, Vetor* esq, Vetor* dir, int valor) {
if (!vetor_inserir(chaves, &(int){valor})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
if (!vetor_inserir(esq, &(int){-1})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
if (!vetor_inserir(dir, &(int){-1})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
return vetor_tamanho(chaves) - 1;
};
int inserirNo(Vetor* chaves, Vetor* esq, Vetor* dir, int raiz, int valor) {
if (!(raiz == -1)) goto se_1_1;
{
return criarNo(chaves, esq, dir, valor);
}
goto fim_se_1;
se_1_1: ;
fim_se_1: ;;
if (!(valor <= *((int*)vetor_obter(chaves, raiz)))) goto se_3_1;
{
*((int*)vetor_obter(esq, raiz)) = inserirNo(chaves, esq, dir, *((int*)vetor_obter(esq, raiz)), valor);
}
goto fim_se_3;
se_3_1: ;
{
*((int*)vetor_obter(dir, raiz)) = inserirNo(chaves, esq, dir, *((int*)vetor_obter(dir, raiz)), valor);
}
fim_se_3: ;;
return raiz;
};
void encontrarMinimo(Vetor* chaves, Vetor* esq, int raiz) {
if (!(raiz == -1)) goto se_5_1;
{
printf("%s", "Arvore vazia.\n");
return;
}
goto fim_se_5;
se_5_1: ;
fim_se_5: ;;
int atual = raiz;
int nivel = 0;
inicio_loop_1:
if (!(*((int*)vetor_obter(esq, atual)) != -1)) goto fim_loop_1;
atual = *((int*)vetor_obter(esq, atual));
nivel++;

goto inicio_loop_1;
fim_loop_1: ;;
printf("%s%d%s%d%s", "Chave minima: ", *((int*)vetor_obter(chaves, atual)), " (nivel ", nivel, ")\n");
};
void encontrarMaximo(Vetor* chaves, Vetor* dir, int raiz) {
if (!(raiz == -1)) goto se_7_1;
{
printf("%s", "Arvore vazia.\n");
return;
}
goto fim_se_7;
se_7_1: ;
fim_se_7: ;;
int atual = raiz;
int nivel = 0;
inicio_loop_3:
if (!(*((int*)vetor_obter(dir, atual)) != -1)) goto fim_loop_3;
atual = *((int*)vetor_obter(dir, atual));
nivel++;

goto inicio_loop_3;
fim_loop_3: ;;
printf("%s%d%s%d%s", "Chave maxima: ", *((int*)vetor_obter(chaves, atual)), " (nivel ", nivel, ")\n");
};
void imprimirNivelANivel(Vetor* chaves, Vetor* esq, Vetor* dir, int raiz) {
if (!(raiz == -1)) goto se_9_1;
{
printf("%s", "Arvore vazia.\n");
return;
}
goto fim_se_9;
se_9_1: ;
fim_se_9: ;;
Vetor *filaNos = vetor_criar(sizeof(int));vetor_registrar(filaNos);
Vetor *filaNiveis = vetor_criar(sizeof(int));vetor_registrar(filaNiveis);
if (!vetor_inserir(filaNos, &(int){raiz})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
if (!vetor_inserir(filaNiveis, &(int){0})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
int inicio = 0;
int nivelAtual = 0;
printf("%s", "Nivel 0: ");
inicio_loop_5:
if (!(inicio < vetor_tamanho(filaNos))) goto fim_loop_5;
int idxNo = *((int*)vetor_obter(filaNos, inicio));
int niv = *((int*)vetor_obter(filaNiveis, inicio));
inicio++;
if (!(niv > nivelAtual)) goto se_11_1;
{
nivelAtual = niv;
printf("%s%d%s", "\nNivel ", nivelAtual, ": ");
}
goto fim_se_11;
se_11_1: ;
fim_se_11: ;;
printf("%d%s", *((int*)vetor_obter(chaves, idxNo)), " ");
if (!(*((int*)vetor_obter(esq, idxNo)) != -1)) goto se_13_1;
{
if (!vetor_inserir(filaNos, &(int){*((int*)vetor_obter(esq, idxNo))})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
if (!vetor_inserir(filaNiveis, &(int){niv + 1})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
}
goto fim_se_13;
se_13_1: ;
fim_se_13: ;;
if (!(*((int*)vetor_obter(dir, idxNo)) != -1)) goto se_15_1;
{
if (!vetor_inserir(filaNos, &(int){*((int*)vetor_obter(dir, idxNo))})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
if (!vetor_inserir(filaNiveis, &(int){niv + 1})) { fprintf(stderr, "Erro ao adicionar elemento ao vetor.\n"); exit(EXIT_FAILURE); };
}
goto fim_se_15;
se_15_1: ;
fim_se_15: ;;

goto inicio_loop_5;
fim_loop_5: ;;
printf("%s", "\n");
};

int main() {
Vetor *chaves = vetor_criar(sizeof(int));vetor_registrar(chaves);
Vetor *esq = vetor_criar(sizeof(int));vetor_registrar(esq);
Vetor *dir = vetor_criar(sizeof(int));vetor_registrar(dir);
int raiz = -1;
int qtd;
printf("%s", "Quantos valores deseja inserir na ABB?\n");
scanf("%d", &qtd);
if (!(qtd <= 0)) goto se_17_1;
{
printf("%s", "Quantidade invalida.\n");
exit(0);
}
goto fim_se_17;
se_17_1: ;
fim_se_17: ;;
printf("%s%d%s", "Digite os ", qtd, " valores inteiros:\n");
{
int i = 0;
inicio_loop_7: ;
if (!(i < qtd)) goto fim_loop_7;
{
int val;
scanf("%d", &val);
raiz = inserirNo(chaves, esq, dir, raiz, val);
}
continuar_7:
i++;
goto inicio_loop_7;
fim_loop_7: ;
};
printf("%s", "\n");
encontrarMinimo(chaves, esq, raiz);
encontrarMaximo(chaves, dir, raiz);
printf("%s", "\nArvore nivel a nivel:\n");
imprimirNivelANivel(chaves, esq, dir, raiz);
vetor_liberar_todos();};
