#include "runtime.h"
#include <stdlib.h>

static RegistroVetor* vetores = NULL;

void vetor_registrar(Vetor* vetor) {
    if (vetor == NULL) return;

    RegistroVetor *novo = malloc(sizeof(RegistroVetor));

    if (novo == NULL) {
        fprintf(stderr, "Erro ao registrar vetor.\n");
        exit(EXIT_FAILURE);
    }

    novo->vetor = vetor;
    novo->proximo = vetores;
    vetores = novo;
}

void vetor_liberar_todos() {
    RegistroVetor *atual = vetores;

    while (atual != NULL) {
        RegistroVetor *proximo = atual->proximo;

        vetor_liberar(atual->vetor);

        free(atual);
        atual = proximo;
    }

    vetores = NULL;
}

char* concat_texto(const char* a, const char* b) {
    if (a == NULL) a = "";
    if (b == NULL) b = "";

    size_t lenA = strlen(a);
    size_t lenB = strlen(b);

    char* resultado = malloc(lenA + lenB + 1);
    if (resultado == NULL) {
        fprintf(stderr, "Erro ao alocar memoria para concatenacao de texto.\n");
        exit(EXIT_FAILURE);
    }

    memcpy(resultado, a, lenA);
    memcpy(resultado + lenA, b, lenB + 1);

    return resultado;
}