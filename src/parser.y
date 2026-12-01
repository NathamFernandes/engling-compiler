%{
// libs padrão para lidar com strings e etc
#include <stdio.h>
#include <string.h>
#include <stdbool.h>

// libs nossas para estruturas de dados, erros, etc
#include "pilha.h"
#include "hash_table.h"
#include "record.h"
#include "erros.h"
#include "semantica.h"

#define MAX_LACO 64
#define MAX_SE 64

// declaração da tabela de simbolos e pilha com escopos
pilha *pilha_escopos;
HashTable *hash_table;

int yylex(void);
int yyerror(char *s);

// esses caras vem do lexer
extern int yylineno;
extern char * yytext;

// arquivo de entrada (na nosssa linguagem).
extern FILE *yyin;
// arquivo .c de saída (c simplificado)
FILE *arquivo_saida = NULL;

// Struct para gerenciar escopos de loops
typedef struct {
    int id;                 // Atribui identificador unico ao label do laço.
    int ids[MAX_LACO];      // Identificadores dos laços abertos (o id to topo é o id do laço mais interno em um aninhamento).
    int topo;               // Retorna o id do laço mais interno.
} ControleLaco;

ControleLaco lacos;

// Struct para gerenciar condicionais
typedef struct {
    int id;             // Atribui identificador unico a um condicional.
    int ids[MAX_SE];    // Pilha de Identificadores de condicionais se abertos
    int ramos[MAX_SE];  // Identificador do proximo ramo condicional de cada 'se' aberto.
    int topo;           // Retorna o id do condicional mais interno.
} ControleCondicional;

ControleCondicional cond; 
// O type check do tipo função com o tipo de retorno
Tipo *tipo_retorno_atual = NULL;

bool funcao_teve_retorno = false;

int struct_counter = 0;

int novoEscopo(pilha *pilha, const char *prefixo, int *contador);
void fecharEscopo();

static bool simboloConstante(record *r) {
    simbolo *s = buscar_simbolo(hash_table, pilha_escopos, r->code);

    if (s != NULL && s->categoria == CAT_CONSTANTE) {
        return true;
    }

    return false;
}

//const char *tipo_para_c(Tipo *tipo) {
//    if (tipo == NULL) return "void";
//
//    switch (tipo->categoria) {
//        case T_INTEIRO:   return "int";
//        case T_FLUTUANTE: return "float";
//        case T_DECIMAL:   return "double";
//        case T_CARACTER:  return "char";
//        case T_BOOLEANO:  return "int";
//        default:          return NULL;
//    }
//}

%}

// acho que essa union é como uma capsula que armazena o valor atual
// de algum Types ou Token (lexama, ou atributos)
%union {
    int             iValue;
    char            *sValue;
    char            cValue;
    float           fValue;
    struct record   *rec; 
};

// declaração de que Tokens possuem lexemas 
%token <sValue> ID LITERAL_TEXTO
%token <iValue> LITERAL_INTEIRO LITERAL_BOOLEANO
%token <cValue> LITERAL_CARACTER
%token <fValue> LITERAL_FLUTUANTE

// declaração de que Types (LHS) são Records (ver record.h/.c)
%type <rec> cabecalho subprogramas instrucoes
%type <rec> constantes declaracaoConstante tipoUsuario
%type <rec> tipo tipoCast tipoEscalar tipoDimensional
%type <rec> expressao expressaoLogicaE expressaoRelacional expressaoAditiva
%type <rec> expressaoMultiplicativa expressaoExponencial expressaoUnaria
%type <rec> expressaoPosfixa termo sufixoId listaIndexacao
%type <rec> listaExpressoesOpcional listaExpressoes
%type <rec> instrucao condicionalSe listaSenaoSe senaoOpcional 
%type <rec> declaracao atribuicao inicializacao apenasAtribuicao cremento variavel
%type <rec> novoTipoUsuario tipoUsuarioDeclaracoes
%type <rec> parametrosChamada chamadaSubprograma subprograma funcao procedimento
%type <rec> lacoEnquanto lacoPara controle retorno parametros 
%type <rec> chamadaAdicionar

// declaração dos Types (LHS) que são apenas strings
%type <sValue> operadorRelacional operadorUnario

// declaração de tokens usados em declaracoes
%token TIPO             CONSTANTE       FUNCAO
%token PROCEDIMENTO     NOVO    SAIDA   ENTRADA ENCERRAR

// declaração de tokens de tipos primitivos
%token TIPO_INTEIRO     TIPO_CARACTER   TIPO_FLUTUANTE
%token TIPO_DECIMAL     TIPO_TEXTO      TIPO_BOOLEANO

// declaração de tokens de tipos especiais
%token TIPO_FILA    TIPO_PILHA      TIPO_GRAFO
%token TIPO_DEQUE   TIPO_CONJUNTO 

// declaração de token de tipo estruturado
%token TIPO_VETOR   VETOR_ADICIONAR

// declaração de tokens de controle de fluxo
%token SE_TOK           SENAO_TOK       SENAO_SE_TOK
%token PARA_TOK         ENQUANTO_TOK    PARE_TOK
%token ESCOLHA_TOK      CASO_TOK        RETORNE_TOK
%token CONTINUE_TOK     PADRAO_TOK  

// declaração de tokens de operadores aritméticos
%token OPERADOR_INCREMENTO      OPERADOR_DECREMENTO
%token OPERADOR_SOMA            OPERADOR_SUBTRACAO
%token OPERADOR_MULTIPLICACAO   OPERADOR_DIVISAO
%token OPERADOR_MODULO          OPERADOR_EXPONENCIACAO
%token OPERADOR_TAMANHO

// declaração de tokens de operadores lógicos
%token OPERADOR_OU      OPERADOR_E      OPERADOR_NEGACAO

// declaração de tokens de operadores relacionais
%token MENOR                    MAIOR
%token OPERADOR_ATRIBUICAO      OPERADOR_DIFERENTE      
%token OPERADOR_IGUAL           OPERADOR_MENOR_IGUAL  
%token OPERADOR_MAIOR_IGUAL  

// declaração de tokens de pontuação
%token VIRGULA      DOIS_PONTOS     TERMINADOR    
%token PONTO

// declaração de tokens de agrupamento/escopo
%token A_PARENTESE      F_PARENTESE
%token A_CHAVE          F_CHAVE
%token A_COLCHETE       F_COLCHETE

// regra inicial da gramática
%start programa

%%

programa    : cabecalho subprogramas instrucoes { 
                // se n capturou nenhum erro, faz a compilação para C simplificado
                if (totalErros() == 0) {
                    // concatena os códigos de "cabecalho", "subprogramas" e "instrucoes"
                    char *temp_final = cat("#include \"runtime.h\"\n\n", $1->code, "\n", $2->code, "\n");
                    char *codigo_final = cat(temp_final, "int main() {\n", $3->code, "vetor_liberar_todos();", "};");
                    // se o arquivo de saida não for um ponteiro null, cospe o C simplificado no arquivo
                    // se for null, ai só faz um printf no console mesmo do C simplificado
                    if (arquivo_saida != NULL) {
                        fprintf(arquivo_saida, "%s\n", codigo_final);
                    } else {
                        printf("%s\n", codigo_final);
                    }

                    // libera ponteiro do char* declarado. mt importante sempre dar free.
                    free(temp_final);
                    free(codigo_final);
                } else {
                    // se tiver erro, mostra quantos
                    printf("Compilação abortada com %d erros(s).\n", totalErros());
                }

                // libera os records dos não terminais RHS "cabecalho", "subprogramas", "instrucoes"
                freeRecord($1);
                freeRecord($2);
                freeRecord($3);
            }
            ;

cabecalho   : constantes tipoUsuario    {
                // concat de código dos não terminais
                char *code = cat($1->code, "\n", $2->code, "", "");

                // free dos records 
                freeRecord($1);
                freeRecord($2);

                /* $$ é o "retorno" do LHS.
                    logo, aqui está criando um record (é como uma capsula)
                    onde o LHS "cabecalho" vai receber essa capsula.
                    é como os nós filhos de comunicam com os pais, na árvore. */

                // cria record para $$ com a concatenação "code" e type NULL
                $$ = createRecord(strdup(code), NULL);

                // libera o ponteiro de "code"
                free(code);
            } 
            ; 

constantes  :                                           { 
                // se não tiver constantes, ele só "sobe" o record para o pai
                $$ = createRecord(strdup(""), NULL); 
            }  
            | constantes declaracaoConstante TERMINADOR { 
                // concatenação
                char *code = cat($1->code, "", $2->code, ";\n", "");
                // free dos não terminais
                freeRecord($1);
                freeRecord($2);
                // subida record com codigo concatenado para o pai
                $$ = createRecord(strdup(code), NULL);    
                // free no ponteiro
                free(code);
            }   
            ; 

declaracaoConstante : CONSTANTE tipo ID OPERADOR_ATRIBUICAO expressao { 
                        // aqui começa com a inicialização do record. 
                        $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));
                        
                        // faz a busca de achou "ID" na tabela de simbolos.
                        simbolo *sym_1 = buscar_simbolo(hash_table, pilha_escopos, $3);

                        // se achou o simbolo, quer dizer que essa variável ja existe e está sendo redeclarada
                        if (sym_1 != NULL) {
                            printErro(ERRO_SEMANTICO, yylineno, "constante '%s' já declarada na linha %d.", $3, sym_1->linha_declaracao);
                            // se tiver erro, vai pro GOTO fim_declaracaoConstante
                            goto fim_declaracaoConstante;
                        }

                        // aqui faz a validação de tipos (coerção está envolvida). consultar a função para mais informações
                        // basicamente compara se o tipo do não terminal "tipo" pode receber o tipo do não terminal "expressao"
                        if (!tipos_compativeis($2->type, $5->type, ATRIBUICAO_TYPECHECK)) {
                            printErro(ERRO_SEMANTICO, yylineno, "tipo incompativel na declaração da constante '%s'.", $3);
                            // se tiver erro, vai pro GOTO fim_declaracaoConstante
                            goto fim_declaracaoConstante;
                        }

                        // se não tiver nenhum problema, insere o novo simbolo na tabela de simbolos
                        inserir_simbolo(hash_table, pilha_escopos, $3, $2->type, CAT_CONSTANTE, yylineno);
                        // como n teve erros, faz free nos atributos do record pra colocar os novos
                        free($$->code);
                        liberar_tipo($$->type);

                        // code recebe a concatenação do texto em C simplificado da declaração de constante
                        char *temp = cat("const ", $2->code, " ", $3, " = ");
                        $$->code = cat(temp, $5->code, "", "", "");
                        // o tipo recebe justamente o não terminal "tipo", que está na segunda posição. 
                        $$->type = clonar_tipo($2->type);

                        // free no ponteiro
                        free(temp);

                    // label de goto onde termina a semantica, fazendo free nos records e ponteiro. 
                    fim_declaracaoConstante:
                        freeRecord($2);
                        freeRecord($5);
                        free($3);
                    }
                    ;

tipoUsuario :                                           { $$ = createRecord(strdup(""), NULL); }
            | tipoUsuario novoTipoUsuario TERMINADOR    { 
                // concatenação
                char *code_tipoUsuario = cat($1->code, "", $2->code, ";\n", "");
                // free dos não terminais
                freeRecord($1);
                freeRecord($2);
                // subida record com codigo concatenado para o pai
                $$ = createRecord(strdup(code_tipoUsuario), NULL);    
                // free no ponteiro
                free(code_tipoUsuario);
             }
            ;

novoTipoUsuario : TIPO A_CHAVE {
                    char escopo_tmp[32];
                    sprintf(escopo_tmp, "struct_%d", struct_counter++);
                    push(pilha_escopos, escopo_tmp);
                  } tipoUsuarioDeclaracoes F_CHAVE ID {
                    $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));

                    pop(pilha_escopos);

                    simbolo *sym_3 = buscar_simbolo(hash_table, pilha_escopos, $6);
                          
                    if (sym_3 != NULL) {
                        printErro(ERRO_SEMANTICO, yylineno, "tipo '%s' já declarado na linha %d.", $6, sym_3->linha_declaracao);
                        goto fim_novoTipoUsuario;
                    }

                    Tipo *t_usuario = criar_tipo(T_USUARIO, $6, NULL);
                    inserir_simbolo(hash_table, pilha_escopos, $6, t_usuario, CAT_TIPO_USUARIO, yylineno);

                    char nomeLigacao[128];
                    char escopoAtributos[32];
                    snprintf(nomeLigacao, sizeof(nomeLigacao), "%s@atributos", $6);
                    sprintf(escopoAtributos, "struct_%d", struct_counter - 1);

                    Tipo *tipoLigacao = criar_tipo(T_VAZIO, escopoAtributos, NULL);   // só embrulha o nome do escopo
                    inserir_simbolo(hash_table, pilha_escopos, nomeLigacao, tipoLigacao, CAT_TIPO_USUARIO, yylineno);
                    liberar_tipo(tipoLigacao);   // o inserir_simbolo guardou a própria cópia

                    free($$->code);
                    liberar_tipo($$->type);

                    $$->code = cat("typedef struct {\n", $4->code, "} ", $6, "");
                    $$->type = t_usuario;

                fim_novoTipoUsuario:
                    freeRecord($4);
                    free($6);
                }
                ;

tipoUsuarioDeclaracoes  : declaracao TERMINADOR {
                            $$ = createRecord(cat("    ", $1->code, ";\n", "", ""), NULL);
                            freeRecord($1);
                        }
                        | declaracao TERMINADOR tipoUsuarioDeclaracoes {
                            char *linha = cat("    ", $1->code, ";\n", "", "");
                            $$ = createRecord(cat(linha, $3->code, "", "", ""), NULL);
                            free(linha);
                            freeRecord($1);
                            freeRecord($3);
                        }
                        ;

subprogramas    :                                       { $$ = createRecord(strdup(""), NULL); }
                | subprogramas subprograma TERMINADOR   { 
                    // concatenação
                    char *code_subprogramas = cat($1->code, "", $2->code, ";\n", "");
                    // free dos não terminais
                    freeRecord($1);
                    freeRecord($2);
                    // subida record com codigo concatenado para o pai
                    $$ = createRecord(strdup(code_subprogramas), NULL);    
                    // free no ponteiro
                    free(code_subprogramas);
                }
                ;

subprograma     : funcao { $$ = $1; }
                | procedimento { $$ = $1; }
                ;
 
funcao  : FUNCAO tipo ID A_PARENTESE
        {
        simbolo *sym_func = buscar_simbolo(hash_table, pilha_escopos, $3);
        
        if (sym_func != NULL) {
            printErro(ERRO_SEMANTICO, yylineno, "função '%s' já declarada na linha %d.", $3, sym_func->linha_declaracao);
        } else {
            inserir_simbolo(hash_table, pilha_escopos, $3, $2->type, CAT_FUNCAO, yylineno);
        }

        char escopo_func[64];
        
        snprintf(escopo_func, sizeof(escopo_func), "func_%s", $3);
        push(pilha_escopos, escopo_func);

        // guarda o tipo para typcheck ao identificar um token "retorno"
        tipo_retorno_atual = clonar_tipo($2->type);
        // flag para validar se a função teve retorno - muda para true quando encontra um return no escopo da função
        funcao_teve_retorno = false;
        }
        parametros F_PARENTESE A_CHAVE
        {
            simbolo *sym_func = buscar_simbolo(hash_table, pilha_escopos, $3);

            if (sym_func != NULL && sym_func->params == NULL) {
                sym_func->params = $6->params;
                $6->params = NULL;
            }
         }
         instrucoes F_CHAVE
         {
             $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));

             if (!funcao_teve_retorno) {
                 printErro(ERRO_SEMANTICO, yylineno, "função '%s' deve possuir ao menos um comando 'retorne'.", $3);
                 goto fim_funcao;
             }

             free($$->code);
             liberar_tipo($$->type);

             char *cabecalho_fn = cat($2->code, " ", $3, "(", $6->code);
             $$->code = cat(cabecalho_fn, ") {\n", $10->code, "}", "");
             $$->type = clonar_tipo($2->type);
             free(cabecalho_fn);

         fim_funcao:
             pop(pilha_escopos);
             liberar_tipo(tipo_retorno_atual);
             tipo_retorno_atual = NULL;

             freeRecord($2);
             free($3);
             freeRecord($6);
             freeRecord($10);
         }
       ;

procedimento : PROCEDIMENTO ID A_PARENTESE
               {
                   simbolo *sym_proc = buscar_simbolo(hash_table, pilha_escopos, $2);

                   if (sym_proc != NULL) {
                       printErro(ERRO_SEMANTICO, yylineno, "procedimento '%s' já declarado na linha %d.", $2, sym_proc->linha_declaracao);
                   } else {
                       Tipo *t_vazio = criar_tipo(T_VAZIO, NULL, NULL);
                       inserir_simbolo(hash_table, pilha_escopos, $2, t_vazio, CAT_PROCEDIMENTO, yylineno);
                       liberar_tipo(t_vazio);
                   }

                   char escopo_proc[64];
                   snprintf(escopo_proc, sizeof(escopo_proc), "proc_%s", $2);
                   push(pilha_escopos, escopo_proc);

                   tipo_retorno_atual = criar_tipo(T_VAZIO, NULL, NULL);
                   funcao_teve_retorno = false;
               }
               parametros F_PARENTESE A_CHAVE
               {
                   simbolo *sym_proc = buscar_simbolo(hash_table, pilha_escopos, $2);

                   if (sym_proc != NULL && sym_proc->params == NULL) {
                       sym_proc->params = $5->params;
                       $5->params = NULL;
                   }
               }
               instrucoes F_CHAVE
               {
                   char *cabecalho_proc = cat("void ", $2, "(", $5->code, ") {\n");
                   $$ = createRecord(cat(cabecalho_proc, $9->code, "}", "", ""), NULL);

                   pop(pilha_escopos);
                   liberar_tipo(tipo_retorno_atual);
                   tipo_retorno_atual = NULL;

                   free(cabecalho_proc);
                   free($2);
                   freeRecord($5);
                   freeRecord($9);
               }
             ;

parametros  : { $$ = createRecord(strdup(""), NULL); }
            | tipo ID {
               simbolo *sym = buscar_simbolo(hash_table, pilha_escopos, $2);

               if (sym != NULL) {
                   printErro(ERRO_SEMANTICO, yylineno, "parâmetro '%s' duplicado.", $2);
                   $$ = createRecord(strdup(""), NULL);
               } else {
                   inserir_simbolo(hash_table, pilha_escopos, $2, $1->type, CAT_VARIAVEL, yylineno);
                   // o createRecord, no type, é NULL, pq "parametros" não tem um TIPO, e sim uma lista de tipos, etc.
                   $$ = createRecord(cat($1->code, " ", $2, "", ""), NULL);
                   // adiciona mais um nó nos params do Record. 
                   $$->params = criar_parametro($2, $1->type, false);
               }

               freeRecord($1);
               free($2);
            }
            | tipo ID VIRGULA parametros {
               simbolo *sym = buscar_simbolo(hash_table, pilha_escopos, $2);

               if (sym != NULL) {
                   printErro(ERRO_SEMANTICO, yylineno, "parâmetro '%s' duplicado.", $2);
                   $$ = createRecord(strdup(""), NULL);
               } else {
                   inserir_simbolo(hash_table, pilha_escopos, $2, $1->type, CAT_VARIAVEL, yylineno);
                   char *atual = cat($1->code, " ", $2, "", "");
                   $$ = createRecord(cat(atual, ", ", $4->code, "", ""), NULL);
                   $$->params = anexar_parametro(criar_parametro($2, $1->type, false), $4->params);
                   $4->params = NULL;
                   free(atual);
               }

               freeRecord($1);
               free($2);
               freeRecord($4);
           }
           ;

parametrosChamada
    : /* vazio */ {
        $$ = createRecord(strdup(""), NULL);
        $$->formato = strdup("");
        $$->args_end = strdup("");
    }
    | expressao {
        const char *esp = especificador_tipo($1->type);

        if ($1->type->categoria != T_ERRO && strlen(esp) == 0) {
            printErro(ERRO_SEMANTICO, yylineno, "tipo invalido para entrada/saida.");
        }

        $$ = createRecord(strdup($1->code), NULL);
        $$->params = criar_parametro(NULL, $1->type, false);
        $$->formato = strdup(esp);
        $$->args_end = ($1->type->categoria == T_TEXTO)
                       ? strdup($1->code)
                       : cat("&", $1->code, "", "", "");

        freeRecord($1);
    }
    | expressao VIRGULA parametrosChamada {
        const char *esp = especificador_tipo($1->type);

        if ($1->type->categoria != T_ERRO && strlen(esp) == 0) {
            printErro(ERRO_SEMANTICO, yylineno, "tipo invalido para entrada/saida.");
        }

        char *arg_atual_s = ($1->type->categoria == T_TEXTO)
                            ? strdup($1->code)
                            : cat("&", $1->code, "", "", "");

        $$ = createRecord(cat($1->code, ", ", $3->code, "", ""), NULL);
        $$->params = anexar_parametro(criar_parametro(NULL, $1->type, false), $3->params);
        $3->params = NULL;
        $$->formato = cat(esp, $3->formato, "", "", "");
        $$->args_end = cat(arg_atual_s, ", ", $3->args_end, "", "");

        free(arg_atual_s);
        freeRecord($1);
        freeRecord($3);
    }
    ;

instrucoes  :                                   { $$ = createRecord(strdup(""), NULL); }
            | instrucao TERMINADOR instrucoes   { 
                $$ = createRecord(cat($1->code, ";\n", $3->code, "", ""), NULL); 
                freeRecord($1); 
                freeRecord($3); 
            } 
            ;

instrucao   : declaracao            { $$ = $1; } 
            | atribuicao            { $$ = $1; }
            | condicionalSe         { $$ = $1; }
            | condicionalCaso       {}
            | lacoPara              { $$ = $1; }
            | lacoEnquanto          { $$ = $1; }
            | chamadaSubprograma    { $$ = $1; }
            | controle              { $$ = $1; }
            | retorno               { $$ = $1; }
            | chamadaAdicionar      { $$ = $1; }
            ;

atribuicao          : inicializacao       { $$ = $1; }
                    | apenasAtribuicao       { $$ = $1; }
                    ;

inicializacao : declaracao OPERADOR_ATRIBUICAO expressao  {
    /* Exemplo usado nos comentários:   inteiro idade = 20;
     *
     * Quando esta ação roda, o parser já reconheceu a linha inteira:
     *   $1 = record de 'declaracao'  -> code: "int idade"  | type: T_INTEIRO
     *   $2 = o token '='             -> não carrega valor, por isso não é usado
     *   $3 = record de 'expressao'   -> code: "20"         | type: T_INTEIRO */

    bool tiposCompativeis = tipos_compativeis($1->type, $3->type, ATRIBUICAO_TYPECHECK);
    /* Pergunta: "um valor do tipo $3 pode ser guardado numa variável do tipo $1?"
     * A ordem importa: (destino, origem), e a função é direcional.
     *   inteiro idade = 20;      -> (inteiro, inteiro)   -> true
     *   flutuante f = 20;        -> (flutuante, inteiro) -> true  (inteiro vira flutuante)
     *   inteiro n = 1.5;         -> (inteiro, flutuante) -> false (perderia a parte decimal)
     *   inteiro n = "texto";     -> (inteiro, texto)     -> false
     * O 'bool' exige #include <stdbool.h> no prólogo do parser.y. */

    if (!tiposCompativeis) {
        /* Só entra aqui nos exemplos "false" acima, como  inteiro n = 1.5; */
        printErro(ERRO_SEMANTICO, yylineno, "Tipos incompativeis na atribuicao.");
        /* Imprime algo como "erro semântico na linha 7: Tipos incompativeis..."
         * e incrementa o contador de erros. A análise continua para achar outros
         * erros, mas, no fim, o programa vê totalErros() > 0 e não gera o C. */
    }

    $$ = createRecord(cat($1->code, " = ", $3->code, "", ""), NULL);
    /* Monta o código C da inicialização juntando os pedaços:
     *   "int idade" + " = " + "20"   ->   "int idade = 20"
     * O ';' não entra aqui: quem o acrescenta é a regra 'instrucoes'.
     * O 2º argumento é NULL porque uma atribuição não é uma expressão, ou seja,
     * não tem tipo para repassar. Quem usa o resultado só precisa do código. */

    freeRecord($1);
    /* Libera o record de "int idade". O cat() já copiou o texto para a string
     * nova do $$, então o original não é mais necessário. */

    freeRecord($3);
    /* Libera o record de "20", pelo mesmo motivo. */
}
;
                        ;

variavel
    : ID                                            {
        /* Exemplo usado nos comentários:   idade = 21;
         *
         * Esta regra reconhece o LADO ESQUERDO de uma atribuição.
         * Quando a ação roda, o lexer já entregou o token ID:
         *   $1 = string "idade" (alocada com strdup no lexer, então é nossa) */

        simbolo *s = buscar_simbolo(hash_table, pilha_escopos, $1);
        /* Procura "idade" na tabela de símbolos, do escopo atual subindo até o global.
         *   Achou  -> s aponta para o símbolo (com categoria e tipo)
         *   Não achou -> s == NULL
         * Exemplo: se antes houve `inteiro idade = 20;`, s->tipo é T_INTEIRO
         * e s->categoria é CAT_VARIAVEL. */

        Tipo *tipoDaVariavel;
        /* Vai guardar o tipo que esta variável terá como atributo. Cada ramo
         * abaixo atribui um valor, então nunca é lido sem inicializar. */

        if (s == NULL) {
            printErro(ERRO_SEMANTICO, yylineno, "identificador %s nao declarado.", $1);
            tipoDaVariavel = criar_tipo(T_ERRO, NULL, NULL);
        } else {
            tipoDaVariavel = clonar_tipo(s->tipo);
        }
        /* Copia o tipo da tabela (T_INTEIRO no exemplo). É cópia, e não o
         * ponteiro da tabela, porque o record vai liberar este Tipo com
         * freeRecord; liberar o original da tabela corromperia os próximos usos. */

        $$ = createRecord(strdup($1), tipoDaVariavel);
        /* Monta o record que sobe para a regra de atribuição:
         *   code = "idade"   (o texto C do lado esquerdo, igual ao nome)
         *   type = T_INTEIRO (ou T_ERRO nos casos de erro)
         * A regra seguinte usa o type para checar `idade = 1.5;` (incompatível)
         * e o code para montar "idade = 21". */

        free($1);
        /* Libera a string "idade" que o lexer alocou. O strdup acima já fez uma
         * cópia para o record, então o original não é mais necessário. */
    }
    | variavel PONTO ID                             
    {
        Tipo* tipoAtributo;

        if ($1->type->categoria == T_ERRO) {
            tipoAtributo = criar_tipo(T_ERRO, NULL, NULL);
        }
        else if ($1->type->categoria != T_USUARIO) {
            printErro(ERRO_SEMANTICO, yylineno, "acesso a campo '%s' em algo que nao e um tipo composto.", $3);
            tipoAtributo = criar_tipo(T_ERRO, NULL, NULL);
        }
        else {
            char nomeLigacao[32];
            snprintf(nomeLigacao, sizeof(nomeLigacao), "%s@atributos", $1->type->nome_tipo);
            simbolo* ligacao = buscar_simbolo(hash_table, pilha_escopos, nomeLigacao);

            simbolo* atributo = NULL;

            if (ligacao != NULL) {
                char escopoAtributos[32];
                snprintf(escopoAtributos, sizeof(escopoAtributos), "%s", ligacao->tipo->nome_tipo);

                
                push(pilha_escopos, escopoAtributos);
                atributo = buscar_simbolo(hash_table, pilha_escopos, $3);
                pop(pilha_escopos);

                char prefixo[40];
                sprintf(prefixo, "%s_", escopoAtributos);

                if (atributo != NULL && strncmp(atributo->chave, prefixo, strlen(prefixo)) != 0) {
                    atributo = NULL;
                }
            }

            if (atributo == NULL) {
                printErro(ERRO_SEMANTICO, yylineno, "o tipo '%s' não possui o atributo '%s'.", $1->type->nome_tipo, $3);
                tipoAtributo = criar_tipo(T_ERRO, NULL, NULL);
            }
            else {
                tipoAtributo = clonar_tipo(atributo->tipo);
            }

            $$ = createRecord(cat($1->code, ".", $3, "", ""), tipoAtributo);

            free($3);
            freeRecord($1);
        }
    }
    | variavel A_COLCHETE expressao F_COLCHETE      
    {
        if ($1->type->categoria != T_VETOR) {
            printErro(ERRO_SEMANTICO, yylineno, "indexacao aplicada a uma variavel que nao e vetor.");
        }
        else if ($3->type->categoria != T_INTEIRO) {
            printErro(ERRO_SEMANTICO, yylineno, "indice de vetor deve ser do tipo inteiro.");
        }
        else {
            //char *codigo = cat($1->code, "[", $3->code, "]", "");
            Tipo *tipoElemento = clonar_tipo($1->type->subtipo);
            const char* tipoC = tipo_para_c(tipoElemento);

            char *acesso = cat(
                "*((",
                tipoC,
                "*)vetor_obter(",
                "",
                ""
            );

            char *parte2 = cat(
                acesso,
                $1->code,
                ", ",
                $3->code,
                ""
            );

            char *codigo = cat(
                parte2,
                "))",
                "",
                "",
                ""
            );

            $$ = createRecord(codigo, tipoElemento);
        }

        freeRecord($1);
        freeRecord($3);
    }
    ;

apenasAtribuicao : variavel OPERADOR_ATRIBUICAO expressao            {
    bool constante = simboloConstante($1);

    if (constante) {
        printErro(ERRO_SEMANTICO, yylineno, "não é possivel modificar a constante '%s'.", $1->code);
    }
    /* Exemplo:   idade = 21;   (com 'idade' já declarada como inteiro)
     *
     * Quando esta ação roda, o parser já reconheceu a linha inteira:
     *   $1 = record de 'variavel'  -> code: "idade"  | type: T_INTEIRO
     *   $2 = o token '='           -> não carrega valor, por isso não é usado
     *   $3 = record de 'expressao' -> code: "21"     | type: T_INTEIRO
     *
     * Diferença para 'inicializacao': aqui NINGUÉM insere símbolo na tabela. A
     * variável já tem que existir, e quem confere isso é a regra 'variavel'. */

    int tiposCompativeis = tipos_compativeis($1->type, $3->type, ATRIBUICAO_TYPECHECK);
    /* Pergunta: "um valor do tipo $3 pode ser guardado numa variável do tipo $1?"
     * A ordem importa: (destino, origem), e a função é direcional.
     *   idade = 21;     -> (inteiro, inteiro)   -> 1 (verdadeiro)
     *   f = 21;         -> (flutuante, inteiro) -> 1 (inteiro vira flutuante)
     *   idade = 1.5;    -> (inteiro, flutuante) -> 0 (perderia a parte decimal)
     *   idade = "ana";  -> (inteiro, texto)     -> 0
     * Se a variável não existe (`z = 1;`), $1->type é T_ERRO, que a função aceita
     * de propósito: o erro de "não declarado" já foi dado em 'variavel', e aqui
     * não sai uma segunda mensagem para a mesma linha. */

    if (!tiposCompativeis) {
        /* Só entra nos exemplos "0" acima, como  idade = 1.5; */
        printErro(ERRO_SEMANTICO, yylineno, "tipo incompativel na atribuicao.");
        /* Imprime algo como "erro semântico na linha 6: tipo incompativel na atribuicao."
         * e conta o erro. A análise continua para achar outros erros, e no fim
         * totalErros() > 0 impede a geração do C. */
    }

    $$ = createRecord(cat($1->code, " = ", $3->code, "", ""), NULL);
    /* Monta o código C juntando os pedaços:
     *   "idade" + " = " + "2   1"   ->   "idade = 21"
     * Funciona também com vetor, porque o code de 'variavel' já vem montado:
     *   v[2] = 7;   ->   "v[2] = 7"
     * O ';' não entra aqui: quem o acrescenta é a regra 'instrucoes'. Isso é
     * importante porque esta regra também é usada no cabeçalho do 'para'
     * (`for (...; ...; i = i + 1)`), onde um ';' extra quebraria o C.
     * O 2º argumento é NULL porque uma atribuição não é expressão: não tem tipo
     * para repassar. */

    freeRecord($1);
    /* Libera o record de "idade". O cat() já copiou o texto para a string nova
     * do $$, então o original não é mais necessário. */

    freeRecord($3);
    /* Libera o record de "21", pelo mesmo motivo. */
}
                        | cremento                                          { $$ = $1; }
                        ;

cremento : variavel OPERADOR_INCREMENTO                      {
    if (simboloConstante($1)) {
        printErro(ERRO_SEMANTICO, yylineno, "não é possível modificar a constante '%s'.", $1->code);
    }
    //simbolo *s = buscar_simbolo(hash_table, pilha_escopos, $1->code);

    //if (s != NULL && s->categoria == CAT_CONSTANTE)
    //    printErro(ERRO_SEMANTICO, yylineno, "não é possível modificar a constante '%s'.", $1->code);

    /* Exemplo usado nos comentários:   idade++;   (com 'idade' declarada como inteiro)
     *
     * Quando esta ação roda, o parser já reconheceu "idade++":
     *   $1 = record de 'variavel'  -> code: "idade"  | type: T_INTEIRO
     *   $2 = o token '++'          -> não carrega valor, por isso não é usado
     *
     * Aqui não há expressão do lado direito, então não existe checagem de
     * compatibilidade entre dois tipos. O que se verifica é se a PRÓPRIA
     * variável aceita o operador. */

    CategoriaTipo c = $1->type->categoria;
    /* Pega só a "família" do tipo da variável, que é o que interessa aqui:
     *   idade     -> T_INTEIRO
     *   altura    -> T_FLUTUANTE
     *   nome      -> T_TEXTO
     *   z (não declarada) -> T_ERRO (a regra 'variavel' sempre devolve um tipo,
     *                                então o ponteiro $1->type nunca é NULL) */

    if (c != T_ERRO && c != T_INTEIRO && c != T_FLUTUANTE && c != T_DECIMAL) {
        /* Só entra se o tipo NÃO for numérico, e também NÃO for T_ERRO.
         * Exemplos que entram:  nome++;  (texto)    ativo++;  (booleano)
         * Exemplos que não entram: idade++; (inteiro)   altura++; (flutuante)
         * O T_ERRO fica de fora de propósito: em `z++;` com 'z' inexistente, o erro
         * "identificador z nao declarado" já foi dado em 'variavel', e aqui
         * não sai uma segunda mensagem para a mesma linha. */
        printErro(ERRO_SEMANTICO, yylineno, "operador '++' exige variável numérica.");
        /* "erro semântico na linha 4: operador '++' exige variável numérica."
         * e conta o erro. No fim, totalErros() > 0 impede a geração do C. */
    }

    $$ = createRecord(cat($1->code, "++", "", "", ""), NULL);
    /* Monta o código C juntando os pedaços:
     *   "idade" + "++"   ->   "idade++"
     * Funciona também com vetor, porque o code de 'variavel' já vem montado:
     *   v[2]++;   ->   "v[2]++"
     * O ';' não entra aqui: quem o acrescenta é a regra 'instrucoes'. Isso importa
     * porque esta regra também aparece no cabeçalho do 'para'
     * (`for (inteiro i = 0; i < 3; i++)`), onde um ';' extra quebraria o C.
     * O 2º argumento é NULL porque `idade++;` é uma instrução, e não uma
     * expressão com tipo para repassar. */

    freeRecord($1);
    /* Libera o record de "idade". O cat() já copiou o texto para a string nova
     * do $$, então o original não é mais necessário. */
}

                    |
                    variavel OPERADOR_DECREMENTO 
                    {
                        if (simboloConstante($1)) {
                            printErro(ERRO_SEMANTICO, yylineno, "não é possível modificar a constante '%s'.", $1->code);
                        }

                        CategoriaTipo c = $1->type->categoria;

                        if (c != T_ERRO && c != T_INTEIRO && c != T_FLUTUANTE && c != T_DECIMAL) {
                            printErro(ERRO_SEMANTICO, yylineno, "operador '++' exige variável numérica.");
                        }

                        $$ = createRecord(cat($1->code, "--", "", "", ""), NULL);

                        freeRecord($1);
                    }
                    ;

declaracao          : tipo ID                                              {   
                        $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));

                        simbolo *sym_2 = buscar_simbolo(hash_table, pilha_escopos, $2);
                        
                        if (sym_2 != NULL) {
                            printErro(ERRO_SEMANTICO, yylineno, "variável '%s' já declarada na linha %d.", $2, sym_2->linha_declaracao);
                            goto fim_declaracao;
                        }
                        
                        inserir_simbolo(hash_table, pilha_escopos, $2, $1->type, CAT_VARIAVEL, yylineno);

                        free($$->code);
                        liberar_tipo($$->type);

                        if ($1->type->categoria == T_VETOR) {
                            const char *tipoElemento = tipo_para_c($1->type->subtipo);

                            if (tipoElemento == NULL) {
                                printErro(ERRO_SEMANTICO, yylineno, "tipo de elemento nao suportado pelo vetor.");

                                $$->type = criar_tipo(T_ERRO, NULL, NULL);
                                $$->code = strdup("");
                            }
                            else {
                                char *declacao = cat(
                                    "Vetor *",
                                    $2,
                                    " = vetor_criar(sizeof(",
                                    (char *)tipoElemento,
                                    "));"
                                );

                                //char *registro = cat(
                                //    declacao,
                                //    "vetor_registrar(",
                                //    $2,
                                //    ")",
                                //    ""
                                //);
                                $$->code = cat(
                                    declacao,
                                    "vetor_registrar(",
                                    $2,
                                    ")",
                                    ""
                                );

                                //$$->code = cat(
                                //    "Vetor *",
                                //    $2,
                                //    " = vetor_criar(sizeof(",
                                //    (char *)tipoElemento,
                                //    "))"
                                //);
                                $$->type = clonar_tipo($1->type);
                            }
                        }
                        else {
                            $$->code = cat($1->code, " ", $2, "", "");

                            $$->type = clonar_tipo($1->type);
                        }

                        //$$->code = cat($1->code, " ", $2, "", "");
                        //$$->type = clonar_tipo($1->type);
                        
                    fim_declaracao:
                        freeRecord($1);
                        free($2);
                    } 
                    ;

condicionalSe : SE_TOK A_PARENTESE expressao F_PARENTESE A_CHAVE
                {
                    // Ação 6: roda logo depois da "{"
                    int condId = novoEscopo(pilha_escopos, "bloco_se", &cond.id);

                    cond.ids[cond.topo]   = condId;
                    cond.ramos[cond.topo] = 1;      // o ramo 0 é este; o próximo será o 1
                    cond.topo++;

                    $<iValue>$ = condId;            // lido na ação final como $<iValue>6
                }
                instrucoes
                {
                    pop(pilha_escopos);
                }
                F_CHAVE listaSenaoSe senaoOpcional
                {
                    // SE_TOK(1) A_PARENTESE(2) expressao(3) F_PARENTESE(4) A_CHAVE(5)
                    // ação(6) instrucoes(7) ação(8) F_CHAVE(9) listaSenaoSe(10) senaoOpcional(11)
                    int id = $<iValue>6;
                    char strId[16];
                    sprintf(strId, "%d", id);

                    verificarCondicaoBool($3, "se", yylineno);

                    // if (!(cond)) goto se_N_1;
                    // {
                    // <corpo>}
                    // goto fim_se_N;
                    // se_N_1: ;
                    // <senaose...> <senao>
                    // fim_se_N: ;
                    char *p1 = cat("if (!(", $3->code, ")) goto se_", strId, "_1;\n{\n");
                    char *p2 = cat(p1, $7->code, "}\ngoto fim_se_", strId, ";\nse_");
                    char *p3 = cat(p2, strId, "_1: ;\n", $10->code, $11->code);

                    $$ = createRecord(cat(p3, "fim_se_", strId, ": ;", ""), NULL);

                    free(p1);
                    free(p2);
                    free(p3);
                    freeRecord($3);     // condição
                    freeRecord($7);     // corpo
                    freeRecord($10);    // lista de senaose
                    freeRecord($11);    // senao opcional

                    cond.topo--;        // este se terminou
                }
              ;
                    ;

listaSenaoSe  :                                  { $$ = createRecord(strdup(""), NULL); }
              | listaSenaoSe SENAO_SE_TOK A_PARENTESE expressao F_PARENTESE A_CHAVE
                {
                    // Ação 7: pega o índice DESTE ramo e abre o escopo dele
                    int k = cond.ramos[cond.topo - 1]++;     // usa o valor e avança o contador

                    char nome[32];
                    sprintf(nome, "se_%d_%d", cond.ids[cond.topo - 1], k);
                    push(pilha_escopos, nome);               // sem novoEscopo: ele mexeria em cond.id

                    $<iValue>$ = k;                          // lido na ação final como $<iValue>7
                }
                instrucoes
                {
                    pop(pilha_escopos);
                }
                F_CHAVE
                {
                    // listaSenaoSe(1) SENAO_SE_TOK(2) A_PARENTESE(3) expressao(4)
                    // F_PARENTESE(5) A_CHAVE(6) ação(7) instrucoes(8) ação(9) F_CHAVE(10)
                    int k = $<iValue>7;
                    char strId[16], strProx[16];
                    sprintf(strId, "%d", cond.ids[cond.topo - 1]);   // id do se que me contém
                    sprintf(strProx, "%d", k + 1);                   // índice do próximo ramo

                    verificarCondicaoBool($4, "senaose", yylineno);

                    // if (!(cond)) goto se_N_K+1;
                    // {
                    // <corpo>}
                    // goto fim_se_N;
                    // se_N_K+1: ;
                    char *p1 = cat("if (!(", $4->code, ")) goto se_", strId, "_");
                    char *p2 = cat(p1, strProx, ";\n{\n", $8->code, "}\ngoto fim_se_");
                    char *p3 = cat(p2, strId, ";\nse_", strId, "_");
                    char *p4 = cat(p3, strProx, ": ;\n", "", "");

                    $$ = createRecord(cat($1->code, p4, "", "", ""), NULL);

                    free(p1);
                    free(p2);
                    free(p3);
                    free(p4);
                    freeRecord($1);     // ramos anteriores
                    freeRecord($4);     // condição
                    freeRecord($8);     // corpo
                }
              ;
                    ;

senaoOpcional :                                  { $$ = createRecord(strdup(""), NULL); }
              | SENAO_TOK A_CHAVE
                {
                    char nome[32];
                    sprintf(nome, "senao_%d", cond.ids[cond.topo - 1]);
                    push(pilha_escopos, nome);
                }
                instrucoes
                {
                    pop(pilha_escopos);
                }
                F_CHAVE
                {
                    // SENAO_TOK(1) A_CHAVE(2) ação(3) instrucoes(4) ação(5) F_CHAVE(6)
                    // Sem teste e sem goto: o label do ramo anterior já cai aqui.
                    $$ = createRecord(cat("{\n", $4->code, "}\n", "", ""), NULL);
                    freeRecord($4);
                }
              ;
                    ;

condicionalCaso     : ESCOLHA_TOK A_PARENTESE expressao F_PARENTESE A_CHAVE listaCasos PADRAO_TOK DOIS_PONTOS instrucoes F_CHAVE {} ;

listaCasos          :                                                       {}
                    | listaCasos CASO_TOK expressao DOIS_PONTOS instrucoes  {} 
                    ;

lacoPara            : PARA_TOK A_PARENTESE 
                    {
                        int id = novoEscopo(pilha_escopos, "para", &lacos.id);
                        //lacos.ids[lacos.topo++] = id;

                        char lacoId[32];
                        sprintf(lacoId, "inicio_para_%d", id);
                        $<iValue>$ = id;
                    }
                    inicializacao TERMINADOR expressao TERMINADOR apenasAtribuicao F_PARENTESE A_CHAVE 
                    {
                        char corpoLaco[32];
                        sprintf(corpoLaco, "para_corpo_%d", $<iValue>3);
                        push(pilha_escopos, corpoLaco);

                        lacos.ids[lacos.topo++] = $<iValue>3;
                    } 
                    instrucoes 
                    {
                        fecharEscopo();
                        lacos.topo--;
                    }
                    F_CHAVE 
                    {
                        int id = $<iValue>3;
                        char num[16];
                        sprintf(num, "%d", id);

                        verificarCondicaoBool($6, "para", yylineno);
                        /* para (inteiro i = 0; i < 5; i++)  -> condição booleana, ok
                         * para (inteiro i = 0; i; i++)      -> inteiro, erro semântico */

                        /* {
                         * int i = 0;
                         * inicio_1: ;
                         * if (!(i < 5)) goto fim_1;
                         * {
                         * <corpo>}
                         * continuar_1:
                         * i++;
                         * goto inicio_1;
                         * fim_1: ;
                         * }                                                          */
                        char *p1 = cat("{\n", $4->code, ";\ninicio_loop_", num, ": ;\nif (!(");
                        char *p2 = cat(p1, $6->code, ")) goto fim_loop_", num, ";\n{\n");
                        char *p3 = cat(p2, $12->code, "}\ncontinuar_", num, ":\n");
                        char *p4 = cat(p3, $8->code, ";\ngoto inicio_loop_", num, ";\nfim_loop_");

                        $$ = createRecord(cat(p4, num, ": ;\n}", "", ""), NULL);

                        free(p1);
                        free(p2);
                        free(p3);
                        free(p4);
                        freeRecord($4);     /* inicialização */
                        freeRecord($6);     /* condição */
                        freeRecord($8);     /* incremento */
                        freeRecord($12);    /* corpo */

                        pop(pilha_escopos); /* fecha o escopo do cabeçalho */
                    }
                    ;

lacoEnquanto        : ENQUANTO_TOK A_PARENTESE expressao F_PARENTESE A_CHAVE 
                    { 
                            int id = novoEscopo(pilha_escopos, "enquanto", &lacos.id); 
                            lacos.ids[lacos.topo++] = id;
                            $<iValue>$ = id;
                    } 
                    instrucoes 
                    { 
                            fecharEscopo(); 
                            lacos.topo--;
                    } 
                    F_CHAVE 
                    {
                        verificarCondicaoBool($3, "enquanto", yylineno);

                        int id = $<iValue>6;
                        char lacoId[32];
                        sprintf(lacoId, "%d", id);

                        char *p1 = cat("inicio_loop_", lacoId, ":\nif (!(", $3->code, ")) goto fim_loop_");
                        char *p2 = cat(p1, lacoId, ";\n", $7->code, "\n");
                        char *p3 = cat("goto inicio_loop_", lacoId, ";\nfim_loop_", lacoId, ": ;");

                        $$ = createRecord(cat(p2, p3, "", "", ""), NULL);

                        free(p1);
                        free(p2);
                        free(p3);
                        freeRecord($3);
                        freeRecord($7);
                    }
                    ;

chamadaSubprograma
    : ID A_PARENTESE listaExpressoesOpcional F_PARENTESE {
        $$ = createRecord(strdup(""), NULL);
        simbolo *sym = buscar_simbolo(hash_table, pilha_escopos, $1);

        if (sym == NULL) {
            printErro(ERRO_SEMANTICO, yylineno, "subprograma '%s' não declarado.", $1);
        } else if (sym->categoria != CAT_FUNCAO && sym->categoria != CAT_PROCEDIMENTO) {
            printErro(ERRO_SEMANTICO, yylineno, "'%s' não é uma função ou procedimento.", $1);
        } else if (validar_argumentos($1, sym->params, $3->params, yylineno)) {
            free($$->code);
            $$->code = cat($1, "(", $3->code, ")", "");
        }

        freeRecord($3);
        free($1);
    }
    | SAIDA A_PARENTESE parametrosChamada F_PARENTESE {
        if (strlen($3->code) == 0) {
            $$ = createRecord(strdup("printf(\"\")"), NULL);
        } else {
            char *cod = cat("printf(\"", $3->formato, "\", ", $3->code, ")");
            $$ = createRecord(cod, NULL);
        }
        freeRecord($3);
    }
    | ENTRADA A_PARENTESE parametrosChamada F_PARENTESE {
        if (strlen($3->code) == 0) {
            printErro(ERRO_SEMANTICO, yylineno, "'entrada' exige pelo menos uma variavel.");
            $$ = createRecord(strdup(""), NULL);
        } else {
            char *cod = cat("scanf(\"", $3->formato, "\", ", $3->args_end, ")");
            $$ = createRecord(cod, NULL);
        }
        freeRecord($3);
    }
    | ENCERRAR A_PARENTESE F_PARENTESE {
        $$ = createRecord(strdup("exit(0)"), NULL);
    }
    ;

chamadaAdicionar    : VETOR_ADICIONAR A_PARENTESE expressao VIRGULA expressao F_PARENTESE {
                        Tipo* tipoVetor = $3->type;
                        Tipo* tipoValor = $5->type;

                        if (tipoVetor->categoria == T_ERRO || tipoValor == T_ERRO) {
                            $$ = createRecord(strdup(""), NULL);
                        }
                        else if (tipoVetor->categoria != T_VETOR) {
                            printErro(
                                ERRO_SEMANTICO,
                                yylineno,
                                "primeiro argumento de adicionar deve ser um vetor."
                            );

                            $$ = createRecord(strdup(""), NULL);
                        }
                        else if (!tipos_compativeis(tipoVetor->subtipo, tipoValor, CHAMADA_TYPECHECK)) {
                            printErro(
                                ERRO_SEMANTICO,
                                yylineno,
                                "tipo do elemento incompativel com o vetor."
                            );
                            $$ = createRecord(strdup(""), NULL);
                        }
                        else {
                            const char* tipoC = tipo_para_c(tipoVetor->subtipo);

                            if (tipoC == NULL) {
                                printErro(
                                    ERRO_SEMANTICO,
                                    yylineno,
                                    "tipo de elemento nao suportado em adicionar."
                                );

                                $$ = createRecord(strdup(""), NULL);
                            }
                            else {
                                char *codigo = cat(
                                    "if (!vetor_inserir(",
                                    $3->code,
                                    ", &(",
                                    (char *)tipoC,
                                    "){"
                                );

                                char *aux = cat(
                                    codigo,
                                    $5->code,
                                    "})) { fprintf(stderr, \"Erro ao adicionar elemento ao vetor.\\n\"); exit(EXIT_FAILURE); }",
                                    "",
                                    ""
                                );

                                free(codigo);

                                $$ = createRecord(aux, NULL); 
                            }
                        }
                        
                        freeRecord($3);
                        freeRecord($5);
                    }

controle            : PARE_TOK      {
                        if (lacos.topo == 0) {
                            printErro(ERRO_SEMANTICO, yylineno, "comando 'pare' fora de um laço.");
                            $$ = createRecord(strdup(""), NULL);
                        }
                        else {
                            char buf[32];
                            sprintf(buf, "goto fim_loop_%d", lacos.ids[lacos.topo - 1]);
                            $$ = createRecord(strdup(buf), NULL);
                        }
                    } 
                    | CONTINUE_TOK  {
                        if (lacos.topo == 0) {
                            printErro(ERRO_SEMANTICO, yylineno, "comando 'continuar' fora de um laço.");
                            $$ = createRecord(strdup(""), NULL);
                        }
                        else {
                            char buf[32];
                            sprintf(buf, "goto inicio_loop_%d", lacos.ids[lacos.topo - 1]);
                            $$ = createRecord(strdup(buf), NULL);
                        }
                    }
                    ;

retorno : RETORNE_TOK expressao {
            $$ = createRecord(strdup(""), NULL);
            funcao_teve_retorno = true;

            if (tipo_retorno_atual == NULL) {
                printErro(ERRO_SEMANTICO, yylineno, "comando 'retorne' fora de uma função.");
            } else if (tipo_retorno_atual->categoria == T_VAZIO) {
                printErro(ERRO_SEMANTICO, yylineno, "procedimento não deve retornar valor.");
            } else if (!tipos_compativeis(tipo_retorno_atual, $2->type, FUNCAO_TYPECHECK)) {
                printErro(ERRO_SEMANTICO, yylineno, "tipo de retorno incompatível com o tipo da função.");
            } else {
                free($$->code);
                $$->code = cat("return ", $2->code, "", "", "");
            }

            freeRecord($2);
        }
        | RETORNE_TOK {
            $$ = createRecord(strdup(""), NULL);
            funcao_teve_retorno = true;

            if (tipo_retorno_atual == NULL) {
                printErro(ERRO_SEMANTICO, yylineno, "comando 'retorne' fora de um subprograma.");
            } else if (tipo_retorno_atual->categoria != T_VAZIO) {
                printErro(ERRO_SEMANTICO, yylineno, "função deve retornar um valor.");
            } else {
                free($$->code);
                $$->code = strdup("return");
            }
        }
        ;

expressao
    : expressaoLogicaE                                      { $$ = $1; }
    | expressao OPERADOR_OU expressaoLogicaE                
    { 
        $$ = createRecord(cat($1->code, " || ", $3->code, "", ""), criar_tipo(T_BOOLEANO, NULL, NULL));

        freeRecord($1);
        freeRecord($3);
    }
    | expressao OPERADOR_OU expressaoLogicaE                { $$ = NULL; }
    | OPERADOR_TAMANHO variavel
      {
            if ($2->type == NULL || $2->type->categoria != T_VETOR) {
                printErro(ERRO_SEMANTICO, yylineno, "O operador '#' só pode ser usado em coleções.");
                $$ = createRecord(strdup("0"), criar_tipo(T_ERRO, NULL, NULL));
            }
            else {
                $$ = createRecord(cat("vetor_tamanho(", $2->code, ")", "", ""), criar_tipo(T_INTEIRO, NULL, NULL));
            }
            
            freeRecord($2);
      }
    ;
    
expressaoLogicaE
    : expressaoRelacional                                   { $$ = $1; }
    | expressaoLogicaE OPERADOR_E expressaoRelacional       
    { 
        $$ = createRecord(cat($1->code, " && ", $3->code, "", ""), criar_tipo(T_BOOLEANO, NULL, NULL));

        freeRecord($1);
        freeRecord($3);
    }
    ;

expressaoRelacional
    : expressaoAditiva                                      { $$ = $1; }
    | expressaoAditiva operadorRelacional expressaoAditiva  {
        // captura se regra é de igualdade ou de ordem
        bool igualdade = (strcmp($2, "==") == 0 || strcmp($2, "!=") == 0);
        RegraTipo regra = igualdade ? IGUALDADE_TYPECHECK : ORDEM_TYPECHECK;

        if (!tipos_compativeis($1->type, $3->type, regra)) {
            printErro(ERRO_SEMANTICO, yylineno, "operandos incompativeis para o operador '%s'.", $2);
            $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));
        } else if ($1->type->categoria == T_TEXTO) {
            char *p1 = cat("(strcmp(", $1->code, ", ", $3->code, ") ");
            $$ = createRecord(cat(p1, $2, " 0)", "", ""), criar_tipo(T_BOOLEANO, NULL, NULL));
            free(p1);
        } else {
            $$ = createRecord(cat($1->code, " ", $2, " ", $3->code), criar_tipo(T_BOOLEANO, NULL, NULL));
        }

        free($2);
        freeRecord($1);
        freeRecord($3);
    }
    ;

operadorRelacional
    : OPERADOR_IGUAL                                        { $$ = strdup("=="); }
    | OPERADOR_DIFERENTE                                    { $$ = strdup("!="); }
    | MENOR                                                 { $$ = strdup("<"); }
    | OPERADOR_MENOR_IGUAL                                  { $$ = strdup("<="); }
    | MAIOR                                                 { $$ = strdup(">"); }
    | OPERADOR_MAIOR_IGUAL                                  { $$ = strdup(">="); }
    ;

expressaoAditiva
    : expressaoMultiplicativa { $$ = $1; }
    | expressaoAditiva OPERADOR_SOMA expressaoMultiplicativa {
        Tipo *res = tipo_resultado_aritmetico($1->type, $3->type, ADICAO_TYPECHECK);

        if (res->categoria == T_ERRO && $1->type->categoria != T_ERRO && $3->type->categoria != T_ERRO) {
            printErro(ERRO_SEMANTICO, yylineno, "tipos incompatíveis na operação de soma.");
            $$ = createRecord(strdup(""), res);
        } else if (res->categoria == T_TEXTO) {
            // Concatenação de texto/caracter
            char *cod = cat("concat_texto(", $1->code, ", ", $3->code, ")");
            $$ = createRecord(cod, res);
        } else {
            $$ = createRecord(cat($1->code, " + ", $3->code, "", ""), res);
        }

        freeRecord($1);
        freeRecord($3);
    }
    | expressaoAditiva OPERADOR_SUBTRACAO expressaoMultiplicativa {
        Tipo *res = tipo_resultado_aritmetico($1->type, $3->type, SUBTRACAO_TYPECHECK);

        if (res->categoria == T_ERRO && $1->type->categoria != T_ERRO && $3->type->categoria != T_ERRO) {
            printErro(ERRO_SEMANTICO, yylineno, "tipos incompatíveis na operação de subtração.");
            $$ = createRecord(strdup(""), res);
        } else {
            $$ = createRecord(cat($1->code, " - ", $3->code, "", ""), res);
        }

        freeRecord($1);
        freeRecord($3);
    }
    ;

expressaoMultiplicativa
    : expressaoExponencial { $$ = $1; }
    | expressaoMultiplicativa OPERADOR_MULTIPLICACAO expressaoExponencial {
        Tipo *res = tipo_resultado_aritmetico($1->type, $3->type, MULTIPLICACAO_TYPECHECK);

        if (res->categoria == T_ERRO && $1->type->categoria != T_ERRO && $3->type->categoria != T_ERRO) {
            printErro(ERRO_SEMANTICO, yylineno, "tipos incompatíveis na operação de multiplicação.");
            $$ = createRecord(strdup(""), res);
        } else {
            $$ = createRecord(cat($1->code, " * ", $3->code, "", ""), res);
        }

        freeRecord($1);
        freeRecord($3);
    }
    | expressaoMultiplicativa OPERADOR_DIVISAO expressaoExponencial {
        Tipo *res = tipo_resultado_aritmetico($1->type, $3->type, DIVISAO_TYPECHECK);

        if (res->categoria == T_ERRO && $1->type->categoria != T_ERRO && $3->type->categoria != T_ERRO) {
            printErro(ERRO_SEMANTICO, yylineno, "tipos incompatíveis na operação de divisão.");
            $$ = createRecord(strdup(""), res);
        } else {
            $$ = createRecord(cat($1->code, " / ", $3->code, "", ""), res);
        }

        freeRecord($1);
        freeRecord($3);
    }
    | expressaoMultiplicativa OPERADOR_MODULO expressaoExponencial {
        if ($1->type->categoria != T_ERRO && $3->type->categoria != T_ERRO &&
            ($1->type->categoria != T_INTEIRO || $3->type->categoria != T_INTEIRO)) {
            printErro(ERRO_SEMANTICO, yylineno, "operador '%%' exige operandos inteiros.");
            $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));
        } else {
            $$ = createRecord(cat($1->code, " % ", $3->code, "", ""), criar_tipo(T_INTEIRO, NULL, NULL));
        }

        freeRecord($1);
        freeRecord($3);
    }
    ;

expressaoExponencial
    : expressaoUnaria { $$ = $1; }
    | expressaoUnaria OPERADOR_EXPONENCIACAO expressaoExponencial {
        Tipo *res = tipo_resultado_aritmetico($1->type, $3->type, EXPONENCIACAO_TYPECHECK);

        if (res->categoria == T_ERRO && $1->type->categoria != T_ERRO && $3->type->categoria != T_ERRO) {
            printErro(ERRO_SEMANTICO, yylineno, "tipos incompatíveis na operação de exponenciação.");
            $$ = createRecord(strdup(""), res);
        } else {
            $$ = createRecord(cat("pow(", $1->code, ", ", $3->code, ")"), res);
        }

        freeRecord($1);
        freeRecord($3);
    }
    ;

expressaoUnaria
    : expressaoPosfixa { $$ = $1; }
    | OPERADOR_SUBTRACAO expressaoUnaria {
        CategoriaTipo c = $2->type->categoria;
        if (c != T_ERRO && c != T_INTEIRO && c != T_FLUTUANTE && c != T_DECIMAL) {
            printErro(ERRO_SEMANTICO, yylineno, "operador unário '-' exige operando numérico.");
            $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));
        } else {
            $$ = createRecord(cat("-", $2->code, "", "", ""), clonar_tipo($2->type));
        }
        freeRecord($2);
    }
    | OPERADOR_NEGACAO expressaoUnaria {
        CategoriaTipo c = $2->type->categoria;
        if (c != T_ERRO && c != T_BOOLEANO && c != T_INTEIRO) {
            printErro(ERRO_SEMANTICO, yylineno, "operador '!' exige operando booleano.");
            $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));
        } else {
            $$ = createRecord(cat("!", $2->code, "", "", ""), criar_tipo(T_BOOLEANO, NULL, NULL));
        }
        freeRecord($2);
    }
    | OPERADOR_TAMANHO expressaoUnaria {
        CategoriaTipo c = $2->type->categoria;
        if (c == T_ERRO) {
            $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));
        } else if (c == T_TEXTO) {
            $$ = createRecord(cat("(int)strlen(", $2->code, ")", "", ""), criar_tipo(T_INTEIRO, NULL, NULL));
        } else {
            printErro(ERRO_SEMANTICO, yylineno, "operador '#' não suportado para este tipo.");
            $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));
        }
        freeRecord($2);
    }
    | A_PARENTESE tipoCast F_PARENTESE expressaoUnaria { $$ = NULL; }
    ;

operadorUnario
    : OPERADOR_SUBTRACAO                                    { $$ = strdup("-"); }
    | OPERADOR_NEGACAO                                      { $$ = strdup("!"); }
    | OPERADOR_TAMANHO                                      { $$ = strdup("#"); }
    ;

expressaoPosfixa
    : termo                                                 { $$ = $1; }
    | termo OPERADOR_INCREMENTO                             { $$ = NULL; }
    | termo OPERADOR_DECREMENTO                             { $$ = NULL; }
    ;

termo
    : variavel                                              { $$ = $1; }
    | ID A_PARENTESE listaExpressoesOpcional F_PARENTESE {
        $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));
        simbolo *sym = buscar_simbolo(hash_table, pilha_escopos, $1);

        if (sym == NULL) {
            printErro(ERRO_SEMANTICO, yylineno, "função '%s' não declarada.", $1);
        } else if (sym->categoria != CAT_FUNCAO) {
            printErro(ERRO_SEMANTICO, yylineno, "'%s' não é uma função.", $1);
        } else if (validar_argumentos($1, sym->params, $3->params, yylineno)) {
            free($$->code);
            liberar_tipo($$->type);
            $$->code = cat($1, "(", $3->code, ")", "");
            $$->type = clonar_tipo(sym->tipo);
        }

        freeRecord($3);
        free($1);
    }
    | LITERAL_INTEIRO {
        char buf[32];
        sprintf(buf, "%d", $1);
        $$ = createRecord(strdup(buf), criar_tipo(T_INTEIRO, NULL, NULL));
    }
    | LITERAL_FLUTUANTE {
        char buf[64];
        sprintf(buf, "%f", $1);
        $$ = createRecord(strdup(buf), criar_tipo(T_FLUTUANTE, NULL, NULL));
    }
    | LITERAL_CARACTER {
        char buf[8];
        sprintf(buf, "'%c'", $1);
        $$ = createRecord(strdup(buf), criar_tipo(T_CARACTER, NULL, NULL));
    }
    | LITERAL_TEXTO {
        $$ = createRecord($1, criar_tipo(T_TEXTO, NULL, NULL));
    }
    | LITERAL_BOOLEANO {
        $$ = createRecord(strdup($1 ? "1" : "0"), criar_tipo(T_BOOLEANO, NULL, NULL));
    }
    | A_PARENTESE expressao F_PARENTESE {
        char *cod = cat("(", $2->code, ")", "", "");
        $$ = createRecord(cod, clonar_tipo($2->type));
        freeRecord($2);
    }
    | NOVO tipo A_PARENTESE listaExpressoesOpcional F_PARENTESE { $$ = NULL; }
    ;

sufixoId
    : listaIndexacao                                        { $$ = NULL; }
    | A_PARENTESE listaExpressoesOpcional F_PARENTESE     { $$ = NULL; }
    ;

listaIndexacao
    : A_COLCHETE expressao F_COLCHETE                       { $$ = NULL; }
    | listaIndexacao A_COLCHETE expressao F_COLCHETE        { $$ = NULL; }
    ;

listaExpressoesOpcional
    :                   { $$ = createRecord(strdup(""), NULL); }
    | listaExpressoes   { $$ = $1; }
    ;

listaExpressoes
    : expressao {
        $$ = createRecord(strdup($1->code), NULL);
        $$->params = criar_parametro(NULL, $1->type, false);
        freeRecord($1);
    }
    | listaExpressoes VIRGULA expressao {
        char *cod = cat($1->code, ", ", $3->code, "", "");
        $$ = createRecord(cod, NULL);
        $$->params = anexar_parametro($1->params, criar_parametro(NULL, $3->type, false));
        $1->params = NULL;
        freeRecord($1);
        freeRecord($3);
    }
    ;

tipoCast            : tipoEscalar                   { $$ = $1; }
                    | tipoDimensional               { $$ = $1; }
                    ;

tipo                : tipoCast                      { $$ = $1; }
                    | ID {
                        simbolo *s = buscar_simbolo(hash_table, pilha_escopos, $1);
                        if (s == NULL || s->categoria != CAT_TIPO_USUARIO) {
                            printErro(ERRO_SEMANTICO, yylineno, "tipo '%s' nao declarado.", $1);
                            $$ = createRecord(strdup(""), criar_tipo(T_ERRO, NULL, NULL));
                        } else {
                            $$ = createRecord(strdup($1), criar_tipo(T_USUARIO, $1, NULL));
                        }
                        free($1);
                    }
                    ;

tipoEscalar         : TIPO_INTEIRO      { $$ = createRecord(strdup("int"), criar_tipo(T_INTEIRO, NULL, NULL)); }
                    | TIPO_CARACTER     { $$ = createRecord(strdup("char"), criar_tipo(T_CARACTER, NULL, NULL)); }
                    | TIPO_FLUTUANTE    { $$ = createRecord(strdup("float"), criar_tipo(T_FLUTUANTE, NULL, NULL)); }
                    | TIPO_DECIMAL      { $$ = createRecord(strdup("double"), criar_tipo(T_DECIMAL, NULL, NULL)); }
                    | TIPO_TEXTO        { $$ = createRecord(strdup("char*"), criar_tipo(T_TEXTO, NULL, NULL)); }
                    | TIPO_BOOLEANO     { $$ = createRecord(strdup("int"), criar_tipo(T_BOOLEANO, NULL, NULL)); }
                    | TIPO_FILA         { $$ = createRecord(strdup("Fila*"), criar_tipo(T_FILA, NULL, NULL)); }
                    | TIPO_PILHA        { $$ = createRecord(strdup("Pilha*"), criar_tipo(T_PILHA, NULL, NULL)); }
                    | TIPO_DEQUE        { $$ = createRecord(strdup("Deque*"), criar_tipo(T_DEQUE, NULL, NULL)); }
                    | TIPO_CONJUNTO     { $$ = createRecord(strdup("Conjunto*"), criar_tipo(T_CONJUNTO, NULL, NULL)); }
                    | TIPO_GRAFO        { $$ = createRecord(strdup("Grafo*"), criar_tipo(T_GRAFO, NULL, NULL)); }
                    ;

tipoDimensional     : TIPO_VETOR MENOR tipo MAIOR {
                        Tipo *tipo_vetor = criar_tipo(T_VETOR, NULL, clonar_tipo($3->type));

                        $$ = createRecord(strdup("Vetor*"), tipo_vetor);

                        freeRecord($3);
                        //Tipo *t_vetor = criar_tipo(T_VETOR, NULL, clonar_tipo($3->type));
                        //char *cod_c = cat($3->code, "*", "", "", "");

                        //$$ = createRecord(cod_c, t_vetor);
                        //freeRecord($3);
                    }
                    ;

%%

// programa main, que vai faz o parse do código na linguagem de origem
int main(int argc, char **argv) {
    // se tiver menos de 2 argumentos tá sendo utilizado errado
    if (argc < 2) {
        fprintf(stderr, "Uso: %s <arquivo_entrada> [arquivo_saida.c]\n", argv[0]);
        return 1;
    }

    // le o arquivo de entrada na linguagem origem
    yyin = fopen(argv[1], "r");
    if (!yyin) {
        perror("Erro ao abrir arquivo de entrada");
        return 1;
    }

    // se tiver mais de 3 argumentos, ai ta certo o uso
    if (argc >= 3) {
        arquivo_saida = fopen(argv[2], "w");
        if (!arquivo_saida) {
            perror("Erro ao criar arquivo de saida");
            fclose(yyin);
            return 1;
        }
    }

    // incializa pilha
    pilha_escopos = criar_pilha();
    // pusha o escopo global ("piso" da pilha) para a pilha
    // o motivo é que na nossa linguagem o escopo já é global, desde o início
    push(pilha_escopos, "global");
    hash_table = criar_tabela();

    int res = yyparse();

    liberar_tabela(hash_table);
    liberar_pilha(pilha_escopos);
    fclose(yyin);

    if (arquivo_saida) 
        fclose(arquivo_saida);

    if (res != 0 || totalErros() > 0) {
        return 1;
    }

    return 0;
}

// função de erro padrão de sintaxe, acho que não está sendo utilizada,
// mas se tirar daqui e do cabeçalho dá erro de referencia
int yyerror (char *msg) {
    fprintf (stderr, "%d: %s at '%s'\n", yylineno, msg, yytext);
    return 0;
}


int novoEscopo(pilha *pilha, const char *prefixo, int *contador) {
    int id = ++(*contador);
    char idEscopo[64];
    sprintf(idEscopo, "%s_%d", prefixo, ++(*contador));

    push(pilha_escopos, idEscopo);

    return id;
}

void fecharEscopo() {
    pop(pilha_escopos);
}
