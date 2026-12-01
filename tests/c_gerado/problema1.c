#include "runtime.h"




int main() {
int c;
float x;
float y;
printf("%s", "insira os valores: \n");
scanf("%f%f%d", &x, &y, &c);
float final = pow(x, 2) - y + c;
printf("%f", final);
vetor_liberar_todos();};
