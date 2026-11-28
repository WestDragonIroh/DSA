#define NeedGraph
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>

#include "../generic_dsa.c"
LLBuilder(TestD, int, D) LLBuilder(TestDC, int, DC)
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
    TEST_DOUBLY(TestD, TestD_DLLNode, 0) TEST_DOUBLY(TestDC, TestDC_DCLLNode, 1) int main(void) {
    test_TestD();
    test_TestDC();
    puts("doubly-link invariants ok");
}
