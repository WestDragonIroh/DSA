#define NeedGraph
#define NeedTree
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>

#include "../generic_dsa.c"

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

LLBuilder(TestS, int, S) LLBuilder(TestD, int, D) LLBuilder(TestSC, int, SC) LLBuilder(TestDC, int, DC)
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

    TEST_LIST(TestS, TestS_SLLNode, 0, 0) TEST_LIST(TestD, TestD_DLLNode, 0, 1) TEST_LIST(TestSC, TestSC_SCLLNode, 1, 0)
        TEST_LIST(TestDC, TestDC_DCLLNode, 1, 1)

            int main(void) {
    test_TestS();
    test_TestD();
    test_TestSC();
    test_TestDC();
    puts("list fuzz ok");
}
