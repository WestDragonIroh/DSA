// Graph Representation and Traversals

#include <limits.h>
#include <stdio.h>
#include <stdlib.h>

// #define LOG_LEVEL 6
// #define VectorBuilder

#include "a.c"

// Enums, Macros, Structs, Unions

// Macro Builder

VectorBuilder(vec, int, 0);

// Functions

// Main

int main() {
    vec_Vector* vector;
    Error err = vec_Vector_init(&vector, NULL, 0);
    printf("Hello, World!\n");
    for (int i = 0; i < 10; i++) {
        err = vec_Vector_insert(vector, i, i);
    }
    return 0;
}
