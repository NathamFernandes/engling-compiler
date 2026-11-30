#include <stdlib.h>
#include <string.h>
#include "vetor.h"

Vetor* vetor_criar(size_t datatype) {
    Vetor* vetor;

    vetor->capacidadeTotal = CAPACIDADE_INICIAL;
    vetor->tamanho = 0;
    vetor->tamanhoElemento = datatype;

    vetor->dado = calloc(CAPACIDADE_INICIAL, sizeof(datatype));

    return vetor;
}

int vetor_inserir(Vetor *vetor, const void *dado) {
    if (vetor == NULL || dado == NULL) {
        return 0;
    }

    if (vetor->tamanho >= vetor->capacidadeTotal) {
        return 0;
    }

    memcpy((char*) vetor->dado + vetor->tamanho * vetor->tamanhoElemento, 
            dado, 
            vetor->tamanhoElemento);

    vetor->tamanho++;

    return 1;
}

size_t vetor_tamanho(const Vetor *vetor) {
    return vetor->tamanho;
}
