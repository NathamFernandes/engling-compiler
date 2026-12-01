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

static int eh_numerico(CategoriaTipo c) {
    return (c == T_INTEIRO || c == T_FLUTUANTE || c == T_DECIMAL);
}

static int eh_numerico_ou_char(CategoriaTipo c) {
    return (eh_numerico(c) || c == T_CARACTER);
}

static int eh_texto_ou_char(CategoriaTipo c) {
    return (c == T_TEXTO || c == T_CARACTER);
}

static CategoriaTipo promover_numerico(CategoriaTipo c1, CategoriaTipo c2) {
    if (c1 == T_DECIMAL || c2 == T_DECIMAL) return T_DECIMAL;
    if (c1 == T_FLUTUANTE || c2 == T_FLUTUANTE) return T_FLUTUANTE;
    return T_INTEIRO;
}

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

Tipo *tipo_resultado_aritmetico(Tipo *t1, Tipo *t2, RegraTipo regra) {
    if (t1 == NULL || t2 == NULL) return criar_tipo(T_ERRO, NULL, NULL);
    if (t1->categoria == T_ERRO || t2->categoria == T_ERRO) return criar_tipo(T_ERRO, NULL, NULL);

    CategoriaTipo c1 = t1->categoria;
    CategoriaTipo c2 = t2->categoria;

    if (regra == ADICAO_TYPECHECK) {
        if (eh_numerico(c1) && eh_numerico(c2)) {
            return criar_tipo(promover_numerico(c1, c2), NULL, NULL);
        }
        if (eh_texto_ou_char(c1) && eh_texto_ou_char(c2)) {
            return criar_tipo(T_TEXTO, NULL, NULL);
        }
        return criar_tipo(T_ERRO, NULL, NULL);
    }

    if (regra == SUBTRACAO_TYPECHECK || regra == MULTIPLICACAO_TYPECHECK ||
        regra == DIVISAO_TYPECHECK   || regra == EXPONENCIACAO_TYPECHECK) {
        if (eh_numerico(c1) && eh_numerico(c2)) {
            return criar_tipo(promover_numerico(c1, c2), NULL, NULL);
        }
        return criar_tipo(T_ERRO, NULL, NULL);
    }

    return criar_tipo(T_ERRO, NULL, NULL);
}

// função genérica de validação de tipos
int tipos_compativeis(Tipo *tipo1, Tipo *tipo2, RegraTipo REGRA) {
    // se o ponteiro tiver NULL, n deixa passar
    if (tipo1 == NULL || tipo2 == NULL) return 0;

    // 
    if (tipo1->categoria == T_ERRO || tipo2->categoria == T_ERRO) return 1;

    // se for uma operação de <=, <, > ou >=, só deixa a comparação se for 
    // dos tipos: char, int, float, double entre si, e strings, entre si.
    if (REGRA == ORDEM_TYPECHECK) {
        if (eh_numerico_ou_char(tipo1->categoria) && eh_numerico_ou_char(tipo2->categoria))
            return 1;
        if (tipo1->categoria == T_TEXTO && tipo2->categoria == T_TEXTO)
            return 1;
        return 0;
    }

    // se for == ou !=, ele aceita q compare char ou numerico entre si; texto 
    // entre si (strcmp); e booleanos entre si.
    if (REGRA == IGUALDADE_TYPECHECK) {
        if (eh_numerico_ou_char(tipo1->categoria) && eh_numerico_ou_char(tipo2->categoria))
            return 1;
        if (tipo1->categoria == T_BOOLEANO && tipo2->categoria == T_BOOLEANO)
            return 1;
        if (tipo1->categoria == T_TEXTO && tipo2->categoria == T_TEXTO)
            return 1;
        return 0;
    }

    if (REGRA == ADICAO_TYPECHECK || REGRA == SUBTRACAO_TYPECHECK ||
        REGRA == MULTIPLICACAO_TYPECHECK || REGRA == DIVISAO_TYPECHECK ||
        REGRA == EXPONENCIACAO_TYPECHECK) {
        Tipo *res = tipo_resultado_aritmetico(tipo1, tipo2, REGRA);
        int ok = (res->categoria != T_ERRO);
        liberar_tipo(res);
        return ok;
    }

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
