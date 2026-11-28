#include <assert.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>

static long fail_after = -1;
static void* system_malloc(size_t size) { return malloc(size); }
static void* system_realloc(void* ptr, size_t size) { return realloc(ptr, size); }
static void* fault_malloc(size_t size);
static void* fault_realloc(void* ptr, size_t size);
#define malloc fault_malloc
#define realloc fault_realloc
#define NeedGraph
#include "../generic_dsa.c"
static int cmp_int(int a, int b) { return (a > b) - (a < b); }
GraphBuilder(FM, int, 1, Matrix, cmp_int) GraphBuilder(FL, int, 1, List, cmp_int)
    GraphBuilder(FUL, int, 0, List, cmp_int) VectorBuilder(FV, int, 0.0, 0) LLBuilder(FS, int, S)
#undef malloc
#undef realloc

        static void* fault_malloc(size_t size) {
    if (fail_after == 0) {
        fail_after = -1;
        return NULL;
    }
    if (fail_after > 0) fail_after--;
    return system_malloc(size);
}
static void* fault_realloc(void* ptr, size_t size) {
    if (fail_after == 0) {
        fail_after = -1;
        return NULL;
    }
    if (fail_after > 0) fail_after--;
    return system_realloc(ptr, size);
}

static void test_vector_init_failures(void) {
    int reached_success = 0;
    for (long k = 0; k < 8; k++) {
        FV_Vector* v = NULL;
        fail_after = k;
        Error err = FV_Vector_init(&v, NULL, 0);
        fail_after = -1;
        if (err == ERR_NONE) {
            assert(v != NULL && v->len == 0 && v->size == 8);
            FV_Vector_free(v);
            reached_success = 1;
            break;
        }
        assert(err == ERR_ALLOC_FAILED);
        assert(v == NULL);
    }
    assert(reached_success);
}

static void test_vector_growth_failure(void) {
    FV_Vector* v = NULL;
    assert(FV_Vector_init(&v, NULL, 0) == ERR_NONE);
    for (int i = 0; i < 8; i++) assert(FV_Vector_append(v, i) == ERR_NONE);
    fail_after = 0;
    Error err = FV_Vector_append(v, 99);
    fail_after = -1;
    assert(err == ERR_ALLOC_FAILED);
    assert(v->len == 8 && v->size == 8);
    for (int i = 0; i < 8; i++) assert(v->data[i] == i);
    assert(FV_Vector_append(v, 99) == ERR_NONE);
    assert(v->len == 9 && v->size == 16 && v->data[8] == 99);
    FV_Vector_free(v);
}

static void test_vector_sort_failure(void) {
    int arr[] = {5, 1, 4};
    FV_Vector* v = NULL;
    assert(FV_Vector_init(&v, arr, 3) == ERR_NONE);
    fail_after = 0;
    Error err = FV_Vector_sort(v);
    fail_after = -1;
    assert(err == ERR_ALLOC_FAILED);
    assert(v->len == 3 && v->data[0] == 5 && v->data[1] == 1 && v->data[2] == 4);
    FV_Vector_free(v);
}

static void test_sll_init_failures(void) {
    int arr[] = {10, 20, 30, 40};
    int reached_success = 0;
    for (long k = 0; k < 12; k++) {
        FS_LL* list = NULL;
        fail_after = k;
        Error err = FS_LL_init(&list, arr, 4);
        fail_after = -1;
        if (err == ERR_NONE) {
            assert(list != NULL && FS_LL_len(list) == 4);
            FS_LL_free(list);
            reached_success = 1;
            break;
        }
        assert(err == ERR_ALLOC_FAILED);
        assert(list == NULL);
    }
    assert(reached_success);
}

static void test_matrix_init_failures(void) {
    int nodes[] = {0, 1, 2, 3};
    int reached_success = 0;
    for (long k = 0; k < 80; k++) {
        FM_Graph* g = NULL;
        fail_after = k;
        Error err = FM_Graph_init(&g, nodes, 4);
        fail_after = -1;
        if (err == ERR_NONE) {
            assert(g != NULL);
            assert(FM_Graph_numNodes(g) == 4);
            assert(FM_Graph_numEdges(g) == 0);
            FM_Graph_free(g);
            reached_success = 1;
            break;
        }
        assert(err == ERR_ALLOC_FAILED);
        assert(g == NULL);
    }
    assert(reached_success);
}

static void test_list_init_failures(void) {
    int nodes[] = {0, 1, 2, 3};
    int reached_success = 0;
    for (long k = 0; k < 100; k++) {
        FL_Graph* g = NULL;
        fail_after = k;
        Error err = FL_Graph_init(&g, nodes, 4);
        fail_after = -1;
        if (err == ERR_NONE) {
            assert(g != NULL);
            assert(FL_Graph_numNodes(g) == 4);
            assert(FL_Graph_numEdges(g) == 0);
            FL_Graph_free(g);
            reached_success = 1;
            break;
        }
        assert(err == ERR_ALLOC_FAILED);
        assert(g == NULL);
    }
    assert(reached_success);
}

static void test_add_node_rollback_matrix(void) {
    int nodes[] = {0, 1, 2, 3, 4};
    int reached_success = 0;
    for (long k = 0; k < 100; k++) {
        FM_Graph* g = NULL;
        assert(FM_Graph_init(&g, nodes, 5) == ERR_NONE);
        assert(FM_Graph_addEdge(g, 0, 1, 7) == ERR_NONE);
        fail_after = k;
        Error err = FM_Graph_addNode(g, 5);
        fail_after = -1;
        if (err == ERR_NONE) {
            assert(FM_Graph_numNodes(g) == 6);
            assert(FM_Graph_edgeWeight(g, 0, 1) == 7);
            FM_Graph_free(g);
            reached_success = 1;
            break;
        }
        assert(err == ERR_ALLOC_FAILED);
        assert(FM_Graph_numNodes(g) == 5);
        assert(FM_Graph_numEdges(g) == 1);
        assert(FM_Graph_edgeWeight(g, 0, 1) == 7);
        assert(FM_Graph_addNode(g, 5) == ERR_NONE);
        assert(FM_Graph_numNodes(g) == 6);
        FM_Graph_free(g);
    }
    assert(reached_success);
}

static void test_add_node_rollback_list(void) {
    int nodes[] = {0, 1, 2, 3, 4};
    int reached_success = 0;
    for (long k = 0; k < 100; k++) {
        FL_Graph* g = NULL;
        assert(FL_Graph_init(&g, nodes, 5) == ERR_NONE);
        assert(FL_Graph_addEdge(g, 0, 1, 7) == ERR_NONE);
        fail_after = k;
        Error err = FL_Graph_addNode(g, 5);
        fail_after = -1;
        if (err == ERR_NONE) {
            assert(FL_Graph_numNodes(g) == 6);
            assert(FL_Graph_edgeWeight(g, 0, 1) == 7);
            FL_Graph_free(g);
            reached_success = 1;
            break;
        }
        assert(err == ERR_ALLOC_FAILED);
        assert(FL_Graph_numNodes(g) == 5);
        assert(FL_Graph_numEdges(g) == 1);
        assert(FL_Graph_edgeWeight(g, 0, 1) == 7);
        assert(FL_Graph_addNode(g, 5) == ERR_NONE);
        assert(FL_Graph_numNodes(g) == 6);
        FL_Graph_free(g);
    }
    assert(reached_success);
}

static void test_undirected_edge_rollback_list(void) {
    int nodes[] = {0, 1, 2, 3, 4, 5, 6, 7, 8, 9};
    FUL_Graph* g = NULL;
    assert(FUL_Graph_init(&g, nodes, 10) == ERR_NONE);
    assert(FUL_Graph_addEdge(g, 1, 0, 1) == ERR_NONE);
    assert(FUL_Graph_addEdge(g, 1, 2, 1) == ERR_NONE);
    assert(FUL_Graph_addEdge(g, 1, 3, 1) == ERR_NONE);
    assert(FUL_Graph_addEdge(g, 1, 4, 1) == ERR_NONE);
    assert(FUL_Graph_addEdge(g, 1, 5, 1) == ERR_NONE);
    assert(FUL_Graph_addEdge(g, 1, 6, 1) == ERR_NONE);
    assert(FUL_Graph_addEdge(g, 1, 7, 1) == ERR_NONE);
    assert(FUL_Graph_addEdge(g, 1, 8, 1) == ERR_NONE);
    assert(FUL_Graph_outDegree(g, 1) == 8);
    /* Two edge allocations succeed; realloc of the full destination list fails. */
    fail_after = 2;
    Error err = FUL_Graph_addEdge(g, 9, 1, 6);
    fail_after = -1;
    assert(err == ERR_ALLOC_FAILED);
    assert(FUL_Graph_numEdges(g) == 8);
    assert(FUL_Graph_edgeWeight(g, 9, 1) == INT_MAX);
    assert(FUL_Graph_edgeWeight(g, 1, 9) == INT_MAX);
    assert(FUL_Graph_outDegree(g, 9) == 0);
    assert(FUL_Graph_inDegree(g, 9) == 0);
    assert(FUL_Graph_outDegree(g, 1) == 8);
    assert(FUL_Graph_addEdge(g, 9, 1, 6) == ERR_NONE);
    assert(FUL_Graph_numEdges(g) == 9);
    assert(FUL_Graph_edgeWeight(g, 9, 1) == 6);
    assert(FUL_Graph_edgeWeight(g, 1, 9) == 6);
    FUL_Graph_free(g);
}

static void test_directed_edge_rollback_list(void) {
    int nodes[] = {0, 1, 2, 3, 4, 5, 6, 7, 8, 9};
    FL_Graph* g = NULL;
    assert(FL_Graph_init(&g, nodes, 10) == ERR_NONE);
    assert(FL_Graph_addEdge(g, 1, 0, 1) == ERR_NONE);
    assert(FL_Graph_addEdge(g, 1, 2, 1) == ERR_NONE);
    assert(FL_Graph_addEdge(g, 1, 3, 1) == ERR_NONE);
    assert(FL_Graph_addEdge(g, 1, 4, 1) == ERR_NONE);
    assert(FL_Graph_addEdge(g, 1, 5, 1) == ERR_NONE);
    assert(FL_Graph_addEdge(g, 1, 6, 1) == ERR_NONE);
    assert(FL_Graph_addEdge(g, 1, 7, 1) == ERR_NONE);
    assert(FL_Graph_addEdge(g, 1, 8, 1) == ERR_NONE);
    fail_after = 1; /* Edge allocation succeeds; list realloc fails. */
    Error err = FL_Graph_addEdge(g, 1, 9, 6);
    fail_after = -1;
    assert(err == ERR_ALLOC_FAILED);
    assert(FL_Graph_numEdges(g) == 8);
    assert(FL_Graph_edgeWeight(g, 1, 9) == INT_MAX);
    assert(FL_Graph_outDegree(g, 1) == 8);
    assert(FL_Graph_inDegree(g, 9) == 0);
    assert(FL_Graph_addEdge(g, 1, 9, 6) == ERR_NONE);
    assert(FL_Graph_numEdges(g) == 9);
    assert(FL_Graph_edgeWeight(g, 1, 9) == 6);
    FL_Graph_free(g);
}

int main(void) {
    test_vector_init_failures();
    test_vector_growth_failure();
    test_vector_sort_failure();
    test_sll_init_failures();
    test_matrix_init_failures();
    test_list_init_failures();
    test_add_node_rollback_matrix();
    test_add_node_rollback_list();
    test_undirected_edge_rollback_list();
    test_directed_edge_rollback_list();
    puts("allocation-failure cleanup tests passed");
}
