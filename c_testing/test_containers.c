#define NeedGraph
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>

#include "../generic_dsa.c"
static int cmp_int(int a, int b) { return (a > b) - (a < b); }
StackBuilder(SA, int, Array, 8) StackBuilder(SL, int, LL, 0) QueueBuilder(QA, int, Array, 5)
    QueueBuilder(QL, int, LL, 0) QueueBuilder(QD, int, DE, 0) VectorBuilder(V, int, 0.0, cmp_int)
        VectorBuilder(V15, int, 1.5, cmp_int) VectorBuilder(VLow, int, 1.1, cmp_int) VectorBuilder(VNum, int, 0.0, 0)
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
                    assert(e == ERR_OVERFLOW);                                                                        \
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
                    assert(e == ERR_UNDERFLOW);                                                                       \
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
                    assert(PREFIX##_Queue_peekFront(q, &out) == ERR_EMPTY);                                           \
                    assert(PREFIX##_Queue_peekRear(q, &out) == ERR_EMPTY);                                            \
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
                    assert(PREFIX##_Stack_push(st, v) == ERR_OVERFLOW);                 \
                } else {                                                                \
                    assert(PREFIX##_Stack_push(st, v) == ERR_NONE);                     \
                    exp[n++] = v;                                                       \
                }                                                                       \
            } else {                                                                    \
                int out = -1;                                                           \
                if (n == 0)                                                             \
                    assert(PREFIX##_Stack_pop(st, &out) == ERR_UNDERFLOW);              \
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
                assert(PREFIX##_Stack_peek(st, &out) == ERR_EMPTY);                     \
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

int main(void) {
    test_QA();
    test_QL();
    test_QD();
    test_SA();
    test_SL();
    test_vector();
    test_vector_growth_V15();
    test_vector_growth_VLow();
    test_vector_methods();
    puts("container fuzz ok");
}
