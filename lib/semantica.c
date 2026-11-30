#include "semantica.h"
#include "record.h"
#include <string.h>

static int matriz_coercao[TOTAL_TIPOS][TOTAL_TIPOS] = {
    [T_INTEIRO][T_INTEIRO]       = 1,
    [T_FLUTUANTE][T_FLUTUANTE]   = 1,
    [T_FLUTUANTE][T_INTEIRO]     = 1,
    [T_DECIMAL][T_DECIMAL]       = 1,
    [T_DECIMAL][T_INTEIRO]       = 1,
    [T_DECIMAL][T_FLUTUANTE]     = 1,
    [T_CARACTER][T_CARACTER]     = 1,
    [T_TEXTO][T_TEXTO]           = 1,
    [T_TEXTO][T_CARACTER]        = 1,
    [T_BOOLEANO][T_BOOLEANO]     = 1,
};

Tipo *criar_tipo(CategoriaTipo categoria, const char *nome_tipo, Tipo *subtipo) {
    Tipo *t = (Tipo *) malloc(sizeof(Tipo));
    if (t != NULL) {
        t->categoria = categoria;
        t->nome_tipo = nome_tipo ? strdup(nome_tipo) : NULL;
        t->subtipo = subtipo;
    }
    return t;
}

Tipo *clonar_tipo(Tipo *t) {
    if (t == NULL) return NULL;
    return criar_tipo(t->categoria, t->nome_tipo, clonar_tipo(t->subtipo));
}

int tipos_compativeis(Tipo *tipo1, Tipo *tipo2, RegraTipo REGRA) {
    if (tipo1 == NULL || tipo2 == NULL) return 0;

    if (tipo1->categoria == T_ERRO || tipo2->categoria == T_ERRO) return 1;

    if (tipo1->categoria == T_USUARIO && tipo2->categoria == T_USUARIO) {
        return strcmp(tipo1->nome_tipo, tipo2->nome_tipo) == 0;
    }

    if (tipo1->subtipo != NULL || tipo2->subtipo != NULL) {
        if (tipo1->categoria != tipo2->categoria) return 0;
        return tipos_compativeis(tipo1->subtipo, tipo2->subtipo, REGRA);
    }

    int resultado;
    switch (REGRA) {
        case ATRIBUICAO_TYPECHECK:
            resultado = matriz_coercao[tipo1->categoria][tipo2->categoria];
            break;
        case FUNCAO_TYPECHECK:
        case RELACIONAL_TYPECHECK:
        case CHAMADA_TYPECHECK:
        default:
            resultado = (tipo1->categoria == tipo2->categoria);
            break;
    }

    return resultado;
}

void liberar_tipo(Tipo *t) {
    if (t == NULL) return;
    liberar_tipo(t->subtipo);
    free(t->nome_tipo);
    free(t);
}

const char *tipo_para_c(Tipo *t) {
    if (!t) return "void";
    switch (t->categoria) {
        case T_INTEIRO:
        case T_BOOLEANO:  return "int";
        case T_FLUTUANTE: return "float";
        case T_DECIMAL:   return "double";
        case T_CARACTER:  return "char";
        case T_TEXTO:     return "char*";
        case T_VETOR:     return "Vetor*";
        case T_USUARIO:   return t->nome_tipo ? t->nome_tipo : "void";
        default:          return "int";
    }
}

const char *especificador_tipo(Tipo *t) {
    if (!t) return "";
    switch (t->categoria) {
        case T_INTEIRO:
        case T_BOOLEANO:  return "%d";
        case T_FLUTUANTE: return "%f";
        case T_DECIMAL:   return "%lf";
        case T_CARACTER:  return "%c";
        case T_TEXTO:     return "%s";
        default:          return "";
    }
}

bool verificarCondicaoBool(record *condicao, const char *construcao, int linha) {
    if (condicao == NULL || condicao->type == NULL)
        return false;

    if (condicao->type->categoria == T_ERRO)
        return true;

    CategoriaTipo c = condicao->type->categoria;
    bool aceita = (c == T_BOOLEANO || c == T_INTEIRO);

    if (!aceita) {
        printErro(ERRO_SEMANTICO, linha, "condicao do '%s' deve ser booleana.", construcao);
    }

    return aceita;
}

Parametro *criar_parametro(const char *nome, Tipo *tipo, bool por_referencia) {
    Parametro *p = (Parametro *) malloc(sizeof(Parametro));
    if (p != NULL) {
        p->nome = nome ? strdup(nome) : NULL;
        p->tipo = clonar_tipo(tipo);
        p->por_referencia = por_referencia;
        p->proximo = NULL;
    }
    return p;
}

Parametro *anexar_parametro(Parametro *lista, Parametro *novo) {
    if (lista == NULL) return novo;
    Parametro *atual = lista;
    while (atual->proximo != NULL) {
        atual = atual->proximo;
    }
    atual->proximo = novo;
    return lista;
}

void liberar_parametros(Parametro *lista) {
    while (lista != NULL) {
        Parametro *prox = lista->proximo;
        free(lista->nome);
        liberar_tipo(lista->tipo);
        free(lista);
        lista = prox;
    }
}

bool validar_argumentos(const char *nome_subprog, Parametro *esperados, Parametro *passados, int linha) {
    int pos = 1;
    bool valido = true;

    while (esperados != NULL && passados != NULL) {
        if (!tipos_compativeis(esperados->tipo, passados->tipo, CHAMADA_TYPECHECK)) {
            printErro(ERRO_SEMANTICO, linha,
                      "argumento %d de '%s' tem tipo incompativel.", pos, nome_subprog);
            valido = false;
        }
        esperados = esperados->proximo;
        passados = passados->proximo;
        pos++;
    }

    if (esperados != NULL || passados != NULL) {
        printErro(ERRO_SEMANTICO, linha,
                  "quantidade incorreta de argumentos na chamada de '%s'.", nome_subprog);
        valido = false;
    }

    return valido;
}
