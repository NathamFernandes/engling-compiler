#ifndef VETOR_H
#define VETOR_H

#include <stddef.h>

#define CAPACIDADE_INICIAL 20

typedef struct {
    void* dado;
    size_t tamanho;
    size_t capacidadeTotal;
    size_t tamanhoElemento;
} Vetor;

Vetor* vetor_criar(size_t datatype);
int vetor_inserir(Vetor* vetor, const void* dado);
size_t vetor_tamanho(const Vetor* vetor);
void* vetor_obter(Vetor* vetor, size_t indice);
void vetor_liberar(Vetor* vetor);

#endif
