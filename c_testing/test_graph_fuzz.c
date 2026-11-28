#define NeedGraph
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>

#include "../generic_dsa.c"
static int cmp_int(int a, int b) { return (a > b) - (a < b); }
GraphBuilder(DM, int, 1, Matrix, cmp_int) GraphBuilder(DL, int, 1, List, cmp_int)
    GraphBuilder(UM, int, 0, Matrix, cmp_int) GraphBuilder(UL, int, 0, List, cmp_int)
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
                    assert(e1 == ERR_INVALID_ARGUMENT && e2 == ERR_INVALID_ARGUMENT);               \
                }                                                                                   \
            } else if (op == 3) {                                                                   \
                Error e1 = MP##_Graph_removeEdge(gm, a, b), e2 = LP##_Graph_removeEdge(gl, a, b);   \
                if (alive[a] && alive[b]) {                                                         \
                    assert(e1 == ERR_NONE && e2 == ERR_NONE);                                       \
                    w[a][b] = INT_MAX;                                                              \
                    if (!DIRECTED) w[b][a] = INT_MAX;                                               \
                } else {                                                                            \
                    assert(e1 == ERR_INVALID_ARGUMENT && e2 == ERR_INVALID_ARGUMENT);               \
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

        RUN_GRAPH_TEST(DM, DL, 1) RUN_GRAPH_TEST(UM, UL, 0) int main(void) {
    run_DM_DL();
    run_UM_UL();
    puts("graph fuzz ok");
}
