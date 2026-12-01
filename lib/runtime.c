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
