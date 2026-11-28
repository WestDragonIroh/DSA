#include <assert.h>
#include <stdio.h>
#include <string.h>
#define NeedGraph
#include "../generic_dsa.c"

static int cmp_int(int a, int b) { return (a > b) - (a < b); }
static int cmp_str(const char* a, const char* b) { return strcmp(a, b); }
LLBuilder(TestS, int, S) LLBuilder(TestD, int, D) LLBuilder(TestSC, int, SC) LLBuilder(TestDC, int, DC)
    QueueBuilder(TestQA, int, Array, 4) GraphBuilder(TestGM, int, 1, Matrix, cmp_int)
        GraphBuilder(TestGL, int, 1, List, cmp_int) GraphBuilder(TestGUM, int, 0, Matrix, cmp_int)
            GraphBuilder(TestGUL, int, 0, List, cmp_int) GraphBuilder(TestSM, const char*, 1, Matrix, cmp_str)
                GraphBuilder(TestSL, const char*, 1, List, cmp_str)

                    static void test_sll_delete(void) {
    int a[] = {1, 2, 3};
    TestS_LL* l = NULL;
    assert(TestS_LL_init(&l, a, 3) == ERR_NONE);
    int out = 0;
    assert(TestS_LL_delete(l, 1, &out) == ERR_NONE);
    assert(out == 2);
    assert(TestS_LL_len(l) == 2);
    int head = 0, tail = 0;
    assert(TestS_LL_peekHead(l, &head) == ERR_NONE && head == 1);
    assert(TestS_LL_peekTail(l, &tail) == ERR_NONE && tail == 3);
    TestS_LL_free(l);
}

static void test_queue_overflow(void) {
    TestQA_Queue* q = NULL;
    int out;
    assert(TestQA_Queue_init(&q) == ERR_NONE);
    assert(TestQA_Queue_enqueue(q, 1) == ERR_NONE);
    assert(TestQA_Queue_enqueue(q, 2) == ERR_NONE);
    assert(TestQA_Queue_enqueue(q, 3) == ERR_NONE);
    assert(TestQA_Queue_enqueue(q, 4) == ERR_NONE);
    assert(TestQA_Queue_enqueue(q, 5) == ERR_OVERFLOW);
    assert(TestQA_Queue_dequeue(q, &out) == ERR_NONE && out == 1);
    assert(TestQA_Queue_dequeue(q, &out) == ERR_NONE && out == 2);
    assert(TestQA_Queue_dequeue(q, &out) == ERR_NONE && out == 3);
    assert(TestQA_Queue_dequeue(q, &out) == ERR_NONE && out == 4);
    assert(TestQA_Queue_dequeue(q, &out) == ERR_UNDERFLOW);
    TestQA_Queue_free(q);
}

static void test_matrix_init(void) {
    int a[] = {10, 20, 30};
    TestGM_Graph* g = NULL;
    assert(TestGM_Graph_init(&g, a, 3) == ERR_NONE);
    assert(TestGM_Graph_numNodes(g) == 3);
    assert(TestGM_Graph_numEdges(g) == 0);
    assert(TestGM_Graph_edgeWeight(g, 10, 20) == INT_MAX);
    TestGM_Graph_free(g);
}

static void test_graph_min_weight(void) {
    int a[] = {1, 2, 3};
    TestGL_Graph* g = NULL;
    assert(TestGL_Graph_init(&g, a, 3) == ERR_NONE);
    assert(TestGL_Graph_numEdges(g) == 0);
    assert(TestGL_Graph_addEdge(g, 1, 2, 9) == ERR_NONE);
    assert(TestGL_Graph_addEdge(g, 1, 2, 3) == ERR_NONE);
    assert(TestGL_Graph_edgeWeight(g, 1, 2) == 3);
    assert(TestGL_Graph_numEdges(g) == 1);
    assert(TestGL_Graph_outDegree(g, 1) == 1);
    assert(TestGL_Graph_inDegree(g, 2) == 1);
    TestGL_Graph_free(g);
}

static void test_undirected_graph(void) {
    int a[] = {1, 2, 3};
    TestGUL_Graph* g = NULL;
    assert(TestGUL_Graph_init(&g, a, 3) == ERR_NONE);
    assert(TestGUL_Graph_addEdge(g, 1, 2, 5) == ERR_NONE);
    assert(TestGUL_Graph_numEdges(g) == 1);
    assert(TestGUL_Graph_edgeWeight(g, 1, 2) == 5);
    assert(TestGUL_Graph_edgeWeight(g, 2, 1) == 5);
    assert(TestGUL_Graph_outDegree(g, 1) == 1);
    assert(TestGUL_Graph_outDegree(g, 2) == 1);
    assert(TestGUL_Graph_removeEdge(g, 1, 2) == ERR_NONE);
    assert(TestGUL_Graph_numEdges(g) == 0);
    TestGUL_Graph_free(g);
}

static void test_neighbors_and_string_keys(void) {
    const char* nodes[] = {"alpha", "beta", "gamma"};
    TestSM_Graph* gm = NULL;
    TestSL_Graph* gl = NULL;
    assert(TestSM_Graph_init(&gm, (const char**)nodes, 3) == ERR_NONE);
    assert(TestSL_Graph_init(&gl, (const char**)nodes, 3) == ERR_NONE);
    assert(TestSM_Graph_isDirected(gm) == 1 && TestSL_Graph_isDirected(gl) == 1);
    assert(TestSM_Graph_addEdge(gm, "alpha", "beta", 7) == ERR_NONE);
    assert(TestSL_Graph_addEdge(gl, "alpha", "beta", 7) == ERR_NONE);
    assert(TestSM_Graph_addEdge(gm, "alpha", "beta", 4) == ERR_NONE);
    assert(TestSL_Graph_addEdge(gl, "alpha", "beta", 4) == ERR_NONE);
    assert(TestSM_Graph_addEdge(gm, "alpha", "gamma", 2) == ERR_NONE);
    assert(TestSL_Graph_addEdge(gl, "alpha", "gamma", 2) == ERR_NONE);
    assert(TestSM_Graph_edgeWeight(gm, "alpha", "beta") == 4);
    assert(TestSL_Graph_edgeWeight(gl, "alpha", "beta") == 4);
    assert(TestSM_Graph_numEdges(gm) == 2 && TestSL_Graph_numEdges(gl) == 2);
    assert(TestSM_Graph_neighbor(gm, "alpha", 0) == 1);
    assert(TestSM_Graph_neighbor(gm, "alpha", 1) == 2);
    assert(TestSL_Graph_neighbor(gl, "alpha", 0) == 1);
    assert(TestSL_Graph_neighbor(gl, "alpha", 1) == 2);
    assert(TestSM_Graph_neighbor(gm, "alpha", 2) == -1);
    assert(TestSL_Graph_neighbor(gl, "alpha", -1) == -1);
    assert(TestSM_Graph_addEdge(gm, "alpha", "beta", INT_MAX) == ERR_INVALID_ARGUMENT);
    assert(TestSL_Graph_addEdge(gl, "alpha", "beta", INT_MAX) == ERR_INVALID_ARGUMENT);
    assert(TestSM_Graph_removeNode(gm, "beta") == ERR_NONE);
    assert(TestSL_Graph_removeNode(gl, "beta") == ERR_NONE);
    assert(TestSM_Graph_neighbor(gm, "alpha", 0) == 1);
    assert(TestSL_Graph_neighbor(gl, "alpha", 0) == 1);
    TestSM_Graph_free(gm);
    TestSL_Graph_free(gl);

    const char* duplicates[] = {"same", "same"};
    gm = NULL;
    gl = NULL;
    assert(TestSM_Graph_init(&gm, (const char**)duplicates, 2) == ERR_INVALID_ARGUMENT);
    assert(TestSL_Graph_init(&gl, (const char**)duplicates, 2) == ERR_INVALID_ARGUMENT);
    assert(gm == NULL && gl == NULL);
}

int main(void) {
    test_sll_delete();
    test_queue_overflow();
    test_matrix_init();
    test_graph_min_weight();
    test_undirected_graph();
    test_neighbors_and_string_keys();
    puts("all tests passed");
}
