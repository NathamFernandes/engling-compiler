#ifndef SEMANTICA_H
#define SEMANTICA_H

#include <stdbool.h>
#include <stdlib.h>

typedef enum {
    T_INTEIRO,
    T_FLUTUANTE,
    T_DECIMAL,
    T_CARACTER,
    T_TEXTO,
    T_BOOLEANO,
    T_FILA,
    T_PILHA,
    T_DEQUE,
    T_CONJUNTO,
    T_GRAFO,
    T_VETOR,
    T_USUARIO,
    T_PARAMETRO,
    T_VAZIO,
    T_ERRO,
    TOTAL_TIPOS
} CategoriaTipo;

typedef enum {
    ATRIBUICAO_TYPECHECK,
    FUNCAO_TYPECHECK,
    RELACIONAL_TYPECHECK,
    CHAMADA_TYPECHECK,
} RegraTipo;

typedef struct Tipo {
    CategoriaTipo categoria;
    char *nome_tipo;
    struct Tipo *subtipo;
} Tipo;

typedef struct Parametro {
    char *nome;
    Tipo *tipo;
    bool por_referencia;
    struct Parametro *proximo;
} Parametro;

typedef struct record record; 

#include "erros.h"

/* Gerenciamento de Tipos */
Tipo *criar_tipo(CategoriaTipo categoria, const char *nome_tipo, Tipo *subtipo);
Tipo *clonar_tipo(Tipo *t);
int tipos_compativeis(Tipo *tipo1, Tipo *tipo2, RegraTipo REGRA);
void liberar_tipo(Tipo *t);

/* Conversões e Validações Semânticas */
const char *tipo_para_c(Tipo *t);
const char *especificador_tipo(Tipo *t);
bool verificarCondicaoBool(record *condicao, const char *construcao, int linha);

Parametro *criar_parametro(const char *nome, Tipo *tipo, bool por_referencia);
Parametro *anexar_parametro(Parametro *lista, Parametro *novo);
void liberar_parametros(Parametro *lista);
bool validar_argumentos(const char *nome_subprog, Parametro *esperados, Parametro *passados, int linha);

#endif