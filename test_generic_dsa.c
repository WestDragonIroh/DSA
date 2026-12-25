/*
 * Unified regression test suite for generic_dsa.c
 *
 * Build with AddressSanitizer and UndefinedBehaviorSanitizer.
 * Run from the project root through c_testing/run_tests.sh.
 */
#include <assert.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define NeedGraph
#define NeedHeap
#define NeedTree

/* Allocation-failure injection is enabled while generic_dsa.c is compiled. */
static long fail_after = -1;
static void* system_malloc(size_t size) { return malloc(size); }
static void* system_realloc(void* ptr, size_t size) { return realloc(ptr, size); }
static void* fault_malloc(size_t size);
static void* fault_realloc(void* ptr, size_t size);

#define malloc fault_malloc
#define realloc fault_realloc
#include "generic_dsa.c"

static int failure_cmp_int(int a, int b) { return (a > b) - (a < b); }
static int reverse_cmp_int(int a, int b) { return (a < b) - (a > b); }
GraphBuilder(FM, int, 1, Matrix, failure_cmp_int) GraphBuilder(FL, int, 1, List, failure_cmp_int)
    GraphBuilder(FUL, int, 0, List, failure_cmp_int) VectorBuilder(FV, int, 0.0, 0) LLBuilder(FS, int, S)
#if defined(__clang__)
    #pragma clang diagnostic push
    #pragma clang diagnostic ignored "-Wunused-variable"
#elif defined(__GNUC__)
    #pragma GCC diagnostic push
    #pragma GCC diagnostic ignored "-Wunused-variable"
#endif
        HeapBuilder(HMin, int, 0, 0) HeapBuilder(HMax, int, 1, 0) HeapBuilder(HReverseMin, int, 0, reverse_cmp_int)
            HeapBuilder(HReverseMax, int, 1, reverse_cmp_int)
#if defined(__clang__)
    #pragma clang diagnostic pop
#elif defined(__GNUC__)
    #pragma GCC diagnostic pop
#endif

                static void* fault_malloc(size_t size) {
    if (fail_after == 0) {
        fail_after = -1;
        return NULL;
    }
    if (fail_after > 0) {
        fail_after--;
    }
    return system_malloc(size);
}

static void* fault_realloc(void* ptr, size_t size) {
    if (fail_after == 0) {
        fail_after = -1;
        return NULL;
    }
    if (fail_after > 0) {
        fail_after--;
    }
    return system_realloc(ptr, size);
}

/* ==================== test_failures.c ==================== */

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
        assert(err != ERR_NONE);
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
    assert(err != ERR_NONE);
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
    assert(err != ERR_NONE);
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
        assert(err != ERR_NONE);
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
        assert(err != ERR_NONE);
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
        assert(err != ERR_NONE);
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
        assert(err != ERR_NONE);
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
        assert(err != ERR_NONE);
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
    assert(err != ERR_NONE);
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
    assert(err != ERR_NONE);
    assert(FL_Graph_numEdges(g) == 8);
    assert(FL_Graph_edgeWeight(g, 1, 9) == INT_MAX);
    assert(FL_Graph_outDegree(g, 1) == 8);
    assert(FL_Graph_inDegree(g, 9) == 0);
    assert(FL_Graph_addEdge(g, 1, 9, 6) == ERR_NONE);
    assert(FL_Graph_numEdges(g) == 9);
    assert(FL_Graph_edgeWeight(g, 1, 9) == 6);
    FL_Graph_free(g);
}

/* ==================== test_runtime.c ==================== */

static int runtime_cmp_int(int a, int b) { return (a > b) - (a < b); }
static int cmp_str(const char* a, const char* b) { return strcmp(a, b); }
LLBuilder(RuntimeTestS, int, S) LLBuilder(RuntimeTestD, int, D) LLBuilder(RuntimeTestSC, int, SC)
    LLBuilder(RuntimeTestDC, int, DC) QueueBuilder(RuntimeTestQA, int, Array, 4)
        GraphBuilder(RuntimeTestGM, int, 1, Matrix, runtime_cmp_int)
            GraphBuilder(RuntimeTestGL, int, 1, List, runtime_cmp_int)
                GraphBuilder(RuntimeTestGUM, int, 0, Matrix, runtime_cmp_int)
                    GraphBuilder(RuntimeTestGUL, int, 0, List, runtime_cmp_int)
                        GraphBuilder(RuntimeTestSM, const char*, 1, Matrix, cmp_str)
                            GraphBuilder(RuntimeTestSL, const char*, 1, List, cmp_str)

                                static void test_sll_delete(void) {
    int a[] = {1, 2, 3};
    RuntimeTestS_LL* l = NULL;
    assert(RuntimeTestS_LL_init(&l, a, 3) == ERR_NONE);
    int out = 0;
    assert(RuntimeTestS_LL_delete(l, 1, &out) == ERR_NONE);
    assert(out == 2);
    assert(RuntimeTestS_LL_len(l) == 2);
    int head = 0, tail = 0;
    assert(RuntimeTestS_LL_peekHead(l, &head) == ERR_NONE && head == 1);
    assert(RuntimeTestS_LL_peekTail(l, &tail) == ERR_NONE && tail == 3);
    RuntimeTestS_LL_free(l);
}

static void test_queue_overflow(void) {
    RuntimeTestQA_Queue* q = NULL;
    int out;
    assert(RuntimeTestQA_Queue_init(&q) == ERR_NONE);
    assert(RuntimeTestQA_Queue_enqueue(q, 1) == ERR_NONE);
    assert(RuntimeTestQA_Queue_enqueue(q, 2) == ERR_NONE);
    assert(RuntimeTestQA_Queue_enqueue(q, 3) == ERR_NONE);
    assert(RuntimeTestQA_Queue_enqueue(q, 4) == ERR_NONE);
    assert(RuntimeTestQA_Queue_enqueue(q, 5) != ERR_NONE);
    assert(RuntimeTestQA_Queue_dequeue(q, &out) == ERR_NONE && out == 1);
    assert(RuntimeTestQA_Queue_dequeue(q, &out) == ERR_NONE && out == 2);
    assert(RuntimeTestQA_Queue_dequeue(q, &out) == ERR_NONE && out == 3);
    assert(RuntimeTestQA_Queue_dequeue(q, &out) == ERR_NONE && out == 4);
    assert(RuntimeTestQA_Queue_dequeue(q, &out) != ERR_NONE);
    RuntimeTestQA_Queue_free(q);
}

static void test_matrix_init(void) {
    int a[] = {10, 20, 30};
    RuntimeTestGM_Graph* g = NULL;
    assert(RuntimeTestGM_Graph_init(&g, a, 3) == ERR_NONE);
    assert(RuntimeTestGM_Graph_numNodes(g) == 3);
    assert(RuntimeTestGM_Graph_numEdges(g) == 0);
    assert(RuntimeTestGM_Graph_edgeWeight(g, 10, 20) == INT_MAX);
    RuntimeTestGM_Graph_free(g);
}

static void test_graph_min_weight(void) {
    int a[] = {1, 2, 3};
    RuntimeTestGL_Graph* g = NULL;
    assert(RuntimeTestGL_Graph_init(&g, a, 3) == ERR_NONE);
    assert(RuntimeTestGL_Graph_numEdges(g) == 0);
    assert(RuntimeTestGL_Graph_addEdge(g, 1, 2, 9) == ERR_NONE);
    assert(RuntimeTestGL_Graph_addEdge(g, 1, 2, 3) == ERR_NONE);
    assert(RuntimeTestGL_Graph_edgeWeight(g, 1, 2) == 3);
    assert(RuntimeTestGL_Graph_numEdges(g) == 1);
    assert(RuntimeTestGL_Graph_outDegree(g, 1) == 1);
    assert(RuntimeTestGL_Graph_inDegree(g, 2) == 1);
    RuntimeTestGL_Graph_free(g);
}

static void test_undirected_graph(void) {
    int a[] = {1, 2, 3};
    RuntimeTestGUL_Graph* g = NULL;
    assert(RuntimeTestGUL_Graph_init(&g, a, 3) == ERR_NONE);
    assert(RuntimeTestGUL_Graph_addEdge(g, 1, 2, 5) == ERR_NONE);
    assert(RuntimeTestGUL_Graph_numEdges(g) == 1);
    assert(RuntimeTestGUL_Graph_edgeWeight(g, 1, 2) == 5);
    assert(RuntimeTestGUL_Graph_edgeWeight(g, 2, 1) == 5);
    assert(RuntimeTestGUL_Graph_outDegree(g, 1) == 1);
    assert(RuntimeTestGUL_Graph_outDegree(g, 2) == 1);
    assert(RuntimeTestGUL_Graph_removeEdge(g, 1, 2) == ERR_NONE);
    assert(RuntimeTestGUL_Graph_numEdges(g) == 0);
    RuntimeTestGUL_Graph_free(g);
}

static void test_neighbors_and_string_keys(void) {
    const char* nodes[] = {"alpha", "beta", "gamma"};
    RuntimeTestSM_Graph* gm = NULL;
    RuntimeTestSL_Graph* gl = NULL;
    assert(RuntimeTestSM_Graph_init(&gm, (const char**)nodes, 3) == ERR_NONE);
    assert(RuntimeTestSL_Graph_init(&gl, (const char**)nodes, 3) == ERR_NONE);
    assert(RuntimeTestSM_Graph_isDirected(gm) == 1 && RuntimeTestSL_Graph_isDirected(gl) == 1);
    assert(RuntimeTestSM_Graph_addEdge(gm, "alpha", "beta", 7) == ERR_NONE);
    assert(RuntimeTestSL_Graph_addEdge(gl, "alpha", "beta", 7) == ERR_NONE);
    assert(RuntimeTestSM_Graph_addEdge(gm, "alpha", "beta", 4) == ERR_NONE);
    assert(RuntimeTestSL_Graph_addEdge(gl, "alpha", "beta", 4) == ERR_NONE);
    assert(RuntimeTestSM_Graph_addEdge(gm, "alpha", "gamma", 2) == ERR_NONE);
    assert(RuntimeTestSL_Graph_addEdge(gl, "alpha", "gamma", 2) == ERR_NONE);
    assert(RuntimeTestSM_Graph_edgeWeight(gm, "alpha", "beta") == 4);
    assert(RuntimeTestSL_Graph_edgeWeight(gl, "alpha", "beta") == 4);
    assert(RuntimeTestSM_Graph_numEdges(gm) == 2 && RuntimeTestSL_Graph_numEdges(gl) == 2);
    assert(RuntimeTestSM_Graph_neighbor(gm, "alpha", 0) == 1);
    assert(RuntimeTestSM_Graph_neighbor(gm, "alpha", 1) == 2);
    assert(RuntimeTestSL_Graph_neighbor(gl, "alpha", 0) == 1);
    assert(RuntimeTestSL_Graph_neighbor(gl, "alpha", 1) == 2);
    assert(RuntimeTestSM_Graph_neighbor(gm, "alpha", 2) == -1);
    assert(RuntimeTestSL_Graph_neighbor(gl, "alpha", -1) == -1);
    assert(RuntimeTestSM_Graph_addEdge(gm, "alpha", "beta", INT_MAX) != ERR_NONE);
    assert(RuntimeTestSL_Graph_addEdge(gl, "alpha", "beta", INT_MAX) != ERR_NONE);
    assert(RuntimeTestSM_Graph_removeNode(gm, "beta") == ERR_NONE);
    assert(RuntimeTestSL_Graph_removeNode(gl, "beta") == ERR_NONE);
    assert(RuntimeTestSM_Graph_neighbor(gm, "alpha", 0) == 1);
    assert(RuntimeTestSL_Graph_neighbor(gl, "alpha", 0) == 1);
    RuntimeTestSM_Graph_free(gm);
    RuntimeTestSL_Graph_free(gl);

    const char* duplicates[] = {"same", "same"};
    gm = NULL;
    gl = NULL;
    assert(RuntimeTestSM_Graph_init(&gm, (const char**)duplicates, 2) != ERR_NONE);
    assert(RuntimeTestSL_Graph_init(&gl, (const char**)duplicates, 2) != ERR_NONE);
    assert(gm == NULL && gl == NULL);
}

/* ==================== test_graph_fuzz.c ==================== */

static int graph_cmp_int(int a, int b) { return (a > b) - (a < b); }
GraphBuilder(DM, int, 1, Matrix, graph_cmp_int) GraphBuilder(DL, int, 1, List, graph_cmp_int)
    GraphBuilder(UM, int, 0, Matrix, graph_cmp_int) GraphBuilder(UL, int, 0, List, graph_cmp_int)
#define RUN_GRAPH_TEST(MP, LP, DIRECTED)                                                            \
    static void run_##MP##_##LP(void) {                                                             \
        MP##_Graph* gm = NULL;                                                                      \
        LP##_Graph* gl = NULL;                                                                      \
        assert(MP##_Graph_init(&gm, NULL, 0) == ERR_NONE);                                          \
        assert(LP##_Graph_init(&gl, NULL, 0) == ERR_NONE);                                          \
        int alive[8] = {0};                                                                         \
        int w[8][8];                                                                                \
        for (int i = 0; i < 8; i++)                                                                 \
            for (int j = 0; j < 8; j++) w[i][j] = INT_MAX;                                          \
        srand(999 + DIRECTED);                                                                      \
        for (int step = 0; step < 15000; step++) {                                                  \
            int op = rand() % 5, a = rand() % 8, b = rand() % 8, wt = rand() % 31 - 10;             \
            if (op == 0) {                                                                          \
                Error e1 = MP##_Graph_addNode(gm, a), e2 = LP##_Graph_addNode(gl, a);               \
                assert(e1 == ERR_NONE && e2 == ERR_NONE);                                           \
                if (!alive[a]) {                                                                    \
                    alive[a] = 1;                                                                   \
                    for (int k = 0; k < 8; k++) {                                                   \
                        w[a][k] = INT_MAX;                                                          \
                        w[k][a] = INT_MAX;                                                          \
                    }                                                                               \
                }                                                                                   \
            } else if (op == 1) {                                                                   \
                Error e1 = MP##_Graph_removeNode(gm, a), e2 = LP##_Graph_removeNode(gl, a);         \
                assert(e1 == ERR_NONE && e2 == ERR_NONE);                                           \
                if (alive[a]) {                                                                     \
                    alive[a] = 0;                                                                   \
                    for (int k = 0; k < 8; k++) {                                                   \
                        w[a][k] = INT_MAX;                                                          \
                        w[k][a] = INT_MAX;                                                          \
                    }                                                                               \
                }                                                                                   \
            } else if (op == 2) {                                                                   \
                Error e1 = MP##_Graph_addEdge(gm, a, b, wt), e2 = LP##_Graph_addEdge(gl, a, b, wt); \
                if (alive[a] && alive[b]) {                                                         \
                    assert(e1 == ERR_NONE && e2 == ERR_NONE);                                       \
                    if (wt < w[a][b]) {                                                             \
                        w[a][b] = wt;                                                               \
                        if (!DIRECTED) w[b][a] = wt;                                                \
                    }                                                                               \
                } else {                                                                            \
                    assert(e1 != ERR_NONE && e2 != ERR_NONE);                                       \
                }                                                                                   \
            } else if (op == 3) {                                                                   \
                Error e1 = MP##_Graph_removeEdge(gm, a, b), e2 = LP##_Graph_removeEdge(gl, a, b);   \
                if (alive[a] && alive[b]) {                                                         \
                    assert(e1 == ERR_NONE && e2 == ERR_NONE);                                       \
                    w[a][b] = INT_MAX;                                                              \
                    if (!DIRECTED) w[b][a] = INT_MAX;                                               \
                } else {                                                                            \
                    assert(e1 != ERR_NONE && e2 != ERR_NONE);                                       \
                }                                                                                   \
            } else {                                                                                \
                MP##_Graph* cm = NULL;                                                              \
                LP##_Graph* cl = NULL;                                                              \
                assert(MP##_Graph_copyEmpty(gm, &cm) == ERR_NONE);                                  \
                assert(LP##_Graph_copyEmpty(gl, &cl) == ERR_NONE);                                  \
                assert(MP##_Graph_numNodes(cm) == MP##_Graph_numNodes(gm));                         \
                assert(LP##_Graph_numNodes(cl) == LP##_Graph_numNodes(gl));                         \
                assert(MP##_Graph_numEdges(cm) == 0);                                               \
                assert(LP##_Graph_numEdges(cl) == 0);                                               \
                MP##_Graph_free(cm);                                                                \
                LP##_Graph_free(cl);                                                                \
            }                                                                                       \
            int n = 0, edges = 0;                                                                   \
            for (int i = 0; i < 8; i++)                                                             \
                if (alive[i]) n++;                                                                  \
            for (int i = 0; i < 8; i++)                                                             \
                for (int j = 0; j < 8; j++)                                                         \
                    if (w[i][j] != INT_MAX) {                                                       \
                        if (DIRECTED)                                                               \
                            edges++;                                                                \
                        else if (i <= j)                                                            \
                            edges++;                                                                \
                    }                                                                               \
            assert(MP##_Graph_numNodes(gm) == n);                                                   \
            assert(LP##_Graph_numNodes(gl) == n);                                                   \
            assert(MP##_Graph_numEdges(gm) == edges);                                               \
            assert(LP##_Graph_numEdges(gl) == edges);                                               \
            for (int i = 0; i < 8; i++) {                                                           \
                if (!alive[i]) continue;                                                            \
                int out = 0, in = 0;                                                                \
                for (int j = 0; j < 8; j++) {                                                       \
                    if (w[i][j] != INT_MAX) out++;                                                  \
                    if (w[j][i] != INT_MAX) in++;                                                   \
                }                                                                                   \
                assert(MP##_Graph_outDegree(gm, i) == out);                                         \
                assert(LP##_Graph_outDegree(gl, i) == out);                                         \
                assert(MP##_Graph_inDegree(gm, i) == in);                                           \
                assert(LP##_Graph_inDegree(gl, i) == in);                                           \
                int deg = DIRECTED ? out + in : out;                                                \
                assert(MP##_Graph_degree(gm, i) == deg);                                            \
                assert(LP##_Graph_degree(gl, i) == deg);                                            \
                for (int j = 0; j < 8; j++) {                                                       \
                    assert(MP##_Graph_edgeWeight(gm, i, j) == w[i][j]);                             \
                    assert(LP##_Graph_edgeWeight(gl, i, j) == w[i][j]);                             \
                }                                                                                   \
            }                                                                                       \
        }                                                                                           \
        MP##_Graph_free(gm);                                                                        \
        LP##_Graph_free(gl);                                                                        \
    }

        RUN_GRAPH_TEST(DM, DL, 1) RUN_GRAPH_TEST(UM, UL, 0)

    /* ==================== test_lists.c ==================== */

    typedef struct {
    int count;
    int values[128];
} CallbackData;
static int collect_value(int value, int index, void* user_data) {
    CallbackData* data = (CallbackData*)user_data;
    data->values[index] = value;
    data->count += 1;
    return 1;
}

LLBuilder(ListTestS, int, S) LLBuilder(ListTestD, int, D) LLBuilder(ListTestSC, int, SC) LLBuilder(ListTestDC, int, DC)
#define TEST_LIST(PREFIX, NODETYPE, CIRCULAR, DOUBLY)                                         \
    static void test_##PREFIX(void) {                                                         \
        PREFIX##_LL* list = NULL;                                                             \
        int expected[128];                                                                    \
        int n = 0;                                                                            \
        assert(PREFIX##_LL_init(&list, NULL, 0) == ERR_NONE);                                 \
        srand(1234);                                                                          \
        for (int step = 0; step < 20000; step++) {                                            \
            int op = rand() % 4;                                                              \
            if ((op == 0 || n == 0) && n < 120) {                                             \
                int idx = rand() % (n + 1);                                                   \
                int value = rand();                                                           \
                assert(PREFIX##_LL_insert(list, idx, value) == ERR_NONE);                     \
                for (int j = n; j > idx; j--) expected[j] = expected[j - 1];                  \
                expected[idx] = value;                                                        \
                n++;                                                                          \
            } else if (op == 1 && n > 0) {                                                    \
                int idx = rand() % n;                                                         \
                int got = 0;                                                                  \
                assert(PREFIX##_LL_delete(list, idx, &got) == ERR_NONE);                      \
                assert(got == expected[idx]);                                                 \
                for (int j = idx; j < n - 1; j++) expected[j] = expected[j + 1];              \
                n--;                                                                          \
            } else if (op == 2) {                                                             \
                PREFIX##_LL_reverse(list);                                                    \
                for (int j = 0; j < n / 2; j++) {                                             \
                    int t = expected[j];                                                      \
                    expected[j] = expected[n - 1 - j];                                        \
                    expected[n - 1 - j] = t;                                                  \
                }                                                                             \
            } else if (op == 3 && n > 0) {                                                    \
                int idx = rand() % n;                                                         \
                int got = 0;                                                                  \
                if (idx == 0)                                                                 \
                    assert(PREFIX##_LL_deleteHead(list, &got) == ERR_NONE);                   \
                else if (idx == n - 1)                                                        \
                    assert(PREFIX##_LL_deleteTail(list, &got) == ERR_NONE);                   \
                else                                                                          \
                    assert(PREFIX##_LL_delete(list, idx, &got) == ERR_NONE);                  \
                assert(got == expected[idx]);                                                 \
                for (int j = idx; j < n - 1; j++) {                                           \
                    expected[j] = expected[j + 1];                                            \
                }                                                                             \
                n--;                                                                          \
            }                                                                                 \
            assert(PREFIX##_LL_len(list) == n);                                               \
            NODETYPE* node = list->ll->head;                                                  \
            for (int j = 0; j < n; j++) {                                                     \
                assert(node != NULL);                                                         \
                assert(node->value == expected[j]);                                           \
                node = node->next;                                                            \
            }                                                                                 \
            if (CIRCULAR) {                                                                   \
                if (n == 0) {                                                                 \
                    assert(list->ll->head == NULL && list->ll->tail == NULL);                 \
                } else {                                                                      \
                    assert(node == list->ll->head);                                           \
                    assert(list->ll->tail->next == list->ll->head);                           \
                }                                                                             \
            } else {                                                                          \
                assert(node == NULL);                                                         \
                if (n == 0)                                                                   \
                    assert(list->ll->head == NULL && list->ll->tail == NULL);                 \
                else                                                                          \
                    assert(                                                                   \
                        list->ll->tail != NULL && list->ll->tail->value == expected[n - 1] && \
                        list->ll->tail->next == NULL);                                        \
            }                                                                                 \
        }                                                                                     \
        CallbackData callback_data = {0};                                                     \
        PREFIX##_LL_forEach(list, collect_value, &callback_data);                             \
        assert(callback_data.count == n);                                                     \
        for (int i = 0; i < n; i++) assert(callback_data.values[i] == expected[i]);           \
        PREFIX##_LL_forEach(list, NULL, NULL);                                                \
        PREFIX##_LL_free(list);                                                               \
    }

    TEST_LIST(ListTestS, ListTestS_SLLNode, 0, 0) TEST_LIST(ListTestD, ListTestD_DLLNode, 0, 1)
        TEST_LIST(ListTestSC, ListTestSC_SCLLNode, 1, 0) TEST_LIST(ListTestDC, ListTestDC_DCLLNode, 1, 1)

    /* ==================== test_doubly.c ==================== */

    LLBuilder(DoublyTestD, int, D) LLBuilder(DoublyTestDC, int, DC)
#define TEST_DOUBLY(PREFIX, NODETYPE, CIRCULAR)                                        \
    static void test_##PREFIX(void) {                                                  \
        PREFIX##_LL* list = NULL;                                                      \
        int exp[128], n = 0;                                                           \
        assert(PREFIX##_LL_init(&list, NULL, 0) == ERR_NONE);                          \
        srand(9876);                                                                   \
        for (int step = 0; step < 25000; step++) {                                     \
            int op = rand() % 3;                                                       \
            if ((op == 0 || n == 0) && n < 120) {                                      \
                int idx = rand() % (n + 1), v = rand();                                \
                assert(PREFIX##_LL_insert(list, idx, v) == ERR_NONE);                  \
                for (int j = n; j > idx; j--) exp[j] = exp[j - 1];                     \
                exp[idx] = v;                                                          \
                n++;                                                                   \
            } else if (op == 1 && n > 0) {                                             \
                int idx = rand() % n, got = -1;                                        \
                assert(PREFIX##_LL_delete(list, idx, &got) == ERR_NONE);               \
                assert(got == exp[idx]);                                               \
                for (int j = idx; j < n - 1; j++) exp[j] = exp[j + 1];                 \
                n--;                                                                   \
            } else {                                                                   \
                PREFIX##_LL_reverse(list);                                             \
                for (int j = 0; j < n / 2; j++) {                                      \
                    int t = exp[j];                                                    \
                    exp[j] = exp[n - 1 - j];                                           \
                    exp[n - 1 - j] = t;                                                \
                }                                                                      \
            }                                                                          \
            assert(PREFIX##_LL_len(list) == n);                                        \
            NODETYPE *node = list->ll->head, *prev = CIRCULAR ? list->ll->tail : NULL; \
            for (int j = 0; j < n; j++) {                                              \
                assert(node != NULL);                                                  \
                assert(node->value == exp[j]);                                         \
                assert(node->prev == prev);                                            \
                prev = node;                                                           \
                node = node->next;                                                     \
            }                                                                          \
            if (CIRCULAR) {                                                            \
                if (n == 0) {                                                          \
                    assert(list->ll->head == NULL && list->ll->tail == NULL);          \
                } else {                                                               \
                    assert(node == list->ll->head);                                    \
                    assert(list->ll->tail->next == list->ll->head);                    \
                    assert(list->ll->head->prev == list->ll->tail);                    \
                    assert(prev == list->ll->tail);                                    \
                }                                                                      \
            } else {                                                                   \
                assert(node == NULL);                                                  \
                if (n == 0)                                                            \
                    assert(list->ll->head == NULL && list->ll->tail == NULL);          \
                else {                                                                 \
                    assert(list->ll->tail->next == NULL);                              \
                    assert(list->ll->tail == prev);                                    \
                }                                                                      \
            }                                                                          \
        }                                                                              \
        PREFIX##_LL_free(list);                                                        \
    }
        TEST_DOUBLY(DoublyTestD, DoublyTestD_DLLNode, 0) TEST_DOUBLY(DoublyTestDC, DoublyTestDC_DCLLNode, 1)

    /* ==================== test_containers.c ==================== */

    static int container_cmp_int(int a, int b) {
    return (a > b) - (a < b);
}
StackBuilder(SA, int, Array, 8) StackBuilder(SL, int, LL, 0) QueueBuilder(QA, int, Array, 5)
    QueueBuilder(QL, int, LL, 0) QueueBuilder(QD, int, DE, 0) VectorBuilder(V, int, 0.0, container_cmp_int)
        VectorBuilder(V15, int, 1.5, container_cmp_int) VectorBuilder(VLow, int, 1.1, container_cmp_int)
            VectorBuilder(VNum, int, 0.0, 0)
#define TEST_QUEUE(PREFIX, IS_FIXED)                                                                                  \
    static void test_##PREFIX(void) {                                                                                 \
        PREFIX##_Queue* q = NULL;                                                                                     \
        int exp[128];                                                                                                 \
        int n = 0;                                                                                                    \
        assert(PREFIX##_Queue_init(&q) == ERR_NONE);                                                                  \
        srand(455);                                                                                                   \
        for (int step = 0; step < 20000; step++) {                                                                    \
            int op = rand() % 6, value = rand(), out = -1;                                                            \
            if (op == 0 || op == 1) {                                                                                 \
                if (IS_FIXED && n == 5) {                                                                             \
                    Error e = op == 0 ? PREFIX##_Queue_enqueueFront(q, value) : PREFIX##_Queue_enqueueRear(q, value); \
                    assert(e != ERR_NONE);                                                                            \
                } else if (n == 100) {                                                                                \
                    /* Keep the test oracle within its fixed reference-array bounds. */                               \
                } else {                                                                                              \
                    Error e = op == 0 ? PREFIX##_Queue_enqueueFront(q, value) : PREFIX##_Queue_enqueueRear(q, value); \
                    assert(e == ERR_NONE);                                                                            \
                    if (op == 0) {                                                                                    \
                        for (int j = n; j > 0; j--) exp[j] = exp[j - 1];                                              \
                        exp[0] = value;                                                                               \
                    } else                                                                                            \
                        exp[n] = value;                                                                               \
                    n++;                                                                                              \
                }                                                                                                     \
            } else if (op == 2 || op == 3) {                                                                          \
                if (n == 0) {                                                                                         \
                    Error e = op == 2 ? PREFIX##_Queue_dequeueFront(q, &out) : PREFIX##_Queue_dequeueRear(q, &out);   \
                    assert(e != ERR_NONE);                                                                            \
                } else {                                                                                              \
                    Error e = op == 2 ? PREFIX##_Queue_dequeueFront(q, &out) : PREFIX##_Queue_dequeueRear(q, &out);   \
                    assert(e == ERR_NONE);                                                                            \
                    if (op == 2) {                                                                                    \
                        assert(out == exp[0]);                                                                        \
                        for (int j = 0; j < n - 1; j++) exp[j] = exp[j + 1];                                          \
                    } else                                                                                            \
                        assert(out == exp[n - 1]);                                                                    \
                    n--;                                                                                              \
                }                                                                                                     \
            } else {                                                                                                  \
                if (n == 0) {                                                                                         \
                    assert(PREFIX##_Queue_peekFront(q, &out) != ERR_NONE);                                            \
                    assert(PREFIX##_Queue_peekRear(q, &out) != ERR_NONE);                                             \
                } else {                                                                                              \
                    assert(PREFIX##_Queue_peekFront(q, &out) == ERR_NONE && out == exp[0]);                           \
                    assert(PREFIX##_Queue_peekRear(q, &out) == ERR_NONE && out == exp[n - 1]);                        \
                }                                                                                                     \
            }                                                                                                         \
        }                                                                                                             \
        PREFIX##_Queue_free(q);                                                                                       \
    }

                TEST_QUEUE(QA, 1) TEST_QUEUE(QL, 0) TEST_QUEUE(QD, 0)

#define TEST_STACK(PREFIX, IS_FIXED)                                                    \
    static void test_##PREFIX(void) {                                                   \
        PREFIX##_Stack* st = NULL;                                                      \
        int exp[128], n = 0;                                                            \
        assert(PREFIX##_Stack_init(&st) == ERR_NONE);                                   \
        srand(77);                                                                      \
        for (int step = 0; step < 10000; step++) {                                      \
            if ((rand() % 2) == 0) {                                                    \
                int v = rand();                                                         \
                if ((IS_FIXED && n == 8) || n == 100) {                                 \
                    assert(PREFIX##_Stack_push(st, v) != ERR_NONE);                     \
                } else {                                                                \
                    assert(PREFIX##_Stack_push(st, v) == ERR_NONE);                     \
                    exp[n++] = v;                                                       \
                }                                                                       \
            } else {                                                                    \
                int out = -1;                                                           \
                if (n == 0)                                                             \
                    assert(PREFIX##_Stack_pop(st, &out) != ERR_NONE);                   \
                else {                                                                  \
                    assert(PREFIX##_Stack_pop(st, &out) == ERR_NONE);                   \
                    assert(out == exp[--n]);                                            \
                }                                                                       \
            }                                                                           \
            if (n > 0) {                                                                \
                int out = -1;                                                           \
                assert(PREFIX##_Stack_peek(st, &out) == ERR_NONE && out == exp[n - 1]); \
            } else {                                                                    \
                int out = -1;                                                           \
                assert(PREFIX##_Stack_peek(st, &out) != ERR_NONE);                      \
            }                                                                           \
        }                                                                               \
        PREFIX##_Stack_free(st);                                                        \
    }
                    TEST_STACK(SA, 1) TEST_STACK(SL, 0)

                        static void test_vector(void) {
    V_Vector* v = NULL;
    int exp[200], n = 0;
    assert(V_Vector_init(&v, NULL, 0) == ERR_NONE);
    srand(123);
    for (int step = 0; step < 10000; step++) {
        int op = rand() % 6;
        if ((op == 0 || n == 0) && n < 150) {
            int idx = rand() % (n + 1), val = rand();
            assert(V_Vector_insert(v, idx, val) == ERR_NONE);
            for (int j = n; j > idx; j--) exp[j] = exp[j - 1];
            exp[idx] = val;
            n++;
        } else if (op == 1 && n > 0) {
            int idx = rand() % n, out = -1;
            assert(V_Vector_pop(v, idx, &out) == ERR_NONE);
            assert(out == exp[idx]);
            for (int j = idx; j < n - 1; j++) exp[j] = exp[j + 1];
            n--;
        } else if (op == 2 && n > 0) {
            int idx = rand() % n, out = -1;
            assert(V_Vector_swapRemove(v, idx, &out) == ERR_NONE);
            assert(out == exp[idx]);
            n--;
            if (idx != n) exp[idx] = exp[n];
        } else if (op == 3) {
            V_Vector_reverse(v);
            for (int j = 0; j < n / 2; j++) {
                int t = exp[j];
                exp[j] = exp[n - 1 - j];
                exp[n - 1 - j] = t;
            }
        } else if (op == 4) {
            assert(V_Vector_sort(v) == ERR_NONE);
            for (int i = 1; i < n; i++) {
                assert(V_Vector_getAt(v, i - 1) <= V_Vector_getAt(v, i));
            }
            for (int i = 0; i < n; i++) {
                exp[i] = V_Vector_getAt(v, i);
            }
        } else if (op == 5 && n < 150) {
            int val = rand();
            assert(V_Vector_append(v, val) == ERR_NONE);
            exp[n++] = val;
        }
        assert(V_Vector_len(v) == n);
        for (int i = 0; i < n; i++) assert(V_Vector_getAt(v, i) == exp[i]);
    }
    V_Vector_free(v);
}

#define TEST_VECTOR_GROWTH(PREFIX)                                                       \
    static void test_vector_growth_##PREFIX(void) {                                      \
        PREFIX##_Vector* v = NULL;                                                       \
        int initial[] = {0, 1, 2, 3, 4, 5, 6, 7, 8};                                     \
                                                                                         \
        /* Repeated appends must preserve every element across any number of resizes. */ \
        assert(PREFIX##_Vector_init(&v, NULL, 0) == ERR_NONE);                           \
        assert(PREFIX##_Vector_len(v) == 0);                                             \
        for (int i = 0; i < 128; i++) {                                                  \
            assert(PREFIX##_Vector_append(v, i) == ERR_NONE);                            \
            assert(PREFIX##_Vector_len(v) == i + 1);                                     \
        }                                                                                \
        for (int i = 0; i < 128; i++) {                                                  \
            assert(PREFIX##_Vector_getAt(v, i) == i);                                    \
        }                                                                                \
        PREFIX##_Vector_free(v);                                                         \
        v = NULL;                                                                        \
                                                                                         \
        /* Initialization from existing data must preserve its contents. */              \
        assert(PREFIX##_Vector_init(&v, initial, 9) == ERR_NONE);                        \
        assert(PREFIX##_Vector_len(v) == 9);                                             \
        for (int i = 0; i < 9; i++) {                                                    \
            assert(PREFIX##_Vector_getAt(v, i) == initial[i]);                           \
        }                                                                                \
        PREFIX##_Vector_free(v);                                                         \
    }

TEST_VECTOR_GROWTH(V15)
TEST_VECTOR_GROWTH(VLow)
#undef TEST_VECTOR_GROWTH

static void test_vector_methods(void) {
    int arr[] = {1, 2, 2, 4};
    V_Vector *v = NULL, *other = NULL, *copy = NULL;
    assert(V_Vector_init(&v, arr, 4) == ERR_NONE);
    int out = -1;
    assert(V_Vector_get(v, -1, &out) == ERR_NONE && out == 4);
    assert(V_Vector_set(v, -1, 5) == ERR_NONE);
    assert(V_Vector_getAt(v, 3) == 5);
    assert(V_Vector_find(v, 2) == 1);
    assert(V_Vector_contains(v, 2));
    assert(V_Vector_count(v, 2) == 2);
    assert(V_Vector_swap(v, 0, -1) == ERR_NONE);
    assert(V_Vector_getAt(v, 0) == 5 && V_Vector_getAt(v, 3) == 1);
    assert(V_Vector_removeVal(v, 2, &out) == ERR_NONE && out == 2);
    assert(V_Vector_count(v, 2) == 1);

    int extras[] = {10, 11};
    assert(V_Vector_init(&other, extras, 2) == ERR_NONE);
    assert(V_Vector_extend(v, other) == ERR_NONE);
    assert(V_Vector_len(v) == 5);
    assert(V_Vector_getAt(v, 3) == 10 && V_Vector_getAt(v, 4) == 11);
    assert(V_Vector_copy(v, &copy) == ERR_NONE);
    assert(V_Vector_len(copy) == V_Vector_len(v));
    for (int i = 0; i < V_Vector_len(v); i++) {
        assert(V_Vector_getAt(copy, i) == V_Vector_getAt(v, i));
    }
    V_Vector_setAt(copy, 0, -999);
    assert(V_Vector_getAt(v, 0) != -999);
    V_Vector_free(copy);
    V_Vector_free(other);
    V_Vector_free(v);

    VNum_Vector* num = NULL;
    int numbers[] = {5, 1, 9, 2};
    assert(VNum_Vector_init(&num, numbers, 4) == ERR_NONE);
    assert(VNum_Vector_sort(num) == ERR_NONE);
    assert(VNum_Vector_getAt(num, 0) == 1);
    assert(VNum_Vector_getAt(num, 1) == 2);
    assert(VNum_Vector_getAt(num, 2) == 5);
    assert(VNum_Vector_getAt(num, 3) == 9);
    assert(VNum_Vector_find(num, 5) == 2);
    VNum_Vector_clear(num);
    assert(VNum_Vector_len(num) == 0);
    VNum_Vector_free(num);
}

/* ==================== Heap tests ==================== */

static void assert_min_heap(const HMin_Heap* heap) {
    assert(heap != NULL);
    int len = HMin_Heap_len((HMin_Heap*)heap);
    for (int i = 1; i < len; i++) {
        int parent = (i - 1) / 2;
        assert(heap->arr->data[parent] <= heap->arr->data[i]);
    }
}

static void assert_max_heap(const HMax_Heap* heap) {
    assert(heap != NULL);
    int len = HMax_Heap_len((HMax_Heap*)heap);
    for (int i = 1; i < len; i++) {
        int parent = (i - 1) / 2;
        assert(heap->arr->data[parent] >= heap->arr->data[i]);
    }
}

static int qsort_int_compare(const void* lhs, const void* rhs) {
    int a = *(const int*)lhs;
    int b = *(const int*)rhs;
    return (a > b) - (a < b);
}

static int heap_reference_extreme(const int values[], int len, int is_min) {
    assert(values != NULL);
    assert(len > 0);
    int best = 0;
    for (int i = 1; i < len; i++) {
        if ((is_min && values[i] < values[best]) || (!is_min && values[i] > values[best])) {
            best = i;
        }
    }
    return best;
}

static void heap_reference_remove_at(int values[], int* len, int idx) {
    assert(values != NULL && len != NULL);
    assert(idx >= 0 && idx < *len);
    (*len)--;
    if (idx != *len) {
        values[idx] = values[*len];
    }
}

static void heap_reference_remove_value(int values[], int* len, int value) {
    assert(values != NULL && len != NULL);
    for (int i = 0; i < *len; i++) {
        if (values[i] == value) {
            heap_reference_remove_at(values, len, i);
            return;
        }
    }
    assert(0);
}

static void test_heap_init_heapify_and_empty(void) {
    int values[] = {9, 4, 7, 1, 0, 3, 2, 8, 6, 5};
    HMin_Heap* min_heap = NULL;
    HMax_Heap* max_heap = NULL;
    assert(HMin_Heap_init(&min_heap, values, 10) == ERR_NONE);
    assert(HMax_Heap_init(&max_heap, values, 10) == ERR_NONE);
    assert(HMin_Heap_len(min_heap) == 10);
    assert(HMax_Heap_len(max_heap) == 10);
    assert_min_heap(min_heap);
    assert_max_heap(max_heap);

    int out = 0;
    assert(HMin_Heap_peek(min_heap, &out) == ERR_NONE && out == 0);
    assert(HMax_Heap_peek(max_heap, &out) == ERR_NONE && out == 9);
    assert(HMin_Heap_find(min_heap, 7) >= 0);
    assert(HMin_Heap_find(min_heap, 100) == -1);
    assert(HMax_Heap_find(max_heap, 7) >= 0);
    assert(HMax_Heap_find(max_heap, 100) == -1);
    assert(HMin_Heap_height(min_heap) == 3);
    assert(HMax_Heap_height(max_heap) == 3);

    int min_copy[10], max_copy[10], size = -1;
    assert(HMin_Heap_toArray(min_heap, min_copy, &size) == ERR_NONE && size == 10);
    for (int i = 0; i < size; i++) assert(min_copy[i] == min_heap->arr->data[i]);
    assert(HMax_Heap_toArray(max_heap, max_copy, &size) == ERR_NONE && size == 10);
    for (int i = 0; i < size; i++) assert(max_copy[i] == max_heap->arr->data[i]);

    /* heapify must restore order after the backing array is deliberately disturbed. */
    min_heap->arr->data[0] = INT_MAX;
    max_heap->arr->data[0] = INT_MIN;
    HMin_Heap_heapify(min_heap);
    HMax_Heap_heapify(max_heap);
    assert_min_heap(min_heap);
    assert_max_heap(max_heap);
    assert(HMin_Heap_peek(min_heap, &out) == ERR_NONE && out == 1);
    assert(HMax_Heap_peek(max_heap, &out) == ERR_NONE && out == 8);

    HMin_Heap_free(min_heap);
    HMax_Heap_free(max_heap);

    min_heap = NULL;
    max_heap = NULL;
    assert(HMin_Heap_init(&min_heap, NULL, 0) == ERR_NONE);
    assert(HMax_Heap_init(&max_heap, NULL, 0) == ERR_NONE);
    assert(HMin_Heap_len(min_heap) == 0 && HMin_Heap_height(min_heap) == -1);
    assert(HMax_Heap_len(max_heap) == 0 && HMax_Heap_height(max_heap) == -1);
    assert(HMin_Heap_peek(min_heap, &out) != ERR_NONE);
    assert(HMax_Heap_peek(max_heap, &out) != ERR_NONE);
    assert(HMin_Heap_pop(min_heap, &out) != ERR_NONE);
    assert(HMax_Heap_pop(max_heap, &out) != ERR_NONE);
    assert(HMin_Heap_replace(min_heap, 3) != ERR_NONE);
    assert(HMax_Heap_replace(max_heap, 3) != ERR_NONE);
    assert(HMin_Heap_removeAt(min_heap, 0, &out) != ERR_NONE);
    assert(HMax_Heap_removeAt(max_heap, 0, &out) != ERR_NONE);
    HMin_Heap_clear(min_heap);
    HMax_Heap_clear(max_heap);
    assert(HMin_Heap_len(min_heap) == 0 && HMax_Heap_len(max_heap) == 0);
    HMin_Heap_free(min_heap);
    HMax_Heap_free(max_heap);
}

static void test_heap_push_pop_min(void) {
    const int values[] = {5, 1, 9, 1, -2, 8, 0, INT_MIN, INT_MAX, 4, 4, -2};
    HMin_Heap* heap = NULL;
    assert(HMin_Heap_init(&heap, NULL, 0) == ERR_NONE);
    for (size_t i = 0; i < sizeof(values) / sizeof(values[0]); i++) {
        assert(HMin_Heap_push(heap, values[i]) == ERR_NONE);
        assert_min_heap(heap);
    }
    assert(HMin_Heap_len(heap) == (int)(sizeof(values) / sizeof(values[0])));
    for (size_t i = 0; i < sizeof(values) / sizeof(values[0]); i++) {
        int out = 0;
        assert(HMin_Heap_peek(heap, &out) == ERR_NONE);
        assert(HMin_Heap_pop(heap, &out) == ERR_NONE);
        if (i == 0) assert(out == INT_MIN);
        if (i == 1) assert(out == -2);
        assert_min_heap(heap);
    }
    assert(HMin_Heap_len(heap) == 0);
    assert(HMin_Heap_pop(heap, NULL) != ERR_NONE);
    HMin_Heap_free(heap);
}

static void test_heap_push_pop_max(void) {
    const int values[] = {5, 1, 9, 1, -2, 8, 0, INT_MIN, INT_MAX, 4, 4, -2};
    HMax_Heap* heap = NULL;
    assert(HMax_Heap_init(&heap, NULL, 0) == ERR_NONE);
    for (size_t i = 0; i < sizeof(values) / sizeof(values[0]); i++) {
        assert(HMax_Heap_push(heap, values[i]) == ERR_NONE);
        assert_max_heap(heap);
    }
    assert(HMax_Heap_len(heap) == (int)(sizeof(values) / sizeof(values[0])));
    for (size_t i = 0; i < sizeof(values) / sizeof(values[0]); i++) {
        int out = 0;
        assert(HMax_Heap_peek(heap, &out) == ERR_NONE);
        assert(HMax_Heap_pop(heap, &out) == ERR_NONE);
        if (i == 0) assert(out == INT_MAX);
        if (i == 1) assert(out == 9);
        assert_max_heap(heap);
    }
    assert(HMax_Heap_len(heap) == 0);
    assert(HMax_Heap_pop(heap, NULL) != ERR_NONE);
    HMax_Heap_free(heap);
}

static void test_heap_replace_set_get_remove(void) {
    int values[] = {1, 3, 2, 7, 6, 5, 4};
    HMin_Heap* min_heap = NULL;
    HMax_Heap* max_heap = NULL;
    int out = 0;

    assert(HMin_Heap_init(&min_heap, values, 7) == ERR_NONE);
    assert(HMin_Heap_get(min_heap, 0, &out) == ERR_NONE && out == 1);
    assert(HMin_Heap_set(min_heap, 6, -10) == ERR_NONE);
    assert_min_heap(min_heap);
    assert(HMin_Heap_peek(min_heap, &out) == ERR_NONE && out == -10);
    assert(HMin_Heap_set(min_heap, 0, 100) == ERR_NONE);
    assert_min_heap(min_heap);
    assert(HMin_Heap_replace(min_heap, -20) == ERR_NONE);
    assert(HMin_Heap_peek(min_heap, &out) == ERR_NONE && out == -20);
    assert_min_heap(min_heap);

    int last_index = HMin_Heap_len(min_heap) - 1;
    assert(HMin_Heap_get(min_heap, last_index, &out) == ERR_NONE);
    int expected_removed = out;
    assert(HMin_Heap_removeAt(min_heap, last_index, &out) == ERR_NONE);
    assert(out == expected_removed);
    assert_min_heap(min_heap);
    assert(HMin_Heap_removeAt(min_heap, 1, &out) == ERR_NONE);
    assert_min_heap(min_heap);
    assert(HMin_Heap_removeAt(min_heap, 0, &out) == ERR_NONE);
    assert_min_heap(min_heap);
    assert(HMin_Heap_removeAt(min_heap, -1, &out) != ERR_NONE);
    assert(HMin_Heap_removeAt(min_heap, HMin_Heap_len(min_heap), &out) != ERR_NONE);
    HMin_Heap_free(min_heap);

    assert(HMax_Heap_init(&max_heap, values, 7) == ERR_NONE);
    assert(HMax_Heap_get(max_heap, 0, &out) == ERR_NONE && out == 7);
    assert(HMax_Heap_set(max_heap, 6, 100) == ERR_NONE);
    assert_max_heap(max_heap);
    assert(HMax_Heap_peek(max_heap, &out) == ERR_NONE && out == 100);
    assert(HMax_Heap_set(max_heap, 0, -100) == ERR_NONE);
    assert_max_heap(max_heap);
    assert(HMax_Heap_replace(max_heap, 200) == ERR_NONE);
    assert(HMax_Heap_peek(max_heap, &out) == ERR_NONE && out == 200);
    assert_max_heap(max_heap);

    last_index = HMax_Heap_len(max_heap) - 1;
    assert(HMax_Heap_get(max_heap, last_index, &out) == ERR_NONE);
    expected_removed = out;
    assert(HMax_Heap_removeAt(max_heap, last_index, &out) == ERR_NONE);
    assert(out == expected_removed);
    assert_max_heap(max_heap);
    assert(HMax_Heap_removeAt(max_heap, 1, &out) == ERR_NONE);
    assert_max_heap(max_heap);
    assert(HMax_Heap_removeAt(max_heap, 0, &out) == ERR_NONE);
    assert_max_heap(max_heap);
    assert(HMax_Heap_removeAt(max_heap, -1, &out) != ERR_NONE);
    HMax_Heap_free(max_heap);
}

static void test_heap_bounds_clear_and_singleton(void) {
    int values[] = {4, 1, 3};
    int output[4] = {0};
    int out = 0;
    int size = -1;

    HMin_Heap* min_heap = NULL;
    assert(HMin_Heap_init(&min_heap, values, 3) == ERR_NONE);
    assert(HMin_Heap_get(min_heap, -1, &out) != ERR_NONE);
    assert(HMin_Heap_get(min_heap, HMin_Heap_len(min_heap), &out) != ERR_NONE);
    assert(HMin_Heap_set(min_heap, -1, 99) != ERR_NONE);
    assert(HMin_Heap_set(min_heap, HMin_Heap_len(min_heap), 99) != ERR_NONE);
    assert(HMin_Heap_toArray(min_heap, NULL, &size) != ERR_NONE);
    assert(HMin_Heap_toArray(min_heap, output, NULL) != ERR_NONE);
    assert(HMin_Heap_toArray(NULL, output, &size) != ERR_NONE);

    HMin_Heap_clear(min_heap);
    assert(HMin_Heap_len(min_heap) == 0);
    assert(HMin_Heap_height(min_heap) == -1);
    assert(HMin_Heap_push(min_heap, 42) == ERR_NONE);
    assert(HMin_Heap_len(min_heap) == 1);
    assert(HMin_Heap_height(min_heap) == 0);
    assert(HMin_Heap_peek(min_heap, &out) == ERR_NONE && out == 42);
    assert(HMin_Heap_pop(min_heap, &out) == ERR_NONE && out == 42);
    assert(HMin_Heap_len(min_heap) == 0);
    HMin_Heap_clear(NULL);
    HMin_Heap_free(min_heap);

    HMax_Heap* max_heap = NULL;
    assert(HMax_Heap_init(&max_heap, values, 3) == ERR_NONE);
    assert(HMax_Heap_get(max_heap, -1, &out) != ERR_NONE);
    assert(HMax_Heap_get(max_heap, HMax_Heap_len(max_heap), &out) != ERR_NONE);
    assert(HMax_Heap_set(max_heap, -1, -99) != ERR_NONE);
    assert(HMax_Heap_set(max_heap, HMax_Heap_len(max_heap), -99) != ERR_NONE);
    HMax_Heap_clear(max_heap);
    assert(HMax_Heap_len(max_heap) == 0);
    assert(HMax_Heap_height(max_heap) == -1);
    assert(HMax_Heap_push(max_heap, -42) == ERR_NONE);
    assert(HMax_Heap_height(max_heap) == 0);
    assert(HMax_Heap_peek(max_heap, &out) == ERR_NONE && out == -42);
    assert(HMax_Heap_pop(max_heap, &out) == ERR_NONE && out == -42);
    HMax_Heap_free(max_heap);

    assert(HMin_Heap_push(NULL, 1) != ERR_NONE);
    assert(HMin_Heap_pop(NULL, &out) != ERR_NONE);
    assert(HMin_Heap_peek(NULL, &out) != ERR_NONE);
    assert(HMin_Heap_replace(NULL, 1) != ERR_NONE);
    assert(HMin_Heap_get(NULL, 0, &out) != ERR_NONE);
    assert(HMin_Heap_set(NULL, 0, 1) != ERR_NONE);
    assert(HMin_Heap_removeAt(NULL, 0, &out) != ERR_NONE);
    assert(HMin_Heap_merge(NULL, NULL) != ERR_NONE);
}

static void test_heap_remove_last_after_shrink(void) {
    int values[] = {9, 8, 7, 6, 5, 4, 3, 2, 1};
    int out = 0;

    HMin_Heap* min_heap = NULL;
    assert(HMin_Heap_init(&min_heap, values, 9) == ERR_NONE);
    assert(min_heap->arr->size > HMin_Heap_len(min_heap));
    int last_index = HMin_Heap_len(min_heap) - 1;
    assert(HMin_Heap_removeAt(min_heap, last_index, &out) == ERR_NONE);
    assert(HMin_Heap_len(min_heap) == 8);
    assert_min_heap(min_heap);
    HMin_Heap_free(min_heap);

    HMax_Heap* max_heap = NULL;
    assert(HMax_Heap_init(&max_heap, values, 9) == ERR_NONE);
    assert(max_heap->arr->size > HMax_Heap_len(max_heap));
    last_index = HMax_Heap_len(max_heap) - 1;
    assert(HMax_Heap_removeAt(max_heap, last_index, &out) == ERR_NONE);
    assert(HMax_Heap_len(max_heap) == 8);
    assert_max_heap(max_heap);
    HMax_Heap_free(max_heap);
}

static void test_heap_merge_and_sort(void) {
    int a[] = {8, 2, 6, 4};
    int b[] = {7, 1, 5, 3};
    HMin_Heap* min_a = NULL;
    HMin_Heap* min_b = NULL;
    HMax_Heap* max_a = NULL;
    HMax_Heap* max_b = NULL;
    assert(HMin_Heap_init(&min_a, a, 4) == ERR_NONE);
    assert(HMin_Heap_init(&min_b, b, 4) == ERR_NONE);
    assert(HMin_Heap_merge(min_a, min_a) != ERR_NONE);
    assert(HMin_Heap_merge(min_a, min_b) == ERR_NONE);
    assert(HMin_Heap_len(min_a) == 8 && HMin_Heap_len(min_b) == 4);
    assert_min_heap(min_a);
    assert_min_heap(min_b);
    for (int expected = 1; expected <= 8; expected++) {
        int out = 0;
        assert(HMin_Heap_pop(min_a, &out) == ERR_NONE && out == expected);
    }
    HMin_Heap_free(min_a);
    HMin_Heap_free(min_b);

    assert(HMax_Heap_init(&max_a, a, 4) == ERR_NONE);
    assert(HMax_Heap_init(&max_b, b, 4) == ERR_NONE);
    assert(HMax_Heap_merge(max_a, max_b) == ERR_NONE);
    assert(HMax_Heap_len(max_a) == 8 && HMax_Heap_len(max_b) == 4);
    assert_max_heap(max_a);
    for (int expected = 8; expected >= 1; expected--) {
        int out = 0;
        assert(HMax_Heap_pop(max_a, &out) == ERR_NONE && out == expected);
    }
    HMax_Heap_free(max_a);
    HMax_Heap_free(max_b);

    int min_sort[] = {5, -1, 4, 4, 0, INT_MAX, INT_MIN};
    int max_sort[] = {5, -1, 4, 4, 0, INT_MAX, INT_MIN};
    assert(HMin_Heap_sort(min_sort, 7) == ERR_NONE);
    assert(HMax_Heap_sort(max_sort, 7) == ERR_NONE);
    for (int i = 1; i < 7; i++) {
        assert(min_sort[i - 1] <= min_sort[i]);
        assert(max_sort[i - 1] >= max_sort[i]);
    }
    assert(HMin_Heap_sort(NULL, 0) == ERR_NONE);
    assert(HMax_Heap_sort(NULL, 0) == ERR_NONE);
}

static void test_heap_custom_comparator(void) {
    int values[] = {1, 9, 3, 7, 5};
    HReverseMin_Heap* reverse_min = NULL;
    HReverseMax_Heap* reverse_max = NULL;
    int out = 0;

    /* A reversed comparator makes a Min-Heap behave like a natural Max-Heap. */
    assert(HReverseMin_Heap_init(&reverse_min, values, 5) == ERR_NONE);
    assert(HReverseMin_Heap_peek(reverse_min, &out) == ERR_NONE && out == 9);
    assert(HReverseMin_Heap_push(reverse_min, 11) == ERR_NONE);
    assert(HReverseMin_Heap_peek(reverse_min, &out) == ERR_NONE && out == 11);
    assert(HReverseMin_Heap_pop(reverse_min, &out) == ERR_NONE && out == 11);
    assert(HReverseMin_Heap_peek(reverse_min, &out) == ERR_NONE && out == 9);
    HReverseMin_Heap_free(reverse_min);

    /* A reversed comparator makes a Max-Heap behave like a natural Min-Heap. */
    assert(HReverseMax_Heap_init(&reverse_max, values, 5) == ERR_NONE);
    assert(HReverseMax_Heap_peek(reverse_max, &out) == ERR_NONE && out == 1);
    assert(HReverseMax_Heap_push(reverse_max, -2) == ERR_NONE);
    assert(HReverseMax_Heap_peek(reverse_max, &out) == ERR_NONE && out == -2);
    assert(HReverseMax_Heap_pop(reverse_max, &out) == ERR_NONE && out == -2);
    assert(HReverseMax_Heap_peek(reverse_max, &out) == ERR_NONE && out == 1);
    HReverseMax_Heap_free(reverse_max);
}

static void test_heap_allocation_failures(void) {
    int reached_success = 0;
    for (long k = 0; k < 5; k++) {
        HMin_Heap* heap = NULL;
        fail_after = k;
        Error err = HMin_Heap_init(&heap, NULL, 0);
        fail_after = -1;
        if (err == ERR_NONE) {
            assert(heap != NULL && HMin_Heap_len(heap) == 0);
            HMin_Heap_free(heap);
            reached_success = 1;
            break;
        }
        assert(err != ERR_NONE);
        assert(heap == NULL);
    }
    assert(reached_success);

    HMin_Heap* heap = NULL;
    assert(HMin_Heap_init(&heap, NULL, 0) == ERR_NONE);
    for (int i = 0; i < 8; i++) assert(HMin_Heap_push(heap, i) == ERR_NONE);
    fail_after = 0;
    Error err = HMin_Heap_push(heap, -1);
    fail_after = -1;
    assert(err != ERR_NONE);
    assert(HMin_Heap_len(heap) == 8);
    assert_min_heap(heap);
    assert(HMin_Heap_push(heap, -1) == ERR_NONE);
    assert_min_heap(heap);
    HMin_Heap_free(heap);

    HMin_Heap* destination = NULL;
    HMin_Heap* source = NULL;
    assert(HMin_Heap_init(&destination, NULL, 0) == ERR_NONE);
    assert(HMin_Heap_init(&source, NULL, 0) == ERR_NONE);
    for (int i = 0; i < 8; i++) assert(HMin_Heap_push(destination, i) == ERR_NONE);
    assert(HMin_Heap_push(source, -1) == ERR_NONE);
    fail_after = 0;
    err = HMin_Heap_merge(destination, source);
    fail_after = -1;
    assert(err != ERR_NONE);
    assert(HMin_Heap_len(destination) == 8);
    assert(HMin_Heap_len(source) == 1);
    assert_min_heap(destination);
    assert_min_heap(source);
    HMin_Heap_free(destination);
    HMin_Heap_free(source);

    int sort_input[] = {3, 1, 2};
    int reached_sort_success = 0;
    for (long k = 0; k < 5; k++) {
        int input[] = {3, 1, 2};
        fail_after = k;
        err = HMin_Heap_sort(input, 3);
        fail_after = -1;
        if (err == ERR_NONE) {
            assert(input[0] == 1 && input[1] == 2 && input[2] == 3);
            reached_sort_success = 1;
            break;
        }
        assert(err != ERR_NONE);
        assert(input[0] == sort_input[0] && input[1] == sort_input[1] && input[2] == sort_input[2]);
    }
    assert(reached_sort_success);
}

static unsigned int heap_rng_state = 0x6d2b79f5u;

static unsigned int heap_random(void) {
    heap_rng_state = heap_rng_state * 1664525u + 1013904223u;
    return heap_rng_state;
}

#define DEFINE_HEAP_FUZZ_TEST(PREFIX, IS_MIN)                                                     \
    static void test_##PREFIX##_fuzz(void) {                                                      \
        PREFIX##_Heap* heap = NULL;                                                               \
        int reference[2048];                                                                      \
        int reference_len = 0;                                                                    \
        assert(PREFIX##_Heap_init(&heap, NULL, 0) == ERR_NONE);                                   \
        for (int step = 0; step < 5000; step++) {                                                 \
            unsigned int op = heap_random() % 6u;                                                 \
            int value = (int)(heap_random() % 2001u) - 1000;                                      \
            if (op <= 1u || reference_len == 0) {                                                 \
                assert(reference_len < 2048);                                                     \
                assert(PREFIX##_Heap_push(heap, value) == ERR_NONE);                              \
                reference[reference_len++] = value;                                               \
            } else if (op == 2u) {                                                                \
                int index = heap_reference_extreme(reference, reference_len, IS_MIN);             \
                int expected = reference[index], out = 0;                                         \
                assert(PREFIX##_Heap_pop(heap, &out) == ERR_NONE && out == expected);             \
                heap_reference_remove_at(reference, &reference_len, index);                       \
            } else if (op == 3u) {                                                                \
                int index = heap_reference_extreme(reference, reference_len, IS_MIN);             \
                int old_root = reference[index];                                                  \
                assert(PREFIX##_Heap_replace(heap, value) == ERR_NONE);                           \
                heap_reference_remove_at(reference, &reference_len, index);                       \
                reference[reference_len++] = value;                                               \
                (void)old_root;                                                                   \
            } else {                                                                              \
                int index = (int)(heap_random() % (unsigned int)reference_len);                   \
                int expected = 0, out = 0;                                                        \
                assert(PREFIX##_Heap_get(heap, index, &expected) == ERR_NONE);                    \
                assert(PREFIX##_Heap_removeAt(heap, index, &out) == ERR_NONE && out == expected); \
                heap_reference_remove_value(reference, &reference_len, expected);                 \
            }                                                                                     \
            assert(PREFIX##_Heap_len(heap) == reference_len);                                     \
            if (IS_MIN)                                                                           \
                assert_min_heap((HMin_Heap*)heap);                                                \
            else                                                                                  \
                assert_max_heap((HMax_Heap*)heap);                                                \
        }                                                                                         \
        qsort(reference, (size_t)reference_len, sizeof(reference[0]), qsort_int_compare);         \
        for (int i = 0; i < reference_len; i++) {                                                 \
            int out = 0;                                                                          \
            assert(PREFIX##_Heap_pop(heap, &out) == ERR_NONE);                                    \
            int expected = IS_MIN ? reference[i] : reference[reference_len - 1 - i];              \
            assert(out == expected);                                                              \
        }                                                                                         \
        assert(PREFIX##_Heap_len(heap) == 0);                                                     \
        PREFIX##_Heap_free(heap);                                                                 \
    }

DEFINE_HEAP_FUZZ_TEST(HMin, 1)
DEFINE_HEAP_FUZZ_TEST(HMax, 0)
#undef DEFINE_HEAP_FUZZ_TEST

/* All generated builder macros have now been expanded; restore allocators for test code. */
#undef malloc
#undef realloc

int main(void) {
    /* Allocation-failure and rollback tests. */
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

    /* Runtime regression tests. */
    test_sll_delete();
    test_queue_overflow();
    test_matrix_init();
    test_graph_min_weight();
    test_undirected_graph();
    test_neighbors_and_string_keys();

    /* Graph fuzz tests. */
    run_DM_DL();
    run_UM_UL();

    /* Singly, doubly, and circular list fuzz tests. */
    test_ListTestS();
    test_ListTestD();
    test_ListTestSC();
    test_ListTestDC();
    test_DoublyTestD();
    test_DoublyTestDC();

    /* Min-heap and max-heap tests. */
    test_heap_init_heapify_and_empty();
    test_heap_push_pop_min();
    test_heap_push_pop_max();
    test_heap_replace_set_get_remove();
    test_heap_bounds_clear_and_singleton();
    test_heap_remove_last_after_shrink();
    test_heap_merge_and_sort();
    test_heap_custom_comparator();
    test_heap_allocation_failures();
    test_HMin_fuzz();
    test_HMax_fuzz();

    /* Stack, queue, and vector tests. */
    test_QA();
    test_QL();
    test_QD();
    test_SA();
    test_SL();
    test_vector();
    test_vector_growth_V15();
    test_vector_growth_VLow();
    test_vector_methods();

    puts("All generic_dsa regression tests passed.");
    return 0;
}
