%{
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

extern FILE *yyin;
extern FILE *yyout;
extern char *yytext;

int yylex(void);
void yyerror(const char *s);

/* Будет вызываться при обработке: statements statement в строках типа "int a = 25, b = 13, c = 7;" */
char* concat(const char *s1, const char *s2) {
    static char result[8192];
    strcpy(result, s1);
    strcat(result, s2);
    return result;
}

%}

/* определение типов данных для токенов и нетерминалов */
%union 
{
    /* Объединение для хранения значений разного типа */
    char var[256]; /* Для имен переменных и ключевых слов: "complexMath", "x", "y" */
    char strings[8192]; /* Для строковых представлений: "def complexMath(x, y):\n    return ..." */
}

%token <var> LET PLUS MINUS STAR SLASH ASSIGN SEM COMMA LPAREN RPAREN LBRACE RBRACE
%token <var> INT DOUBLE FMOD POW PLUS_ASSIGN MUL_ASSIGN SIN COS TAN ASIN ACOS ATAN
%token <var> OR_ASSIGN AND_ASSIGN XOR_ASSIGN MOD LSHIFT RSHIFT BIT_OR BIT_AND BIT_XOR
%token <var> EXP LOG SQRT PRINTF RETURN STRING FOR LESS_EQUAL IF ELSE GREATER
%token <var> LESS FABS PLUSPLUS ELIF

/* нетерминалы используются в правилах */
%type <strings> PL function_body statements statement expression
%type <strings> term factor func_call any_func_call
%type <strings> arg_list decl_list init_decl for_statement
%type <strings> block func_def functions param_list
%type <strings> if_statement elif_chain else_optional

/* Приоритет увеличивается снизу вверх */
%left PLUS MINUS                    /* Самый низкий: сложение и вычитание */
%left STAR SLASH MOD                /* Выше: умножение, деление, остаток */
%left LSHIFT RSHIFT                 /* Еще выше: сдвиги битов */
%left BIT_AND BIT_OR BIT_XOR        /* Выше: побитовые операции */
%left LESS GREATER LESS_EQUAL       /* Самый высокий из этих: операции сравнения */

%start PL

%%

PL: functions { 
    fprintf(yyout, "%s", $1); 
    fprintf(yyout, "\nif __name__ == \"__main__\":\n    main()\n");
    return 0; 
}
;

/* Разбираем последовательность функций в программе */
functions: func_def { strcpy($$, $1); }  /* Одна функция: complexMath, bitOperations и т.д. */
| functions func_def { strcpy($$, $1); strcat($$, $2); } /* Рекурсивно: предыдущие функции + новая */
;


/* Разбираем строки типа:
   "double complexMath(double x, double y) { ... }"
   "int bitOperations(int num) { ... }"
   "int main() { ... }"
*/
func_def: INT LET LPAREN param_list RPAREN LBRACE function_body RBRACE {
    strcpy($$, "def ");
    strcat($$, $2);
    strcat($$, "(");
    strcat($$, $4);
    strcat($$, "):\n");
    strcat($$, $7);
}
| DOUBLE LET LPAREN param_list RPAREN LBRACE function_body RBRACE {
    strcpy($$, "def ");
    strcat($$, $2);
    strcat($$, "(");
    strcat($$, $4);
    strcat($$, "):\n");
    strcat($$, $7);
}
;

/* Разбираем параметры в объявлении функции */
param_list: /* empty */ { strcpy($$, ""); } /* Функция без параметров: "int main()" */
| DOUBLE LET { strcpy($$, $2); }  /* Один параметр типа double: "double x" */
| INT LET { strcpy($$, $2); } /* Один параметр типа int: "int num" */
| param_list COMMA DOUBLE LET { /* Несколько параметров типа double: "double x, double y" */
    strcpy($$, $1); 
    strcat($$, ", "); 
    strcat($$, $4); 
}
| param_list COMMA INT LET { /* Несколько параметров типа int: "int a, int b" */
    strcpy($$, $1); 
    strcat($$, ", "); 
    strcat($$, $4); 
}
;

/* Разбирает содержимое функции между {} */
function_body: statements {
    strcpy($$, $1);
}
;

/* Разбирает последовательность операторов внутри функции */
statements: statement { 
    strcpy($$, $1); /* Один оператор */
}
| statements statement { 
    /* Несколько операторов: используется в циклах, условиях, блоках */
    strcpy($$, concat($1, $2)); /* Объеденинение двух или более строк в единое целое */
}
;

/* Разбираем различные типы операторов в C */
statement: INT LET SEM {
    /* Объявление целочисленной переменной без инициализации: "int x;" */
    strcpy($$, "    ");   /* Отступ 4 пробела для Python */
    strcat($$, $2);       /* Имя переменной */
    strcat($$, " = 0\n"); /* В Python переменные нужно инициализировать */
}
| DOUBLE LET SEM {
    /* Объявление вещественной переменной без инициализации: "double y;" */
    strcpy($$, "    ");
    strcat($$, $2);
    strcat($$, " = 0.0\n"); /* Инициализация 0.0 для float в Python */
}
| INT LET ASSIGN expression SEM {
    /* Объявление целочисленной переменной с инициализацией: "int a = 25;" */
    char expr[8192];  /* Буфер для выражения */
    strcpy(expr, $4); /* Копируем выражение инициализации */
    
    /* Преобразование деления для целых чисел */
    /* В C: 5 / 2 = 2 (целочисленное деление), в Python: 5 // 2 = 2 */
    char *pos = expr;
    while ((pos = strstr(pos, " / ")) != NULL) {  /* Ищем все вхождения " / " */
        if (strstr(pos, ".0") == NULL) {
            /* Если нет ".0", значит целочисленное деление */
            memmove(pos + 2, pos + 1, strlen(pos)); /* Сдвигаем символы: " / " → " // " */
            pos[1] = '/';  /* Получаем " // " */
            pos += 3;      /* Продолжаем поиск после оператора */
        } else {
            pos += 3;      /* Пропускаем вещественное деление */
        }
    }
    
    /* Формируем Python-строку */
    strcpy($$, "    ");
    strcat($$, $2);      /* Имя переменной */
    strcat($$, " = ");
    strcat($$, expr);    /* Преобразованное выражение */
    strcat($$, "\n");
}
/* Используем для строк: "int a = 25;", "int intRes = ((a * b + c) / (b - c)) % (a + b);" */

| DOUBLE LET ASSIGN expression SEM {
    /* Объявление вещественной переменной с инициализацией: "double finalResult = 0.0;" */
    strcpy($$, "    ");
    strcat($$, $2);     /* Имя переменной: "finalResult" */
    strcat($$, " = ");
    strcat($$, $4);     /* Выражение: "0.0" */
    strcat($$, "\n");
}
/* Используется для строк: "double finalResult = 0.0;", "double t1 = sin(0.5);" */

| INT decl_list SEM {
    /* Множественное объявление целочисленных переменных: "int a, b, c;" */
    strcpy($$, $2);  /* decl_list уже содержит отформатированные объявления */
}
/* Используется для строки: "int a = 25, b = 13, c = 7;" */

| DOUBLE decl_list SEM {
    /* Множественное объявление вещественных переменных */
    strcpy($$, $2);
}
| expression SEM {
    /* Выражение как оператор: "finalResult += arith;" */
    strcpy($$, "    ");
    strcat($$, $1);     /* Выражение уже преобразовано */
    strcat($$, "\n");
}
/* Используется для: "finalResult += arith;", "finalInt += intRes;" */

| expression {
    /* Выражение без точки с запятой (редкий случай) */
    strcpy($$, "    ");
    strcat($$, $1);
    strcat($$, "\n");
}
| RETURN expression SEM {
    /* Оператор возврата: "return sin(x) * cos(y) + ...;" */
    strcpy($$, "    return ");
    strcat($$, $2);     /* Возвращаемое выражение */
    strcat($$, "\n");
}
/* Используется во всех функциях: "return sin(x) * cos(y) + pow(x, y) - sqrt(fabs(x - y));" */

| RETURN expression {
    /* Возврат без точки с запятой */
    strcpy($$, "    return ");
    strcat($$, $2);
    strcat($$, "\n");
}
| for_statement {
    /* Цикл for */
    strcpy($$, $1);
}
/* Используется для: "for (int i = 1; i <= 10; i++) sumOfSquares += i * i;" */

| if_statement {
    /* Условный оператор if */
    strcpy($$, $1);
}
/* Используется для: "if (finalResult > 10000) { ... }" */

/* Разбирает список объявлений через запятую */
decl_list: init_decl { strcpy($$, $1); }  /* Одно объявление */
| decl_list COMMA init_decl {             /* Несколько объявлений */
    strcpy($$, $1);
    strcat($$, $3);  /* Конкатенируем объявления */
}
/* Используется в: "int a = 25, b = 13, c = 7;" */

;

/* Разбирает одно объявление переменной */
init_decl: LET {
    /* Объявление без инициализации (в списке): "x" в "int x, y;" */
    char temp[8192];
    strcpy(temp, "    ");
    strcat(temp, $1);     /* Имя переменной */
    strcat(temp, " = 0\n"); /* Инициализация по умолчанию в Python */
    strcpy($$, temp);
}
| LET ASSIGN expression {
    /* Объявление с инициализацией: "a = 25" */
    char temp[8192];
    strcpy(temp, "    ");
    strcat(temp, $1);     /* Имя переменной: "a" */
    strcat(temp, " = ");
    strcat(temp, $3);     /* Выражение инициализации: "25" */
    strcat(temp, "\n");
    strcpy($$, temp);
}
/* Используется для: "a = 25", "b = 13", "c = 7" в строке "int a = 25, b = 13, c = 7;" */
;

/* Разбирает цикл for в стиле C: for(инициализация; условие; инкремент) тело */
for_statement: FOR LPAREN INT LET ASSIGN expression SEM LET LESS_EQUAL expression SEM LET PLUSPLUS RPAREN statement
{
    /* Синтаксис: for(int i = начало; i <= конец; i++) оператор */
    char out[8192];      /* Буфер для результата */
    char varname[256];   /* Имя переменной цикла: "i" */
    char start[8192];    /* Начальное значение: "1" */
    char endexpr[8192];  /* Конечное значение: "10" */
    char body[8192];     /* Тело цикла: "sumOfSquares += i * i;" */
    char *body_ptr;      /* Указатель для обработки тела */

    /* Извлекаем компоненты из позиционных параметров */
    strcpy(varname, $4);   /* $4 = LET: имя переменной "i" */
    strcpy(start, $6);     /* $6 = expression: начальное значение "1" */
    strcpy(endexpr, $10);  /* $10 = expression: конечное значение "10" */
    strcpy(body, $15);     /* $15 = statement: тело цикла */

    /* Обработка тела цикла */
    body_ptr = body;
    while (*body_ptr == ' ' || *body_ptr == '\t') body_ptr++;  /* Пропускаем начальные пробелы */

    size_t bl = strlen(body_ptr);
    if (bl > 0 && body_ptr[bl - 1] == '\n') body_ptr[bl - 1] = '\0';  /* Убираем перевод строки */

    size_t l = strlen(body_ptr);
    if (l > 0 && body_ptr[l - 1] == ';') body_ptr[l - 1] = '\0';  /* Убираем точку с запятой */

    /* Формируем Python-эквивалент */
    /* C: for(int i = 1; i <= 10; i++) → Python: for i in range(1, 10 + 1) */
    strcpy(out, "    for ");   /* Отступ для Python */
    strcat(out, varname);      /* "i" */
    strcat(out, " in range("); /* Python-функция range */
    strcat(out, start);        /* "1" */
    strcat(out, ", (");        /* Разделитель */
    strcat(out, endexpr);      /* "10" */
    strcat(out, " + 1)):\n");  /* +1 потому что range не включает последнее значение */

    /* Добавляем тело цикла с дополнительным отступом */
    strcat(out, "        ");   /* 8 пробелов для тела цикла */
    strcat(out, body_ptr);     /* Тело цикла */
    strcat(out, "\n");

    strcpy($$, out);  /* Возвращаем результат */
}
/* используется для строки: "for (int i = 1; i <= 10; i++) sumOfSquares += i * i;" */
;

/* Разбирает if с возможными else if и else */
if_statement: IF LPAREN expression RPAREN block elif_chain else_optional
{
    /* Формируем Python-условие */
    strcpy($$, "    if ");    /* Отступ и if */
    strcat($$, $3);           /* Условие: "finalResult > 10000" */
    strcat($$, ":\n");        /* Двоеточие для Python */
    strcat($$, $5);           /* Основной блок */
    strcat($$, $6);           /* Цепочка elif */
    strcat($$, $7);           /* Блок else */
}
/* ИСПОЛЬЗУЕТСЯ для:
   "if (finalResult > 10000) { ... } else if (finalResult < 0) { ... }"
*/

/* Разбирает последовательность else if */
elif_chain:
      /* пусто */ { strcpy($$, ""); }
    | ELSE IF LPAREN expression RPAREN block elif_chain {
        /* else if (условие) { блок } */
        strcpy($$, "    elif ");  /* В Python: elif вместо else if */
        strcat($$, $4);           /* Условие: "finalResult < 0" */
        strcat($$, ":\n");        /* Двоеточие */
        strcat($$, $6);           /* Блок кода */
        strcat($$, $7);           /* Рекурсивно следующие elif/else */
}
    | ELIF LPAREN expression RPAREN block elif_chain {
        /* Альтернативная форма (если лексер распознает ELIF) */
        strcpy($$, "    elif ");
        strcat($$, $3);
        strcat($$, ":\n");
        strcat($$, $5);
        strcat($$, $6);
}
/* используется для: "else if (finalResult < 0)" */
;

else_optional
    : /* empty */ { strcpy($$, ""); }  /* Нет else-блока */
    | ELSE block {
        /* else { блок } */
        strcpy($$, "    elif:\n");  /* ОШИБКА: должно быть "else:" */
        strcat($$, $2);             /* Блок кода */
}
;

/* Разбирает блок { ... } и добавляет отступы для Python */
block: LBRACE statements RBRACE {
    /* Блок с фигурными скобками */
    char temp[8192];
    strcpy(temp, "");
    
    char stmts[8192];
    strcpy(stmts, $2);  /* Список операторов внутри блока */
    
    /* Разбиваем на строки и добавляем отступы */
    char* line = strtok(stmts, "\n");
    while (line != NULL) {
        if (strlen(line) > 0) {
            strcat(temp, "        ");  /* 8 пробелов для вложенного блока */
            if (strncmp(line, "    ", 4) == 0) {
                /* Если строка уже имеет отступ, убираем внешний */
                strcat(temp, line + 4);
            } else {
                strcat(temp, line);
            }
            strcat(temp, "\n");
        }
        line = strtok(NULL, "\n");
    }
    strcpy($$, temp);
}
/* используется для блоков в if: "{ finalResult = sqrt(finalResult); ... }" */

| statement {
    /* Блок из одного оператора без скобок */
    char temp[8192];
    strcpy(temp, "        ");
    if (strncmp($1, "    ", 4) == 0) {
        strcat(temp, $1 + 4);
    } else {
        strcat(temp, $1);
    }
    strcpy($$, temp);
}
;

expression: term { strcpy($$, $1); }
| expression PLUS term {
    strcpy($$, $1);
    strcat($$, " + ");
    strcat($$, $3);
}
| expression MINUS term {
    strcpy($$, $1);
    strcat($$, " - ");
    strcat($$, $3);
}
| expression LESS term {
    strcpy($$, $1);
    strcat($$, " < ");
    strcat($$, $3);
}
| expression GREATER term {
    strcpy($$, $1);
    strcat($$, " > ");
    strcat($$, $3);
}
| expression LESS_EQUAL term {
    strcpy($$, $1);
    strcat($$, " <= ");
    strcat($$, $3);
}
| LET ASSIGN expression {
    strcpy($$, $1);
    strcat($$, " = ");
    strcat($$, $3);
}
| LET PLUS_ASSIGN expression {
    strcpy($$, $1);
    strcat($$, " += ");
    strcat($$, $3);
}
| LET MUL_ASSIGN expression {
    strcpy($$, $1);
    strcat($$, " *= ");
    strcat($$, $3);
}
| LET AND_ASSIGN expression {
    strcpy($$, $1);
    strcat($$, " &= ");
    strcat($$, $3);
}
| LET OR_ASSIGN expression {
    strcpy($$, $1);
    strcat($$, " |= ");
    strcat($$, $3);
}
| LET XOR_ASSIGN expression {
    strcpy($$, $1);
    strcat($$, " ^= ");
    strcat($$, $3);
}
| LPAREN INT RPAREN factor {  /* "(int)finalResult" */
    strcpy($$, "int(");
    strcat($$, $4);
    strcat($$, ")");
}
/* для: "(int)finalResult" в "finalInt += (int)finalResult + ..." */
;

/* (умножение, деление, остаток, битовые операции) */
term: factor { strcpy($$, $1); } /* Простой фактор: "x", "25", "sin(x)" */
| term STAR factor { /* Умножение: "sin(x) * cos(y)" */
    strcpy($$, $1);
    strcat($$, " * ");
    strcat($$, $3);
}
/* для: "sin(x) * cos(y)", "i * i", "principal * pow(...)" */

/* Деление "celsius * 9.0 / 5.0" */
| term SLASH factor { 
    char temp[8192];
    strcpy(temp, $1);
    
    /* Определяем тип деления */
    if (strstr($1, ".0") == NULL && strstr($3, ".0") == NULL) {
        /* Целочисленное деление: "a / b" → "a // b" */
        strcat(temp, " // ");
    } else {
        /* Вещественное деление: "a / 2.0" → "a / 2.0" */
        strcat(temp, " / ");
    }
    
    strcat(temp, $3);
    strcpy($$, temp);
}
/* для: 
   - Целочисленного: "(a * b + c) / (b - c)" → "//"
   - Вещественного: "celsius * 9.0 / 5.0" → "/"
   - "10.0 / 6.0" → "/" (есть .0)
*/

| term MOD factor {
    strcpy($$, $1);
    strcat($$, " % ");
    strcat($$, $3);
}
/* для: "((a * b + c) / (b - c)) % (a + b)" */

| term LSHIFT factor {
    strcpy($$, $1);
    strcat($$, " << ");
    strcat($$, $3);
}
/* для: "(a & b) << (c % 4)", "num << 2" */

| term RSHIFT factor {
    strcpy($$, $1);
    strcat($$, " >> ");
    strcat($$, $3);
}
/* для: "(a | b) >> (c / 2)", "num >> 3" */

| term BIT_AND factor {
    strcpy($$, $1);
    strcat($$, " & ");
    strcat($$, $3);
}
/* для: "num & 255", "a & b" */

| term BIT_OR factor {
    strcpy($$, $1);
    strcat($$, " | ");
    strcat($$, $3);
}
/* для: "(num >> 3) | (num << 2)", "a | b" */

| term BIT_XOR factor {
    strcpy($$, $1);
    strcat($$, " ^ ");
    strcat($$, $3);
}
/* для: "(num << 2) | (num >> 3) ^ (num & 255)" */
;

/* фактор (простые эелементы выражений) */
factor: LET { strcpy($$, $1); } /* Переменная: "x", "y", "finalResult" */
| func_call { strcpy($$, $1); } /* Вызов встроенной функции: "sin(0.5)" */
| any_func_call { strcpy($$, $1); } /* Вызов пользовательской функции: "complexMath(2.0, 3.0)" */
| LPAREN expression RPAREN { /* Выражение в скобках: "(a + b)" */
    strcpy($$, "(");
    strcat($$, $2);
    strcat($$, ")");
}
;

func_call: FMOD LPAREN arg_list RPAREN {
    /* fmod(28.0, 3.0) → math.fmod(28.0, 3.0) */
    strcpy($$, "math.fmod(");
    strcat($$, $3);
    strcat($$, ")");
}
/* для: "fmod(28.0, 3.0)" */

| POW LPAREN arg_list RPAREN {
    strcpy($$, "math.pow(");
    strcat($$, $3);
    strcat($$, ")");
}
/* для: "pow(2.0, 3.0)", "pow(x, y)", "pow(1 + rate / 100.0, years)" */

| SIN LPAREN arg_list RPAREN {
    strcpy($$, "math.sin(");
    strcat($$, $3);
    strcat($$, ")");
}
/* для: "sin(0.5)", "sin(x)" */

| COS LPAREN arg_list RPAREN {
    strcpy($$, "math.cos(");
    strcat($$, $3);
    strcat($$, ")");
}
/* для: "cos(0.3)", "cos(y)" */

| TAN LPAREN arg_list RPAREN {
    strcpy($$, "math.tan(");
    strcat($$, $3);
    strcat($$, ")");
}
/* для: "tan(0.1)", "tan(10.0 / 6.0)", "tan(1.0)" */

| ASIN LPAREN arg_list RPAREN {
    char temp[8192];
    strcpy(temp, "math.asin(max(-1.0, min(1.0, ");
    strcat(temp, $3);
    strcat(temp, ")))");
    strcpy($$, temp);
}
/* для: "asin(t4)" */

| ACOS LPAREN arg_list RPAREN {
    char temp[8192];
    strcpy(temp, "math.acos(max(-1.0, min(1.0, ");
    strcat(temp, $3);
    strcat(temp, ")))");
    strcpy($$, temp);
}
/* для: "acos(t5)" */

| ATAN LPAREN arg_list RPAREN {
    /* atan(...) → math.atan(...) */
    strcpy($$, "math.atan(");
    strcat($$, $3);
    strcat($$, ")");
}


| EXP LPAREN arg_list RPAREN {
    strcpy($$, "math.exp(");
    strcat($$, $3);
    strcat($$, ")");
}
/* для: "exp(1.0)" */

| LOG LPAREN arg_list RPAREN {
    strcpy($$, "math.log(");
    strcat($$, $3);
    strcat($$, ")");
}
/* для: "log(10.0)", "log(27.0)" */

| SQRT LPAREN arg_list RPAREN {
    strcpy($$, "math.sqrt(");
    strcat($$, $3);
    strcat($$, ")");
}
/* для: "sqrt(144.0)", "sqrt(fabs(x - y))" */

| FABS LPAREN arg_list RPAREN {
    strcpy($$, "math.fabs(");
    strcat($$, $3);
    strcat($$, ")");
}
/* для: "fabs(x - y)" */

| PRINTF LPAREN STRING RPAREN {
    /* printf("текст") → print("текст") */
    strcpy($$, "print(");
    strcat($$, $3);  /* Строка уже без кавычек? */
    strcat($$, ")");
}


| PRINTF LPAREN STRING COMMA arg_list RPAREN {
    /* printf("Результат: %.3f\n", finalResult) → print("Результат: %.3f" % (finalResult)) */
    strcpy($$, "print(");
    strcat($$, $3);
    strcat($$, " % (");
    strcat($$, $5);
    strcat($$, "))");
}
/* для: 
   printf("Результат был слишком большим, выполнена коррекция\n")
   printf("Результат: %.3f\n", finalResult)
   printf("Целочисленный результат: %d\n", finalInt)
*/
;

any_func_call: LET LPAREN arg_list RPAREN {
    /* complexMath(2.0, 3.0) → complexMath(2.0, 3.0) */
    strcpy($$, $1);
    strcat($$, "(");
    strcat($$, $3);
    strcat($$, ")");
}
/* для: 
   "complexMath(2.0, 3.0)"
   "bitOperations(42)"
   "financialCalculations(1000.0, 5.0, 10)"
   "temperatureConversions(25.0)"
*/

| LET LPAREN RPAREN {
    strcpy($$, $1);
    strcat($$, "()");
}
;

arg_list: expression { strcpy($$, $1); } /* Один аргумент: "0.5" в sin(0.5) */
| arg_list COMMA expression { /* Несколько аргументов: "2.0, 3.0" */
    strcpy($$, $1);
    strcat($$, ", ");
    strcat($$, $3);
}
;

%%

int main(void) {
    yyin = fopen("start.c", "r");
    yyout = fopen("result.txt", "w");
    
    if (!yyin) {
        printf("Error: Cannot open start.c\n");
        return 1;
    }
    if (!yyout) {
        printf("Error: Cannot open result.txt\n");
        fclose(yyin);
        return 1;
    }
    
    fprintf(yyout, "import math\n\n");
    
    yyparse();

    fclose(yyin);
    fclose(yyout);
    return 0;
}

void yyerror(const char *s) {
    fprintf(stderr, "Syntax error: %s\n", s);
}