// Min Max Heap

#include <limits.h>
#include <stdio.h>
#include <stdlib.h>

#define NeedHeap
#define NeedVector

#include "../generic_dsa.c"

// Logic

#if defined(NeedHeap) && !defined(HeapBuilder)

    /**
        Min Max Heap implementation.
        NAME: Name of the heap type.
        TYPE: Type of the elements.
        IMP: 0 for Min and 1 for Max.
    */
    #define HeapBuilder(NAME, TYPE, IMP, CMP_FUNC) Heap(NAME, TYPE, IMP, CMP_FUNC)

    #pragma region Heap

    #define Heap(NAME, TYPE, IMP, CMP_FUNC)                                                                            \
        VectorBuilder(NAME, TYPE, 2, CMP_FUNC)                                                                         \
                                                                                                                       \
            struct NAME##_Heap {                                                                                       \
            NAME##_Vector* arr;                                                                                        \
        } typedef NAME##_Heap;                                                                                         \
                                                                                                                       \
        static inline int NAME##_Heap__compare(TYPE a, TYPE b) {                                                       \
            int (*_cmp)(TYPE, TYPE) = (int (*)(TYPE, TYPE))(CMP_FUNC);                                                 \
            if (_cmp != NULL) return _cmp(a, b);                                                                       \
            return (a > b) - (a < b);                                                                                  \
        }                                                                                                              \
                                                                                                                       \
        static inline int NAME##_Heap__higherPriority(TYPE a, TYPE b) {                                                \
            if (IMP == 1) {                                                                                            \
                return NAME##_Heap__compare(a, b) > 0;                                                                 \
            }                                                                                                          \
            return NAME##_Heap__compare(a, b) < 0;                                                                     \
        }                                                                                                              \
                                                                                                                       \
        static inline void NAME##_Heap__shiftUp(NAME##_Heap* self, int idx) {                                          \
            while (idx > 0) {                                                                                          \
                int parent = (idx - 1) / 2;                                                                            \
                if (!(NAME##_Heap__higherPriority(                                                                     \
                        NAME##_Vector_getAt(self->arr, idx), NAME##_Vector_getAt(self->arr, parent)))) {               \
                    break;                                                                                             \
                }                                                                                                      \
                NAME##_Vector_swap(self->arr, idx, parent);                                                            \
                idx = parent;                                                                                          \
            }                                                                                                          \
        }                                                                                                              \
                                                                                                                       \
        static inline void NAME##_Heap__shiftDown(NAME##_Heap* self, int idx) {                                        \
            int len = NAME##_Vector_len(self->arr);                                                                    \
            while (idx < len / 2) {                                                                                    \
                int left = 2 * idx + 1;                                                                                \
                int right = 2 * idx + 2;                                                                               \
                int best = idx;                                                                                        \
                if (left < len && NAME##_Heap__higherPriority(                                                         \
                                      NAME##_Vector_getAt(self->arr, left), NAME##_Vector_getAt(self->arr, best))) {   \
                    best = left;                                                                                       \
                }                                                                                                      \
                if (right < len && NAME##_Heap__higherPriority(                                                        \
                                       NAME##_Vector_getAt(self->arr, right), NAME##_Vector_getAt(self->arr, best))) { \
                    best = right;                                                                                      \
                }                                                                                                      \
                if (best == idx) {                                                                                     \
                    break;                                                                                             \
                }                                                                                                      \
                NAME##_Vector_swap(self->arr, idx, best);                                                              \
                idx = best;                                                                                            \
            }                                                                                                          \
        }                                                                                                              \
                                                                                                                       \
        static inline void NAME##_Heap_heapify(NAME##_Heap* self) {                                                    \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            int i = NAME##_Vector_len(self->arr) / 2 - 1;                                                              \
            for (; i >= 0; i--) {                                                                                      \
                NAME##_Heap__shiftDown(self, i);                                                                       \
            }                                                                                                          \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_init(NAME##_Heap** out_self, TYPE arr[], int size) {                           \
            if (out_self == NULL) {                                                                                    \
                LOG_ERROR("%s: out_self is NULL", __func__);                                                           \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            NAME##_Heap* self = (NAME##_Heap*)malloc(sizeof(NAME##_Heap));                                             \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: allocation failed", __func__);                                                          \
                return ERR_ALLOC_FAILED;                                                                               \
            }                                                                                                          \
            TRY_GO(NAME##_Vector_init(&self->arr, arr, size));                                                         \
            NAME##_Heap_heapify(self);                                                                                 \
            LOG_INFO("%s: created impl=%s", __func__, #IMP);                                                           \
            *out_self = self;                                                                                          \
            return err;                                                                                                \
        cleanup:                                                                                                       \
            LOG_DEBUG("%s: rolled back, wrapper freed (err=%d)", __func__, err);                                       \
            free(self);                                                                                                \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        static inline void NAME##_Heap_free(NAME##_Heap* self) {                                                       \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            LOG_INFO("%s: freed", __func__);                                                                           \
            NAME##_Vector_free(self->arr);                                                                             \
            free(self);                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        static inline void NAME##_Heap_clear(NAME##_Heap* self) {                                                      \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            LOG_INFO("%s: cleared", __func__);                                                                         \
            NAME##_Vector_clear(self->arr);                                                                            \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_push(NAME##_Heap* self, TYPE value) {                                          \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int len = NAME##_Vector_len(self->arr);                                                                    \
            TRY(NAME##_Vector_append(self->arr, value));                                                               \
            NAME##_Heap__shiftUp(self, len);                                                                           \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_pop(NAME##_Heap* self, TYPE* out) {                                            \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            TRY(NAME##_Vector_swapRemove(self->arr, 0, out));                                                          \
            NAME##_Heap__shiftDown(self, 0);                                                                           \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_peek(NAME##_Heap* self, TYPE* out) {                                           \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            TRY(NAME##_Vector_get(self->arr, 0, out));                                                                 \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_replace(NAME##_Heap* self, TYPE value) {                                       \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            TRY(NAME##_Vector_set(self->arr, 0, value));                                                               \
            NAME##_Heap__shiftDown(self, 0);                                                                           \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_merge(NAME##_Heap* self, NAME##_Heap* other) {                                 \
            if (self == NULL || other == NULL || self == other) {                                                      \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            int len = NAME##_Vector_len(self->arr);                                                                    \
            TRY_GO(NAME##_Vector_extend(self->arr, other->arr));                                                       \
            NAME##_Heap_heapify(self);                                                                                 \
            return err;                                                                                                \
        cleanup:                                                                                                       \
            while (len < NAME##_Vector_len(self->arr)) {                                                               \
                NAME##_Vector_pop(self->arr, -1, NULL);                                                                \
            }                                                                                                          \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        static inline int NAME##_Heap_find(NAME##_Heap* self, TYPE value) {                                            \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return -1;                                                                                             \
            }                                                                                                          \
            return NAME##_Vector_find(self->arr, value);                                                               \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_get(NAME##_Heap* self, int idx, TYPE* out) {                                   \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            return NAME##_Vector_get(self->arr, idx, out);                                                             \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_set(NAME##_Heap* self, int idx, TYPE value) {                                  \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            TRY(NAME##_Vector_set(self->arr, idx, value));                                                             \
            NAME##_Heap__shiftUp(self, idx);                                                                           \
            NAME##_Heap__shiftDown(self, idx);                                                                         \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_removeAt(NAME##_Heap* self, int idx, TYPE* out) {                              \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            TRY(NAME##_Vector_swapRemove(self->arr, idx, out));                                                        \
            NAME##_Heap__shiftUp(self, idx);                                                                           \
            NAME##_Heap__shiftDown(self, idx);                                                                         \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        static inline int NAME##_Heap_len(NAME##_Heap* self) {                                                         \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return 0;                                                                                              \
            }                                                                                                          \
            return NAME##_Vector_len(self->arr);                                                                       \
        }                                                                                                              \
                                                                                                                       \
        static inline int NAME##_Heap_height(NAME##_Heap* self) {                                                      \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return -1;                                                                                             \
            }                                                                                                          \
            int len = NAME##_Vector_len(self->arr);                                                                    \
            int height = -1;                                                                                           \
            while (len) {                                                                                              \
                height++;                                                                                              \
                len /= 2;                                                                                              \
            }                                                                                                          \
            return height;                                                                                             \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_toArray(NAME##_Heap* self, TYPE arr[], int* size) {                            \
            if (self == NULL || arr == NULL || size == NULL) {                                                         \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            *size = NAME##_Vector_len(self->arr);                                                                      \
            for (int i = 0; i < *size; i++) {                                                                          \
                arr[i] = NAME##_Vector_getAt(self->arr, i);                                                            \
            }                                                                                                          \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        static inline Error NAME##_Heap_sort(TYPE arr[], int size) {                                                   \
            NAME##_Heap* h = NULL;                                                                                     \
            TRY(NAME##_Heap_init(&h, arr, size));                                                                      \
            for (int i = 0; i < size; i++) {                                                                           \
                TYPE val;                                                                                              \
                TRY(NAME##_Heap_pop(h, &val));                                                                         \
                arr[i] = val;                                                                                          \
            }                                                                                                          \
            NAME##_Heap_free(h);                                                                                       \
            return ERR_NONE;                                                                                           \
        }

    #pragma endregion

#endif

// Main

HeapBuilder(heap, int, 1, NULL);

int main() {
    printf("Hello, World!\n");

    int buff[50];
    int size = 0;

    heap_Heap* h = NULL;
    heap_Heap_init(&h, NULL, 0);
    heap_Heap_push(h, 5);
    heap_Heap_push(h, 3);
    heap_Heap_push(h, 8);
    heap_Heap_push(h, 1);
    heap_Heap_toArray(h, buff, &size);
    for (int i = 0; i < size; i++) {
        printf("%d ", buff[i]);
    }

    return 0;
}
