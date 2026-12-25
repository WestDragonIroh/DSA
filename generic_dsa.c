// Generic C File

#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// Defining dependencies

#pragma region Dependencies

#ifndef Utilities
    #define Utilities
#endif

#ifdef NeedGraph
    #ifndef NeedVector
        #define NeedVector
    #endif
    #ifndef NeedStack
        #define NeedStack
    #endif
    #ifndef NeedQueue
        #define NeedQueue
    #endif
#endif

#ifdef NeedStack
    #ifndef NeedLL
        #define NeedLL
    #endif
#endif

#ifdef NeedQueue
    #ifndef NeedLL
        #define NeedLL
    #endif
#endif

#ifdef NeedHeap
    #ifndef NeedVector
        #define NeedVector
    #endif
#endif

#pragma endregion

// Defining Utilities

#ifdef Utilities

enum Error {
    ERR_NONE = 0,
    ERR_EMPTY,
    ERR_OVERFLOW,
    ERR_UNDERFLOW,
    ERR_ALLOC_FAILED,
    ERR_OUT_OF_BOUND,
    ERR_INVALID_ARGUMENT,
    ERR_METHOD_NOT_FOUND,
} typedef Error;

    #define TRY(expr)            \
        do {                     \
            Error _err = (expr); \
            if (_err) {          \
                return _err;     \
            }                    \
        } while (0)

    #define TRY_GO(expr)      \
        do {                  \
            err = (expr);     \
            if (err) {        \
                goto cleanup; \
            }                 \
        } while (0)

    #ifndef LOG_H
        #define LOG_H

        #ifndef LOG_LEVEL
            #define LOG_LEVEL 0
        #endif

        #define CLR_RESET "\x1b[0m"
        #define CLR_RED "\x1b[31m"
        #define CLR_GREEN "\x1b[32m"
        #define CLR_YELLOW "\x1b[33m"
        #define CLR_BLUE "\x1b[34m"
        #define CLR_MAGENTA "\x1b[35m"
        #define CLR_CYAN "\x1b[36m"

        // FATAL
        #if LOG_LEVEL >= 1
            #define LOG_FATAL(...)                                                       \
                do {                                                                     \
                    fprintf(stderr, "[" CLR_MAGENTA "FATAL" CLR_RESET "] " CLR_MAGENTA); \
                    fprintf(stderr, __VA_ARGS__);                                        \
                    fprintf(stderr, CLR_RESET "\n");                                     \
                } while (0)
        #else
            #define LOG_FATAL(...) \
                do {               \
                } while (0)
        #endif

        // ERROR
        #if LOG_LEVEL >= 2
            #define LOG_ERROR(...)                                               \
                do {                                                             \
                    fprintf(stderr, "[" CLR_RED "ERROR" CLR_RESET "] " CLR_RED); \
                    fprintf(stderr, __VA_ARGS__);                                \
                    fprintf(stderr, CLR_RESET "\n");                             \
                } while (0)
        #else
            #define LOG_ERROR(...) \
                do {               \
                } while (0)
        #endif

        // WARN
        #if LOG_LEVEL >= 3
            #define LOG_WARN(...)                                                     \
                do {                                                                  \
                    fprintf(stderr, "[" CLR_YELLOW "WARN" CLR_RESET "] " CLR_YELLOW); \
                    fprintf(stderr, __VA_ARGS__);                                     \
                    fprintf(stderr, CLR_RESET "\n");                                  \
                } while (0)
        #else
            #define LOG_WARN(...) \
                do {              \
                } while (0)
        #endif

        // INFO
        #if LOG_LEVEL >= 4
            #define LOG_INFO(...)                                                   \
                do {                                                                \
                    fprintf(stderr, "[" CLR_GREEN "INFO" CLR_RESET "] " CLR_GREEN); \
                    fprintf(stderr, __VA_ARGS__);                                   \
                    fprintf(stderr, CLR_RESET "\n");                                \
                } while (0)
        #else
            #define LOG_INFO(...) \
                do {              \
                } while (0)
        #endif

        // DEBUG
        #if LOG_LEVEL >= 5
            #define LOG_DEBUG(...)                                                 \
                do {                                                               \
                    fprintf(stderr, "[" CLR_BLUE "DEBUG" CLR_RESET "] " CLR_BLUE); \
                    fprintf(stderr, __VA_ARGS__);                                  \
                    fprintf(stderr, CLR_RESET "\n");                               \
                } while (0)
        #else
            #define LOG_DEBUG(...) \
                do {               \
                } while (0)
        #endif

        // TRACE
        #if LOG_LEVEL >= 6
            #define LOG_TRACE(...)                                                 \
                do {                                                               \
                    fprintf(stderr, "[" CLR_CYAN "TRACE" CLR_RESET "] " CLR_CYAN); \
                    fprintf(stderr, __VA_ARGS__);                                  \
                    fprintf(stderr, CLR_RESET "\n");                               \
                } while (0)
        #else
            #define LOG_TRACE(...) \
                do {               \
                } while (0)
        #endif

    #endif

#endif

// Main Macros

#pragma region MainMacros

#if defined(NeedVector) && !defined(VectorBuilder)

    /**
        Dynamic array with contiguous storage and geometric capacity growth.
        NAME: Name of the generated Vector type.
        TYPE: Type of each element.
        G_FAC: Capacity growth factor. Values below 1.2 or NaN use the default factor.
        CMP_FUNC: int f(TYPE a, TYPE b) returning negative/zero/positive.
                  Pass 0 for the default relational comparison (numeric/ordered scalar types).
        Indexing: get/set/pop/insert support negative indices; getAt/setAt are unchecked.
        Complexity: append is amortized O(1); indexed insertion/removal is O(n);
                    lookup is O(n); sort is O(n log n).
    */
    #define VectorBuilder(NAME, TYPE, G_FAC, CMP_FUNC) Vector(NAME, TYPE, G_FAC, CMP_FUNC)

    /**
        Default vector parameters.
    */
    #define VectorDefaultGrowthFactor 2.0
    #define VectorDefaultOccupancy 1
    #define VectorDefaultEmpty 0

    #define Vector(NAME, TYPE, G_FAC, CMP_FUNC)                                                                        \
        struct NAME##_Vector {                                                                                         \
            TYPE* data;                                                                                                \
            int len;                                                                                                   \
            int size;                                                                                                  \
        } typedef NAME##_Vector;                                                                                       \
                                                                                                                       \
        /**                                                                                                            \
            Compare two values using CMP_FUNC, or the default relational comparison.                                   \
            CMP_FUNC must define a consistent ordering;                                                                \
            the default comparison is intended for ordered scalar/numeric types.                                       \
            Time: O(1), excluding the user comparator cost.                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Vector__compare(TYPE a, TYPE b) {                                                     \
            int (*_cmp)(TYPE, TYPE) = (int (*)(TYPE, TYPE))(CMP_FUNC);                                                 \
            if (_cmp != NULL) return _cmp(a, b);                                                                       \
            return (a > b) - (a < b);                                                                                  \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Calculate the capacity required by the configured growth and occupancy policy using geometric grow/shrink  \
            steps.                                                                                                     \
            Time: O(log capacity).                                                                                     \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Vector__nextSize(int len, int size) {                                                 \
            double g = (double)(G_FAC);                                                                                \
            if (!(g >= 1.2)) g = (VectorDefaultGrowthFactor);                                                          \
                                                                                                                       \
            const double occ = (VectorDefaultOccupancy);                                                               \
            const int empty = (VectorDefaultEmpty);                                                                    \
            const int min_size = 8;                                                                                    \
            if (size < min_size) size = min_size;                                                                      \
                                                                                                                       \
            /* Calculate minimum capacity: ceil(len / occ) + empty. */                                                 \
            double required_d = (double)len / occ;                                                                     \
            if (required_d > (double)(INT_MAX - empty)) {                                                              \
                LOG_WARN("%s: required size exceeds INT_MAX (len=%d)", __func__, len);                                 \
                return INT_MAX;                                                                                        \
            }                                                                                                          \
                                                                                                                       \
            int required = (int)required_d;                                                                            \
            if ((double)required < required_d) {                                                                       \
                required++;                                                                                            \
            }                                                                                                          \
            required += empty;                                                                                         \
                                                                                                                       \
            /* Grow until the required capacity is reached. */                                                         \
            while (size <= required) {                                                                                 \
                double next = (double)size * g;                                                                        \
                if (next >= (double)INT_MAX) {                                                                         \
                    LOG_WARN("%s: size capped at INT_MAX (len=%d)", __func__, len);                                    \
                    return INT_MAX;                                                                                    \
                }                                                                                                      \
                int n = (int)next;                                                                                     \
                size = (n > size) ? n : size + 1;                                                                      \
            }                                                                                                          \
                                                                                                                       \
            /* Shrink while the next capacity still satisfies the requirements. */                                     \
            while (size > min_size) {                                                                                  \
                int n = (int)((double)size / g);                                                                       \
                if (n < min_size || n >= size || n <= required) {                                                      \
                    break;                                                                                             \
                }                                                                                                      \
                size = n;                                                                                              \
            }                                                                                                          \
            return size;                                                                                               \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Resize the backing allocation when the capacity policy requires it.                                        \
            Time: O(capacity) if realloc moves the buffer; otherwise O(log capacity) for the sizing loops.             \
            Space: O(1) auxiliary, excluding allocator-managed reallocation.                                           \
        */                                                                                                             \
        static inline Error NAME##_Vector__adjust(NAME##_Vector* self) {                                               \
            int new_size = NAME##_Vector__nextSize(self->len, self->size);                                             \
            if (new_size != self->size) {                                                                              \
                LOG_DEBUG("%s: resize %d -> %d (len=%d)", __func__, self->size, new_size, self->len);                  \
                TYPE* new_data = (TYPE*)realloc(self->data, (size_t)new_size * sizeof(TYPE));                          \
                if (new_data == NULL) {                                                                                \
                    if (new_size > self->size) {                                                                       \
                        LOG_ERROR("%s: realloc failed growing %d -> %d", __func__, self->size, new_size);              \
                        return ERR_ALLOC_FAILED;                                                                       \
                    }                                                                                                  \
                    LOG_WARN(                                                                                          \
                        "%s: realloc failed shrinking %d -> %d, keeping old buffer", __func__, self->size, new_size);  \
                    return ERR_NONE;                                                                                   \
                }                                                                                                      \
                self->data = new_data;                                                                                 \
                self->size = new_size;                                                                                 \
            }                                                                                                          \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Create a Vector and copy the initial array when one is supplied. A NULL array creates an empty Vector.     \
            Time: O(n), where n is the number of copied elements.                                                      \
            Space: O(n) for the Vector storage.                                                                        \
        */                                                                                                             \
        static inline Error NAME##_Vector_init(NAME##_Vector** out_self, TYPE arr[], int size) {                       \
            if (out_self == NULL || size < 0) {                                                                        \
                LOG_ERROR("%s: invalid argument (out_self=%p size=%d)", __func__, (void*)out_self, size);              \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (!((double)(G_FAC) >= 1.2)) {                                                                           \
                LOG_WARN(                                                                                              \
                    "%s: growth factor %g invalid, using %g",                                                          \
                    __func__,                                                                                          \
                    (double)(G_FAC),                                                                                   \
                    (double)(VectorDefaultGrowthFactor));                                                              \
            }                                                                                                          \
            NAME##_Vector* self = (NAME##_Vector*)malloc(sizeof(NAME##_Vector));                                       \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: allocation failed", __func__);                                                          \
                return ERR_ALLOC_FAILED;                                                                               \
            }                                                                                                          \
            self->len = (arr == NULL || size <= 0) ? 0 : size;                                                         \
            self->size = NAME##_Vector__nextSize(self->len, 0);                                                        \
            self->data = (TYPE*)malloc((size_t)self->size * sizeof(TYPE));                                             \
            if (self->data == NULL) {                                                                                  \
                LOG_ERROR("%s: allocation failed for buffer of %d elements", __func__, self->size);                    \
                free(self);                                                                                            \
                return ERR_ALLOC_FAILED;                                                                               \
            }                                                                                                          \
            if (arr != NULL) {                                                                                         \
                for (int i = 0; i < self->len; i++) {                                                                  \
                    self->data[i] = arr[i];                                                                            \
                }                                                                                                      \
            }                                                                                                          \
            LOG_DEBUG("%s: created len=%d capacity=%d", __func__, self->len, self->size);                              \
            *out_self = self;                                                                                          \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Release the backing allocation and Vector wrapper. Element payloads are not individually destroyed.        \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline void NAME##_Vector_free(NAME##_Vector* self) {                                                   \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            LOG_DEBUG("%s: freed len=%d capacity=%d", __func__, self->len, self->size);                                \
            free(self->data);                                                                                          \
            free(self);                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Merge two already-sorted adjacent ranges [lo, mid] and [mid + 1, hi] using the caller-provided buffer.     \
            Time: O(k), where k = hi - lo + 1.                                                                         \
            Space: O(k) caller-provided buffer; no allocation is performed here.                                       \
        */                                                                                                             \
        static inline void NAME##_Vector__merge(TYPE* data, TYPE* buf, int lo, int mid, int hi) {                      \
            for (int i = lo; i <= hi; i++) buf[i] = data[i];                                                           \
            int i = lo, j = mid + 1, k = lo;                                                                           \
            while (i <= mid && j <= hi) {                                                                              \
                if (NAME##_Vector__compare(buf[i], buf[j]) <= 0) {                                                     \
                    data[k++] = buf[i++];                                                                              \
                } else {                                                                                               \
                    data[k++] = buf[j++];                                                                              \
                }                                                                                                      \
            }                                                                                                          \
            while (i <= mid) data[k++] = buf[i++];                                                                     \
            while (j <= hi) data[k++] = buf[j++];                                                                      \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Recursively stable-sort the inclusive range [lo, hi] using merge sort and a shared caller-provided buffer. \
            Time: O(n log n), where n = hi - lo + 1.                                                                   \
            Space: O(log n) recursion stack, in addition to the O(n) buffer supplied by Vector_sort.                   \
        */                                                                                                             \
        static inline void NAME##_Vector__mergeSort(TYPE* data, TYPE* buf, int lo, int hi) {                           \
            if (lo >= hi) return;                                                                                      \
            int mid = lo + (hi - lo) / 2;                                                                              \
            NAME##_Vector__mergeSort(data, buf, lo, mid);                                                              \
            NAME##_Vector__mergeSort(data, buf, mid + 1, hi);                                                          \
            NAME##_Vector__merge(data, buf, lo, mid, hi);                                                              \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Read an element with bounds checking.                                                                      \
            Negative indices are interpreted relative to the end;                                                      \
            out may be NULL.                                                                                           \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_Vector_get(NAME##_Vector* self, int i, TYPE* out) {                                 \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int orig = i;                                                                                              \
            (void)orig;                                                                                                \
            if (i < 0) {                                                                                               \
                i += self->len;                                                                                        \
            }                                                                                                          \
            if (i < 0 || i >= self->len) {                                                                             \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, orig);                      \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            if (out != NULL) *out = self->data[i];                                                                     \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Write an element with bounds checking. Negative indices are interpreted relative to the end.               \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_Vector_set(NAME##_Vector* self, int i, TYPE value) {                                \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int orig = i;                                                                                              \
            (void)orig;                                                                                                \
            if (i < 0) {                                                                                               \
                i += self->len;                                                                                        \
            }                                                                                                          \
            if (i < 0 || i >= self->len) {                                                                             \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, orig);                      \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            self->data[i] = value;                                                                                     \
            LOG_TRACE("%s: set index=%d", __func__, i);                                                                \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Read an element without bounds checking. Caller must ensure 0 <= i < len.                                  \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline TYPE NAME##_Vector_getAt(NAME##_Vector* self, int i) { return self->data[i]; }                   \
                                                                                                                       \
        /**                                                                                                            \
            Write an element without bounds checking. Caller must ensure 0 <= i < len.                                 \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline void NAME##_Vector_setAt(NAME##_Vector* self, int i, TYPE value) { self->data[i] = value; }      \
                                                                                                                       \
        /**                                                                                                            \
             Remove an element by moving the last element into its slot;                                               \
             element order is not preserved. out may be NULL.                                                          \
             Time: O(1) normally; O(n) if capacity adjustment reallocates.                                             \
             Space: O(1).                                                                                              \
         */                                                                                                            \
        static inline Error NAME##_Vector_swapRemove(NAME##_Vector* self, int i, TYPE* out) {                          \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (i < 0 || i >= self->len) {                                                                             \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, i);                         \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            if (out != NULL) *out = self->data[i];                                                                     \
            self->len -= 1;                                                                                            \
            if (i != self->len) self->data[i] = self->data[self->len];                                                 \
            NAME##_Vector__adjust(self);                                                                               \
            LOG_TRACE(                                                                                                 \
                "%s: removed %d, len=%d, last element moved=%s",                                                       \
                __func__,                                                                                              \
                i,                                                                                                     \
                self->len,                                                                                             \
                (i != self->len) ? "yes" : "no");                                                                      \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Swap two elements after bounds checking. Negative indices are interpreted relative to the end.             \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_Vector_swap(NAME##_Vector* self, int i, int j) {                                    \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int orig_i = i;                                                                                            \
            (void)orig_i;                                                                                              \
            int orig_j = j;                                                                                            \
            (void)orig_j;                                                                                              \
            if (i < 0) {                                                                                               \
                i += self->len;                                                                                        \
            }                                                                                                          \
            if (j < 0) {                                                                                               \
                j += self->len;                                                                                        \
            }                                                                                                          \
            if (i < 0 || i >= self->len || j < 0 || j >= self->len) {                                                  \
                LOG_ERROR("%s: index out of bound (len=%d i=%d j=%d)", __func__, self->len, orig_i, orig_j);           \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            if (i != j) {                                                                                              \
                TYPE tmp = self->data[i];                                                                              \
                self->data[i] = self->data[j];                                                                         \
                self->data[j] = tmp;                                                                                   \
            }                                                                                                          \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the number of stored elements, or -1 when self is NULL.                                             \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Vector_len(NAME##_Vector* self) { return self == NULL ? -1 : self->len; }             \
                                                                                                                       \
        /**                                                                                                            \
            Append one element to the end of the Vector.                                                               \
            Time: O(1) amortized; O(n) worst case when the backing buffer grows.                                       \
            Space: O(1) auxiliary; a resize may allocate O(n) storage.                                                 \
        */                                                                                                             \
        static inline Error NAME##_Vector_append(NAME##_Vector* self, TYPE value) {                                    \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (self->len == self->size) {                                                                             \
                TRY(NAME##_Vector__adjust(self));                                                                      \
            }                                                                                                          \
            self->data[self->len] = value;                                                                             \
            self->len += 1;                                                                                            \
            LOG_TRACE("%s: len=%d size=%d", __func__, self->len, self->size);                                          \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Insert an element at an index and shift following elements right.                                          \
            Negative indices are interpreted relative to the end; len is a valid insertion index.                      \
            Time: O(n).                                                                                                \
            Space: O(1) auxiliary; a resize may allocate O(n) storage.                                                 \
        */                                                                                                             \
        static inline Error NAME##_Vector_insert(NAME##_Vector* self, int i, TYPE value) {                             \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int orig = i;                                                                                              \
            (void)orig;                                                                                                \
            if (i < 0) {                                                                                               \
                i += self->len;                                                                                        \
            }                                                                                                          \
            if (i < 0 || i > self->len) {                                                                              \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, orig);                      \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            if (self->len == self->size) {                                                                             \
                TRY(NAME##_Vector__adjust(self));                                                                      \
            }                                                                                                          \
            for (int j = self->len; j > i; j--) {                                                                      \
                self->data[j] = self->data[j - 1];                                                                     \
            }                                                                                                          \
            self->data[i] = value;                                                                                     \
            self->len += 1;                                                                                            \
            LOG_TRACE("%s: inserted at %d, len=%d", __func__, i, self->len);                                           \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Remove an element at an index and shift following elements left.                                           \
            Negative indices are interpreted relative to the end; out may be NULL.                                     \
            Time: O(n).                                                                                                \
            Space: O(1) auxiliary.                                                                                     \
        */                                                                                                             \
        static inline Error NAME##_Vector_pop(NAME##_Vector* self, int i, TYPE* out) {                                 \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int orig = i;                                                                                              \
            (void)orig;                                                                                                \
            if (i < 0) {                                                                                               \
                i += self->len;                                                                                        \
            }                                                                                                          \
            if (i < 0 || i >= self->len) {                                                                             \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, orig);                      \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            if (out != NULL) *out = self->data[i];                                                                     \
            self->len -= 1;                                                                                            \
            for (int j = i; j < self->len; j++) {                                                                      \
                self->data[j] = self->data[j + 1];                                                                     \
            }                                                                                                          \
            NAME##_Vector__adjust(self);                                                                               \
            LOG_TRACE("%s: popped at %d, len=%d", __func__, i, self->len);                                             \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the first index whose element compares equal to value, or -1 when absent or self is NULL.           \
            Time: O(n), excluding user comparator cost.                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Vector_find(NAME##_Vector* self, TYPE value) {                                        \
            if (self == NULL) return -1;                                                                               \
            for (int i = 0; i < self->len; i++) {                                                                      \
                if (NAME##_Vector__compare(self->data[i], value) == 0) {                                               \
                    LOG_TRACE("%s: found at %d", __func__, i);                                                         \
                    return i;                                                                                          \
                }                                                                                                      \
            }                                                                                                          \
            LOG_TRACE("%s: not found (len=%d)", __func__, self->len);                                                  \
            return -1;                                                                                                 \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return whether an element equal to value exists in the Vector.                                             \
            Time: O(n), excluding user comparator cost.                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Vector_contains(NAME##_Vector* self, TYPE value) {                                    \
            return NAME##_Vector_find(self, value) != -1;                                                              \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Count elements that compare equal to value.                                                                \
            Time: O(n), excluding user comparator cost.                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Vector_count(NAME##_Vector* self, TYPE value) {                                       \
            if (self == NULL) return 0;                                                                                \
            int res = 0;                                                                                               \
            for (int i = 0; i < self->len; i++) {                                                                      \
                if (NAME##_Vector__compare(self->data[i], value) == 0) res++;                                          \
            }                                                                                                          \
            return res;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Find and remove the first element equal to value. out may be NULL.                                         \
            Time: O(n).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_Vector_removeVal(NAME##_Vector* self, TYPE value, TYPE* out) {                      \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int i = NAME##_Vector_find(self, value);                                                                   \
            if (i == -1) {                                                                                             \
                LOG_WARN("%s: value not found, nothing removed (len=%d)", __func__, self->len);                        \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            return NAME##_Vector_pop(self, i, out);                                                                    \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Reverse the element order in place.                                                                        \
            Time: O(n).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline void NAME##_Vector_reverse(NAME##_Vector* self) {                                                \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            LOG_INFO("%s: len=%d", __func__, self->len);                                                               \
            int lo = 0, hi = self->len - 1;                                                                            \
            while (lo < hi) {                                                                                          \
                TYPE tmp = self->data[lo];                                                                             \
                self->data[lo] = self->data[hi];                                                                       \
                self->data[hi] = tmp;                                                                                  \
                lo++;                                                                                                  \
                hi--;                                                                                                  \
            }                                                                                                          \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Append all elements from other, preserving their order. Self-extension appends the original contents once. \
            Time: O(m) amortized for m appended elements; O(n + m) worst case including a resize.                      \
            Space: O(1) auxiliary; destination capacity may grow by O(n + m).                                          \
        */                                                                                                             \
        static inline Error NAME##_Vector_extend(NAME##_Vector* self, NAME##_Vector* other) {                          \
            if (self == NULL || other == NULL) {                                                                       \
                LOG_ERROR("%s: self or other is NULL", __func__);                                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int len = other->len;                                                                                      \
            for (int i = 0; i < len; i++) {                                                                            \
                TRY(NAME##_Vector_append(self, other->data[i]));                                                       \
            }                                                                                                          \
            LOG_INFO("%s: appended %d elements, len=%d", __func__, len, self->len);                                    \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Create a shallow copy containing the same elements in the same order.                                      \
            Time: O(n).                                                                                                \
            Space: O(n) for the copied Vector.                                                                         \
        */                                                                                                             \
        static inline Error NAME##_Vector_copy(NAME##_Vector* self, NAME##_Vector** out_copy) {                        \
            if (self == NULL || out_copy == NULL) {                                                                    \
                LOG_ERROR("%s: self or out_copy is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            NAME##_Vector* c = NULL;                                                                                   \
            TRY(NAME##_Vector_init(&c, self->data, self->len));                                                        \
            LOG_INFO("%s: copied len=%d", __func__, self->len);                                                        \
            *out_copy = c;                                                                                             \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Remove all logical elements and run the capacity adjustment policy.                                        \
            Time: O(capacity) if shrinking reallocates; otherwise O(log capacity) for the sizing loops.                \
            Space: O(1) auxiliary.                                                                                     \
        */                                                                                                             \
        static inline void NAME##_Vector_clear(NAME##_Vector* self) {                                                  \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            LOG_INFO("%s: dropped %d elements", __func__, self->len);                                                  \
            self->len = 0;                                                                                             \
            NAME##_Vector__adjust(self);                                                                               \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Stable-sort the Vector in ascending comparator order using merge sort.                                     \
            Time: O(n log n).                                                                                          \
            Space: O(n) for the merge buffer and recursion stack.                                                      \
        */                                                                                                             \
        static inline Error NAME##_Vector_sort(NAME##_Vector* self) {                                                  \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (self->len <= 1) return ERR_NONE;                                                                       \
            LOG_INFO("%s: sorting len=%d", __func__, self->len);                                                       \
            TYPE* buf = (TYPE*)malloc((size_t)self->len * sizeof(TYPE));                                               \
            if (buf == NULL) {                                                                                         \
                LOG_ERROR("%s: allocation failed", __func__);                                                          \
                return ERR_ALLOC_FAILED;                                                                               \
            }                                                                                                          \
            NAME##_Vector__mergeSort(self->data, buf, 0, self->len - 1);                                               \
            free(buf);                                                                                                 \
            return ERR_NONE;                                                                                           \
        }

#endif

#if defined(NeedLL) && !defined(LLBuilder)

    /**
        Linked list with a selected representation.
        NAME: Name of the generated linked-list type.
        TYPE: Type stored in each node.
        IMP: Representation selector: S (singly), D (doubly), SC (singly circular), DC (doubly circular).
        Complexity: end insertion and head deletion are O(1); indexed operations are O(n)
                    worst case, with DLL/DCLL traversing from the nearer end.
    */
    #define LLBuilder(NAME, TYPE, IMP) LL(NAME, TYPE, IMP)

    #pragma region LL

    #define LL(NAME, TYPE, IMP)                                                                                     \
        IMP##LL(NAME, TYPE)                                                                                         \
                                                                                                                    \
            struct NAME##_LL {                                                                                      \
            NAME##_##IMP##LL* ll;                                                                                   \
        } typedef NAME##_LL;                                                                                        \
                                                                                                                    \
        /**                                                                                                         \
            Create a linked-list wrapper and initialize the selected SLL, DLL, SCLL, or DCLL implementation.        \
            Time: O(n) for n initial elements.                                                                      \
            Space: O(n) for the nodes.                                                                              \
        */                                                                                                          \
        static inline Error NAME##_LL_init(NAME##_LL** out_self, TYPE arr[], int size) {                            \
            if (out_self == NULL) {                                                                                 \
                LOG_ERROR("%s: out_self is NULL", __func__);                                                        \
                return ERR_INVALID_ARGUMENT;                                                                        \
            }                                                                                                       \
            Error err = ERR_NONE;                                                                                   \
            NAME##_LL* self = (NAME##_LL*)malloc(sizeof(NAME##_LL));                                                \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: allocation failed", __func__);                                                       \
                return ERR_ALLOC_FAILED;                                                                            \
            }                                                                                                       \
            TRY_GO(NAME##_##IMP##LL_init(&self->ll, arr, size));                                                    \
            LOG_DEBUG("%s: created size=%d", __func__, size);                                                       \
            *out_self = self;                                                                                       \
            return err;                                                                                             \
        cleanup:                                                                                                    \
            free(self);                                                                                             \
            LOG_DEBUG("%s: rolled back, wrapper freed (err=%d)", __func__, err);                                    \
            return err;                                                                                             \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Insert value at index in the selected linked-list implementation.                                       \
            Time: O(n) worst case; DLL/DCLL traverse from the nearer end.                                           \
            Space: O(1) auxiliary plus one new node.                                                                \
        */                                                                                                          \
        static inline Error NAME##_LL_insert(NAME##_LL* self, int index, TYPE value) {                              \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                                            \
                return ERR_INVALID_ARGUMENT;                                                                        \
            }                                                                                                       \
            return NAME##_##IMP##LL_insert(self->ll, index, value);                                                 \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Insert value at the head of the selected linked-list implementation.                                    \
            Time: O(1).                                                                                             \
            Space: O(1) for the new node.                                                                           \
        */                                                                                                          \
        static inline Error NAME##_LL_insertHead(NAME##_LL* self, TYPE value) {                                     \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                                            \
                return ERR_INVALID_ARGUMENT;                                                                        \
            }                                                                                                       \
            return NAME##_##IMP##LL_insertHead(self->ll, value);                                                    \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Insert value at the tail of the selected linked-list implementation.                                    \
            Time: O(1).                                                                                             \
            Space: O(1) for the new node.                                                                           \
        */                                                                                                          \
        static inline Error NAME##_LL_insertTail(NAME##_LL* self, TYPE value) {                                     \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                                            \
                return ERR_INVALID_ARGUMENT;                                                                        \
            }                                                                                                       \
            return NAME##_##IMP##LL_insertTail(self->ll, value);                                                    \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
           Remove the node at index from the selected linked-list implementation.                                   \
           Time: O(n) worst case; DLL/DCLL traverse from the nearer end.                                            \
           Space: O(1).                                                                                             \
       */                                                                                                           \
        static inline Error NAME##_LL_delete(NAME##_LL* self, int index, TYPE* out) {                               \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                                            \
                return ERR_INVALID_ARGUMENT;                                                                        \
            }                                                                                                       \
            return NAME##_##IMP##LL_delete(self->ll, index, out);                                                   \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Remove the head node from the selected linked-list implementation.                                      \
            Time: O(1).                                                                                             \
            Space: O(1).                                                                                            \
        */                                                                                                          \
        static inline Error NAME##_LL_deleteHead(NAME##_LL* self, TYPE* out) {                                      \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                                            \
                return ERR_INVALID_ARGUMENT;                                                                        \
            }                                                                                                       \
            return NAME##_##IMP##LL_deleteHead(self->ll, out);                                                      \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Remove the tail node; SLL/SCLL require a traversal, while DLL/DCLL unlink it directly.                  \
            Time: O(n) for SLL/SCLL; O(1) for DLL/DCLL.                                                             \
            Space: O(1).                                                                                            \
        */                                                                                                          \
        static inline Error NAME##_LL_deleteTail(NAME##_LL* self, TYPE* out) {                                      \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                                            \
                return ERR_INVALID_ARGUMENT;                                                                        \
            }                                                                                                       \
            return NAME##_##IMP##LL_deleteTail(self->ll, out);                                                      \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Reverse the selected linked-list implementation in place.                                               \
            Time: O(n).                                                                                             \
            Space: O(1).                                                                                            \
        */                                                                                                          \
        static inline void NAME##_LL_reverse(NAME##_LL* self) {                                                     \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                   \
                return;                                                                                             \
            }                                                                                                       \
            LOG_INFO("%s: reversing len=%d", __func__, NAME##_##IMP##LL_len(self->ll));                             \
            NAME##_##IMP##LL_reverse(self->ll);                                                                     \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Return the number of list elements, or -1 when self is NULL.                                            \
            Time: O(1).                                                                                             \
            Space: O(1).                                                                                            \
        */                                                                                                          \
        static inline int NAME##_LL_len(NAME##_LL* self) {                                                          \
            return self == NULL ? -1 : NAME##_##IMP##LL_len(self->ll);                                              \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Read the head value without removing it. out may be NULL.                                               \
            Time: O(1).                                                                                             \
            Space: O(1).                                                                                            \
        */                                                                                                          \
        static inline Error NAME##_LL_peekHead(NAME##_LL* self, TYPE* out) {                                        \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                                            \
                return ERR_INVALID_ARGUMENT;                                                                        \
            }                                                                                                       \
            return NAME##_##IMP##LL_peekHead(self->ll, out);                                                        \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Read the tail value without removing it. out may be NULL.                                               \
            Time: O(1).                                                                                             \
            Space: O(1).                                                                                            \
        */                                                                                                          \
        static inline Error NAME##_LL_peekTail(NAME##_LL* self, TYPE* out) {                                        \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                                            \
                return ERR_INVALID_ARGUMENT;                                                                        \
            }                                                                                                       \
            return NAME##_##IMP##LL_peekTail(self->ll, out);                                                        \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Traverse the selected list and invoke callback until it returns 0.                                      \
            Time: O(n) worst case, excluding callback work.                                                         \
            Space: O(1).                                                                                            \
        */                                                                                                          \
        static inline void NAME##_LL_forEach(NAME##_LL* self, int (*callback)(TYPE, int, void*), void* user_data) { \
            if (self == NULL || callback == NULL) return;                                                           \
            NAME##_##IMP##LL_forEach(self->ll, callback, user_data);                                                \
        }                                                                                                           \
                                                                                                                    \
        /**                                                                                                         \
            Free the selected linked-list implementation and wrapper.                                               \
            Time: O(n).                                                                                             \
            Space: O(1) auxiliary.                                                                                  \
        */                                                                                                          \
        static inline void NAME##_LL_free(NAME##_LL* self) {                                                        \
            if (self == NULL) {                                                                                     \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                   \
                return;                                                                                             \
            }                                                                                                       \
            NAME##_##IMP##LL_free(self->ll);                                                                        \
            free(self);                                                                                             \
            LOG_DEBUG("%s: freed", __func__);                                                                       \
        }

    #pragma endregion

    #pragma region SLL

    /// Singly Linked List.
    #define SLL(NAME, TYPE)                                                                                           \
        struct NAME##_SLLNode {                                                                                       \
            TYPE value;                                                                                               \
            struct NAME##_SLLNode* next;                                                                              \
        } typedef NAME##_SLLNode;                                                                                     \
                                                                                                                      \
        struct NAME##_SLL {                                                                                           \
            int len;                                                                                                  \
            NAME##_SLLNode* head;                                                                                     \
            NAME##_SLLNode* tail;                                                                                     \
        } typedef NAME##_SLL;                                                                                         \
                                                                                                                      \
        /**                                                                                                           \
            Create a linked list and copy the supplied initial values into newly allocated nodes.                     \
            Time: O(n).                                                                                               \
            Space: O(n) for n nodes.                                                                                  \
        */                                                                                                            \
        static inline Error NAME##_SLL_init(NAME##_SLL** out_self, TYPE arr[], int size) {                            \
            if (out_self == NULL || size < 0 || (size > 0 && arr == NULL)) {                                          \
                LOG_ERROR("%s: invalid argument (out_self=%p size=%d)", __func__, (void*)out_self, size);             \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            NAME##_SLL* self = (NAME##_SLL*)malloc(sizeof(NAME##_SLL));                                               \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: allocation failed", __func__);                                                         \
                return ERR_ALLOC_FAILED;                                                                              \
            }                                                                                                         \
            NAME##_SLLNode *head, *new_node, *temp;                                                                   \
            head = temp = NULL;                                                                                       \
            for (int i = 0; i < size; i++) {                                                                          \
                new_node = (NAME##_SLLNode*)malloc(sizeof(NAME##_SLLNode));                                           \
                if (new_node == NULL) {                                                                               \
                    LOG_ERROR("%s: node %d of %d failed, freeing %d built nodes", __func__, i + 1, size, i);          \
                    temp = head;                                                                                      \
                    while (temp != NULL) {                                                                            \
                        new_node = temp;                                                                              \
                        temp = temp->next;                                                                            \
                        free(new_node);                                                                               \
                    }                                                                                                 \
                    free(self);                                                                                       \
                    return ERR_ALLOC_FAILED;                                                                          \
                }                                                                                                     \
                new_node->value = arr[i];                                                                             \
                new_node->next = NULL;                                                                                \
                if (head == NULL) {                                                                                   \
                    head = temp = new_node;                                                                           \
                } else {                                                                                              \
                    temp->next = new_node;                                                                            \
                    temp = new_node;                                                                                  \
                }                                                                                                     \
            }                                                                                                         \
            self->head = head;                                                                                        \
            self->tail = temp;                                                                                        \
            self->len = size;                                                                                         \
            LOG_TRACE("%s: created size=%d", __func__, size);                                                         \
            *out_self = self;                                                                                         \
            return ERR_NONE;                                                                                          \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Insert value at index. Valid indices are 0 through len.                                                   \
            Time: O(n) worst case.                                                                                    \
            Space: O(1) auxiliary; O(1) for the newly allocated node.                                                 \
        */                                                                                                            \
        static inline Error NAME##_SLL_insert(NAME##_SLL* self, int index, TYPE value) {                              \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            if (index < 0 || self->len < index) {                                                                     \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, index);                    \
                return ERR_OUT_OF_BOUND;                                                                              \
            }                                                                                                         \
            NAME##_SLLNode* new_node = (NAME##_SLLNode*)malloc(sizeof(NAME##_SLLNode));                               \
            if (new_node == NULL) {                                                                                   \
                LOG_ERROR("%s: allocation failed", __func__);                                                         \
                return ERR_ALLOC_FAILED;                                                                              \
            }                                                                                                         \
            new_node->value = value;                                                                                  \
            if (index == 0) {                                                                                         \
                new_node->next = self->head;                                                                          \
                self->head = new_node;                                                                                \
                if (self->tail == NULL) {                                                                             \
                    self->tail = new_node;                                                                            \
                }                                                                                                     \
            } else if (index == self->len) {                                                                          \
                new_node->next = NULL;                                                                                \
                self->tail->next = new_node;                                                                          \
                self->tail = new_node;                                                                                \
            } else {                                                                                                  \
                NAME##_SLLNode* temp = self->head;                                                                    \
                for (int i = 0; i < index - 1; i++) {                                                                 \
                    temp = temp->next;                                                                                \
                }                                                                                                     \
                new_node->next = temp->next;                                                                          \
                temp->next = new_node;                                                                                \
            }                                                                                                         \
            self->len += 1;                                                                                           \
            LOG_TRACE("%s: inserted at index=%d, len=%d", __func__, index, self->len);                                \
            return ERR_NONE;                                                                                          \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Insert value at the head of the list.                                                                     \
            Time: O(1).                                                                                               \
            Space: O(1) for the newly allocated node.                                                                 \
        */                                                                                                            \
        static inline Error NAME##_SLL_insertHead(NAME##_SLL* self, TYPE value) {                                     \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            return NAME##_SLL_insert(self, 0, value);                                                                 \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Insert value at the tail of the list.                                                                     \
            Time: O(1), using the stored tail pointer.                                                                \
            Space: O(1) for the newly allocated node.                                                                 \
        */                                                                                                            \
        static inline Error NAME##_SLL_insertTail(NAME##_SLL* self, TYPE value) {                                     \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            return NAME##_SLL_insert(self, self->len, value);                                                         \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Remove the node at index and optionally copy its value to out.                                            \
            Time: O(n) worst case.                                                                                    \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline Error NAME##_SLL_delete(NAME##_SLL* self, int index, TYPE* out) {                               \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            if (index < 0 || self->len <= index) {                                                                    \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, index);                    \
                return ERR_OUT_OF_BOUND;                                                                              \
            }                                                                                                         \
            NAME##_SLLNode *temp, *node_to_free;                                                                      \
            if (index == 0) {                                                                                         \
                node_to_free = self->head;                                                                            \
                self->head = node_to_free->next;                                                                      \
            } else {                                                                                                  \
                int i = 0;                                                                                            \
                temp = self->head;                                                                                    \
                while (i + 1 < index) {                                                                               \
                    temp = temp->next;                                                                                \
                    i++;                                                                                              \
                }                                                                                                     \
                node_to_free = temp->next;                                                                            \
                temp->next = node_to_free->next;                                                                      \
                if (index == self->len - 1) {                                                                         \
                    self->tail = temp;                                                                                \
                }                                                                                                     \
            }                                                                                                         \
            self->len -= 1;                                                                                           \
            if (out != NULL) {                                                                                        \
                *out = node_to_free->value;                                                                           \
            }                                                                                                         \
            free(node_to_free);                                                                                       \
            if (self->len == 0) {                                                                                     \
                self->head = self->tail = NULL;                                                                       \
            }                                                                                                         \
            LOG_TRACE("%s: deleted index=%d, len=%d", __func__, index, self->len);                                    \
            return ERR_NONE;                                                                                          \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Remove the head node and optionally copy its value to out.                                                \
            Time: O(1).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline Error NAME##_SLL_deleteHead(NAME##_SLL* self, TYPE* out) {                                      \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            return NAME##_SLL_delete(self, 0, out);                                                                   \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Remove the tail node and optionally copy its value to out.                                                \
            Time: O(n) for singly linked variants; O(1) for doubly linked variants.                                   \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline Error NAME##_SLL_deleteTail(NAME##_SLL* self, TYPE* out) {                                      \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            return NAME##_SLL_delete(self, self->len - 1, out);                                                       \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Reverse the linked list in place without allocating nodes.                                                \
            Time: O(n).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline void NAME##_SLL_reverse(NAME##_SLL* self) {                                                     \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                     \
                return;                                                                                               \
            }                                                                                                         \
            NAME##_SLLNode *prev_node, *curr_node, *next_node;                                                        \
            prev_node = NULL;                                                                                         \
            curr_node = next_node = self->head;                                                                       \
            while (next_node != NULL) {                                                                               \
                next_node = next_node->next;                                                                          \
                curr_node->next = prev_node;                                                                          \
                prev_node = curr_node;                                                                                \
                curr_node = next_node;                                                                                \
            }                                                                                                         \
            self->tail = self->head;                                                                                  \
            self->head = prev_node;                                                                                   \
            LOG_TRACE("%s: reversed len=%d", __func__, self->len);                                                    \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Return the number of nodes, or -1 when self is NULL.                                                      \
            Time: O(1).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline int NAME##_SLL_len(NAME##_SLL* self) { return self == NULL ? -1 : self->len; }                  \
                                                                                                                      \
        /**                                                                                                           \
            Read the head value without removing it. out may be NULL.                                                 \
            Time: O(1).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline Error NAME##_SLL_peekHead(NAME##_SLL* self, TYPE* out) {                                        \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            if (self->head == NULL) {                                                                                 \
                LOG_ERROR("%s: empty, nothing to peek", __func__);                                                    \
                return ERR_EMPTY;                                                                                     \
            }                                                                                                         \
            if (out != NULL) *out = self->head->value;                                                                \
            return ERR_NONE;                                                                                          \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Read the tail value without removing it. out may be NULL.                                                 \
            Time: O(1).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline Error NAME##_SLL_peekTail(NAME##_SLL* self, TYPE* out) {                                        \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            if (self->tail == NULL) {                                                                                 \
                LOG_ERROR("%s: empty, nothing to peek", __func__);                                                    \
                return ERR_EMPTY;                                                                                     \
            }                                                                                                         \
            if (out != NULL) *out = self->tail->value;                                                                \
            return ERR_NONE;                                                                                          \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Visit nodes from head to tail and invoke callback(value, index, user_data);                               \
            stop when the callback returns 0.                                                                         \
            Time: O(n) worst case, excluding callback work.                                                           \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline void NAME##_SLL_forEach(NAME##_SLL* self, int (*callback)(TYPE, int, void*), void* user_data) { \
            if (callback == NULL || self == NULL) return;                                                             \
            NAME##_SLLNode* temp = self->head;                                                                        \
            for (int i = 0; i < self->len; i++) {                                                                     \
                LOG_TRACE("%s: visiting index %d", __func__, i);                                                      \
                if (!callback(temp->value, i, user_data)) {                                                           \
                    LOG_DEBUG("%s: callback stopped iteration at index %d", __func__, i);                             \
                    break;                                                                                            \
                }                                                                                                     \
                temp = temp->next;                                                                                    \
            }                                                                                                         \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Free all list nodes and the list wrapper.                                                                 \
            Time: O(n).                                                                                               \
            Space: O(1) auxiliary.                                                                                    \
        */                                                                                                            \
        static inline void NAME##_SLL_free(NAME##_SLL* self) {                                                        \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                     \
                return;                                                                                               \
            }                                                                                                         \
            LOG_TRACE("%s: freed len=%d", __func__, self->len);                                                       \
            NAME##_SLLNode* temp = self->head;                                                                        \
            while (temp != NULL) {                                                                                    \
                NAME##_SLLNode* to_free = temp;                                                                       \
                temp = temp->next;                                                                                    \
                free(to_free);                                                                                        \
            }                                                                                                         \
            free(self);                                                                                               \
        }

    #pragma endregion

    #pragma region DLL

    /// Doubly Linked List.
    #define DLL(NAME, TYPE)                                                                                           \
        struct NAME##_DLLNode {                                                                                       \
            TYPE value;                                                                                               \
            struct NAME##_DLLNode* prev;                                                                              \
            struct NAME##_DLLNode* next;                                                                              \
        } typedef NAME##_DLLNode;                                                                                     \
                                                                                                                      \
        struct NAME##_DLL {                                                                                           \
            int len;                                                                                                  \
            NAME##_DLLNode* head;                                                                                     \
            NAME##_DLLNode* tail;                                                                                     \
        } typedef NAME##_DLL;                                                                                         \
                                                                                                                      \
        /**                                                                                                           \
            Create a linked list and copy the supplied initial values into newly allocated nodes.                     \
            Time: O(n).                                                                                               \
            Space: O(n) for n nodes.                                                                                  \
        */                                                                                                            \
        static inline Error NAME##_DLL_init(NAME##_DLL** out_self, TYPE arr[], int size) {                            \
            if (out_self == NULL || size < 0 || (size > 0 && arr == NULL)) {                                          \
                LOG_ERROR("%s: invalid argument (out_self=%p size=%d)", __func__, (void*)out_self, size);             \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            NAME##_DLL* self = (NAME##_DLL*)malloc(sizeof(NAME##_DLL));                                               \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: allocation failed", __func__);                                                         \
                return ERR_ALLOC_FAILED;                                                                              \
            }                                                                                                         \
            NAME##_DLLNode *head, *new_node, *temp;                                                                   \
            head = temp = NULL;                                                                                       \
            for (int i = 0; i < size; i++) {                                                                          \
                new_node = (NAME##_DLLNode*)malloc(sizeof(NAME##_DLLNode));                                           \
                if (new_node == NULL) {                                                                               \
                    LOG_ERROR("%s: node %d of %d failed, freeing %d built nodes", __func__, i + 1, size, i);          \
                    temp = head;                                                                                      \
                    while (temp != NULL) {                                                                            \
                        new_node = temp;                                                                              \
                        temp = temp->next;                                                                            \
                        free(new_node);                                                                               \
                    }                                                                                                 \
                    free(self);                                                                                       \
                    return ERR_ALLOC_FAILED;                                                                          \
                }                                                                                                     \
                new_node->value = arr[i];                                                                             \
                new_node->prev = temp;                                                                                \
                new_node->next = NULL;                                                                                \
                if (head == NULL) {                                                                                   \
                    head = temp = new_node;                                                                           \
                } else {                                                                                              \
                    temp->next = new_node;                                                                            \
                    temp = new_node;                                                                                  \
                }                                                                                                     \
            }                                                                                                         \
            self->head = head;                                                                                        \
            self->tail = temp;                                                                                        \
            self->len = size;                                                                                         \
            LOG_TRACE("%s: created size=%d", __func__, size);                                                         \
            *out_self = self;                                                                                         \
            return ERR_NONE;                                                                                          \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Insert value at index. Valid indices are 0 through len.                                                   \
            Time: O(min(i, n - i)).                                                                                   \
            Space: O(1) auxiliary; O(1) for the newly allocated node.                                                 \
        */                                                                                                            \
        static inline Error NAME##_DLL_insert(NAME##_DLL* self, int index, TYPE value) {                              \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            if (index < 0 || self->len < index) {                                                                     \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, index);                    \
                return ERR_OUT_OF_BOUND;                                                                              \
            }                                                                                                         \
            NAME##_DLLNode* new_node = (NAME##_DLLNode*)malloc(sizeof(NAME##_DLLNode));                               \
            if (new_node == NULL) {                                                                                   \
                LOG_ERROR("%s: allocation failed", __func__);                                                         \
                return ERR_ALLOC_FAILED;                                                                              \
            }                                                                                                         \
            new_node->value = value;                                                                                  \
            if (index == 0) {                                                                                         \
                new_node->prev = NULL;                                                                                \
                new_node->next = self->head;                                                                          \
                if (self->tail == NULL) {                                                                             \
                    self->tail = new_node;                                                                            \
                } else {                                                                                              \
                    self->head->prev = new_node;                                                                      \
                }                                                                                                     \
                self->head = new_node;                                                                                \
            } else if (index == self->len) {                                                                          \
                new_node->prev = self->tail;                                                                          \
                new_node->next = NULL;                                                                                \
                self->tail->next = new_node;                                                                          \
                self->tail = new_node;                                                                                \
            } else {                                                                                                  \
                if (index - 1 <= self->len - index) {                                                                 \
                    LOG_TRACE("%s: walking from head", __func__);                                                     \
                    NAME##_DLLNode* temp = self->head;                                                                \
                    for (int i = 0; i < index - 1; i++) {                                                             \
                        temp = temp->next;                                                                            \
                    }                                                                                                 \
                    new_node->prev = temp;                                                                            \
                    new_node->next = temp->next;                                                                      \
                    temp->next->prev = new_node;                                                                      \
                    temp->next = new_node;                                                                            \
                } else {                                                                                              \
                    LOG_TRACE("%s: walking from tail", __func__);                                                     \
                    NAME##_DLLNode* temp = self->tail;                                                                \
                    for (int i = 0; i < self->len - index - 1; i++) {                                                 \
                        temp = temp->prev;                                                                            \
                    }                                                                                                 \
                    new_node->next = temp;                                                                            \
                    new_node->prev = temp->prev;                                                                      \
                    temp->prev->next = new_node;                                                                      \
                    temp->prev = new_node;                                                                            \
                }                                                                                                     \
            }                                                                                                         \
            self->len += 1;                                                                                           \
            LOG_TRACE("%s: inserted at index=%d, len=%d", __func__, index, self->len);                                \
            return ERR_NONE;                                                                                          \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Insert value at the head of the list.                                                                     \
            Time: O(1).                                                                                               \
            Space: O(1) for the newly allocated node.                                                                 \
        */                                                                                                            \
        static inline Error NAME##_DLL_insertHead(NAME##_DLL* self, TYPE value) {                                     \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            return NAME##_DLL_insert(self, 0, value);                                                                 \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Insert value at the tail of the list.                                                                     \
            Time: O(1), using the stored tail pointer.                                                                \
            Space: O(1) for the newly allocated node.                                                                 \
        */                                                                                                            \
        static inline Error NAME##_DLL_insertTail(NAME##_DLL* self, TYPE value) {                                     \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            return NAME##_DLL_insert(self, self->len, value);                                                         \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Remove the node at index and optionally copy its value to out.                                            \
            Time: O(min(i, n - i)).                                                                                   \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline Error NAME##_DLL_delete(NAME##_DLL* self, int index, TYPE* out) {                               \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            if (index < 0 || self->len <= index) {                                                                    \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, index);                    \
                return ERR_OUT_OF_BOUND;                                                                              \
            }                                                                                                         \
            NAME##_DLLNode *temp, *node_to_free;                                                                      \
            if (index == 0) {                                                                                         \
                node_to_free = self->head;                                                                            \
                self->head = node_to_free->next;                                                                      \
                if (self->head != NULL) {                                                                             \
                    self->head->prev = NULL;                                                                          \
                } else {                                                                                              \
                    self->tail = NULL;                                                                                \
                }                                                                                                     \
            } else if (index == self->len - 1) {                                                                      \
                node_to_free = self->tail;                                                                            \
                self->tail = node_to_free->prev;                                                                      \
                self->tail->next = NULL;                                                                              \
            } else {                                                                                                  \
                if (index <= self->len - index - 1) {                                                                 \
                    LOG_TRACE("%s: walking from head", __func__);                                                     \
                    temp = self->head;                                                                                \
                    for (int i = 0; i < index - 1; i++) {                                                             \
                        temp = temp->next;                                                                            \
                    }                                                                                                 \
                    node_to_free = temp->next;                                                                        \
                    temp->next = temp->next->next;                                                                    \
                    temp->next->prev = temp;                                                                          \
                } else {                                                                                              \
                    LOG_TRACE("%s: walking from tail", __func__);                                                     \
                    temp = self->tail;                                                                                \
                    for (int i = 0; i < self->len - index - 2; i++) {                                                 \
                        temp = temp->prev;                                                                            \
                    }                                                                                                 \
                    node_to_free = temp->prev;                                                                        \
                    temp->prev = temp->prev->prev;                                                                    \
                    temp->prev->next = temp;                                                                          \
                }                                                                                                     \
            }                                                                                                         \
            self->len -= 1;                                                                                           \
            if (out != NULL) {                                                                                        \
                *out = node_to_free->value;                                                                           \
            }                                                                                                         \
            free(node_to_free);                                                                                       \
            LOG_TRACE("%s: deleted index=%d, len=%d", __func__, index, self->len);                                    \
            return ERR_NONE;                                                                                          \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Remove the head node and optionally copy its value to out.                                                \
            Time: O(1).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline Error NAME##_DLL_deleteHead(NAME##_DLL* self, TYPE* out) {                                      \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            return NAME##_DLL_delete(self, 0, out);                                                                   \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Remove the tail node and optionally copy its value to out.                                                \
            Time: O(1).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline Error NAME##_DLL_deleteTail(NAME##_DLL* self, TYPE* out) {                                      \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            return NAME##_DLL_delete(self, self->len - 1, out);                                                       \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Reverse the linked list in place without allocating nodes.                                                \
            Time: O(n).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline void NAME##_DLL_reverse(NAME##_DLL* self) {                                                     \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                     \
                return;                                                                                               \
            }                                                                                                         \
            NAME##_DLLNode *curr_node, *next_node;                                                                    \
            curr_node = self->head;                                                                                   \
            while (curr_node != NULL) {                                                                               \
                next_node = curr_node->next;                                                                          \
                curr_node->next = curr_node->prev;                                                                    \
                curr_node->prev = next_node;                                                                          \
                curr_node = next_node;                                                                                \
            }                                                                                                         \
            curr_node = self->tail;                                                                                   \
            self->tail = self->head;                                                                                  \
            self->head = curr_node;                                                                                   \
            LOG_TRACE("%s: reversed len=%d", __func__, self->len);                                                    \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Return the number of nodes, or -1 when self is NULL.                                                      \
            Time: O(1).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline int NAME##_DLL_len(NAME##_DLL* self) { return self == NULL ? -1 : self->len; }                  \
                                                                                                                      \
        /**                                                                                                           \
            Read the head value without removing it. out may be NULL.                                                 \
            Time: O(1).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline Error NAME##_DLL_peekHead(NAME##_DLL* self, TYPE* out) {                                        \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            if (self->head == NULL) {                                                                                 \
                LOG_ERROR("%s: empty, nothing to peek", __func__);                                                    \
                return ERR_EMPTY;                                                                                     \
            }                                                                                                         \
            if (out != NULL) *out = self->head->value;                                                                \
            return ERR_NONE;                                                                                          \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Read the tail value without removing it. out may be NULL.                                                 \
            Time: O(1).                                                                                               \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline Error NAME##_DLL_peekTail(NAME##_DLL* self, TYPE* out) {                                        \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL", __func__);                                                              \
                return ERR_INVALID_ARGUMENT;                                                                          \
            }                                                                                                         \
            if (self->tail == NULL) {                                                                                 \
                LOG_ERROR("%s: empty, nothing to peek", __func__);                                                    \
                return ERR_EMPTY;                                                                                     \
            }                                                                                                         \
            if (out != NULL) *out = self->tail->value;                                                                \
            return ERR_NONE;                                                                                          \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Visit nodes from head to tail and invoke callback(value, index, user_data); \                             \
            stop when the callback returns 0. \                                                                       \
            Time: O(n) worst case, excluding callback work. \                                                         \
            Space: O(1).                                                                                              \
        */                                                                                                            \
        static inline void NAME##_DLL_forEach(NAME##_DLL* self, int (*callback)(TYPE, int, void*), void* user_data) { \
            if (callback == NULL || self == NULL) return;                                                             \
            NAME##_DLLNode* temp = self->head;                                                                        \
            for (int i = 0; i < self->len; i++) {                                                                     \
                LOG_TRACE("%s: visiting index %d", __func__, i);                                                      \
                if (!callback(temp->value, i, user_data)) {                                                           \
                    LOG_DEBUG("%s: callback stopped iteration at index %d", __func__, i);                             \
                    break;                                                                                            \
                }                                                                                                     \
                temp = temp->next;                                                                                    \
            }                                                                                                         \
        }                                                                                                             \
                                                                                                                      \
        /**                                                                                                           \
            Free all list nodes and the list wrapper.                                                                 \
            Time: O(n).                                                                                               \
            Space: O(1) auxiliary.                                                                                    \
        */                                                                                                            \
        static inline void NAME##_DLL_free(NAME##_DLL* self) {                                                        \
            if (self == NULL) {                                                                                       \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                     \
                return;                                                                                               \
            }                                                                                                         \
            LOG_TRACE("%s: freed len=%d", __func__, self->len);                                                       \
            NAME##_DLLNode* temp = self->head;                                                                        \
            while (temp != NULL) {                                                                                    \
                NAME##_DLLNode* to_free = temp;                                                                       \
                temp = temp->next;                                                                                    \
                free(to_free);                                                                                        \
            }                                                                                                         \
            free(self);                                                                                               \
        }

    #pragma endregion

    #pragma region SCLL

    /// Singly Circular Linked List.
    #define SCLL(NAME, TYPE)                                                                                 \
        struct NAME##_SCLLNode {                                                                             \
            TYPE value;                                                                                      \
            struct NAME##_SCLLNode* next;                                                                    \
        } typedef NAME##_SCLLNode;                                                                           \
                                                                                                             \
        struct NAME##_SCLL {                                                                                 \
            int len;                                                                                         \
            NAME##_SCLLNode* head;                                                                           \
            NAME##_SCLLNode* tail;                                                                           \
        } typedef NAME##_SCLL;                                                                               \
                                                                                                             \
        /**                                                                                                  \
            Create a linked list and copy the supplied initial values into newly allocated nodes.            \
            Time: O(n).                                                                                      \
            Space: O(n) for n nodes.                                                                         \
        */                                                                                                   \
        static inline Error NAME##_SCLL_init(NAME##_SCLL** out_self, TYPE arr[], int size) {                 \
            if (out_self == NULL || size < 0 || (size > 0 && arr == NULL)) {                                 \
                LOG_ERROR("%s: invalid argument (out_self=%p size=%d)", __func__, (void*)out_self, size);    \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            NAME##_SCLL* self = (NAME##_SCLL*)malloc(sizeof(NAME##_SCLL));                                   \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: allocation failed", __func__);                                                \
                return ERR_ALLOC_FAILED;                                                                     \
            }                                                                                                \
            NAME##_SCLLNode *head, *new_node, *temp;                                                         \
            head = temp = NULL;                                                                              \
            for (int i = 0; i < size; i++) {                                                                 \
                new_node = (NAME##_SCLLNode*)malloc(sizeof(NAME##_SCLLNode));                                \
                if (new_node == NULL) {                                                                      \
                    LOG_ERROR("%s: node %d of %d failed, freeing %d built nodes", __func__, i + 1, size, i); \
                    temp = head;                                                                             \
                    while (temp != NULL) {                                                                   \
                        new_node = temp;                                                                     \
                        temp = temp->next;                                                                   \
                        free(new_node);                                                                      \
                    }                                                                                        \
                    free(self);                                                                              \
                    return ERR_ALLOC_FAILED;                                                                 \
                }                                                                                            \
                new_node->value = arr[i];                                                                    \
                new_node->next = NULL;                                                                       \
                if (head == NULL) {                                                                          \
                    head = temp = new_node;                                                                  \
                } else {                                                                                     \
                    temp->next = new_node;                                                                   \
                    temp = new_node;                                                                         \
                }                                                                                            \
            }                                                                                                \
            self->head = head;                                                                               \
            self->tail = temp;                                                                               \
            self->len = size;                                                                                \
            if (self->tail != NULL) {                                                                        \
                self->tail->next = self->head;                                                               \
                LOG_TRACE("%s: tail relinked to head", __func__);                                            \
            }                                                                                                \
            LOG_TRACE("%s: created size=%d", __func__, size);                                                \
            *out_self = self;                                                                                \
            return ERR_NONE;                                                                                 \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Insert value at index. Valid indices are 0 through len.                                          \
            Time: O(n) worst case.                                                                           \
            Space: O(1) auxiliary; O(1) for the newly allocated node.                                        \
        */                                                                                                   \
        static inline Error NAME##_SCLL_insert(NAME##_SCLL* self, int index, TYPE value) {                   \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            if (index < 0 || self->len < index) {                                                            \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, index);           \
                return ERR_OUT_OF_BOUND;                                                                     \
            }                                                                                                \
            NAME##_SCLLNode* new_node = (NAME##_SCLLNode*)malloc(sizeof(NAME##_SCLLNode));                   \
            if (new_node == NULL) {                                                                          \
                LOG_ERROR("%s: allocation failed", __func__);                                                \
                return ERR_ALLOC_FAILED;                                                                     \
            }                                                                                                \
            new_node->value = value;                                                                         \
            if (index == 0) {                                                                                \
                new_node->next = self->head;                                                                 \
                self->head = new_node;                                                                       \
                if (self->tail == NULL) {                                                                    \
                    self->tail = new_node;                                                                   \
                }                                                                                            \
                self->tail->next = new_node;                                                                 \
                LOG_TRACE("%s: tail relinked to head", __func__);                                            \
            } else if (index == self->len) {                                                                 \
                new_node->next = self->head;                                                                 \
                self->tail->next = new_node;                                                                 \
                self->tail = new_node;                                                                       \
                LOG_TRACE("%s: tail relinked to head", __func__);                                            \
            } else {                                                                                         \
                NAME##_SCLLNode* temp = self->head;                                                          \
                for (int i = 0; i < index - 1; i++) {                                                        \
                    temp = temp->next;                                                                       \
                }                                                                                            \
                new_node->next = temp->next;                                                                 \
                temp->next = new_node;                                                                       \
            }                                                                                                \
            self->len += 1;                                                                                  \
            LOG_TRACE("%s: inserted at index=%d, len=%d", __func__, index, self->len);                       \
            return ERR_NONE;                                                                                 \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Insert value at the head of the list.                                                            \
            Time: O(1).                                                                                      \
            Space: O(1) for the newly allocated node.                                                        \
        */                                                                                                   \
        static inline Error NAME##_SCLL_insertHead(NAME##_SCLL* self, TYPE value) {                          \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            return NAME##_SCLL_insert(self, 0, value);                                                       \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Insert value at the tail of the list.                                                            \
            Time: O(1), using the stored tail pointer.                                                       \
            Space: O(1) for the newly allocated node.                                                        \
        */                                                                                                   \
        static inline Error NAME##_SCLL_insertTail(NAME##_SCLL* self, TYPE value) {                          \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            return NAME##_SCLL_insert(self, self->len, value);                                               \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Remove the node at index and optionally copy its value to out.                                   \
            Time: O(n) worst case.                                                                           \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline Error NAME##_SCLL_delete(NAME##_SCLL* self, int index, TYPE* out) {                    \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            if (index < 0 || self->len <= index) {                                                           \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, index);           \
                return ERR_OUT_OF_BOUND;                                                                     \
            }                                                                                                \
            NAME##_SCLLNode *temp, *node_to_free;                                                            \
            if (self->len == 1) {                                                                            \
                node_to_free = self->head;                                                                   \
                self->head = self->tail = NULL;                                                              \
            } else if (index == 0) {                                                                         \
                node_to_free = self->head;                                                                   \
                self->head = node_to_free->next;                                                             \
                self->tail->next = self->head;                                                               \
                LOG_TRACE("%s: tail relinked to head", __func__);                                            \
            } else {                                                                                         \
                temp = self->head;                                                                           \
                for (int i = 0; i < index - 1; i++) {                                                        \
                    temp = temp->next;                                                                       \
                }                                                                                            \
                node_to_free = temp->next;                                                                   \
                temp->next = node_to_free->next;                                                             \
                if (index == self->len - 1) {                                                                \
                    self->tail = temp;                                                                       \
                }                                                                                            \
                self->tail->next = self->head;                                                               \
                LOG_TRACE("%s: tail relinked to head", __func__);                                            \
            }                                                                                                \
            self->len -= 1;                                                                                  \
            if (out != NULL) {                                                                               \
                *out = node_to_free->value;                                                                  \
            }                                                                                                \
            free(node_to_free);                                                                              \
            LOG_TRACE("%s: deleted index=%d, len=%d", __func__, index, self->len);                           \
            return ERR_NONE;                                                                                 \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Remove the head node and optionally copy its value to out.                                       \
            Time: O(1).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline Error NAME##_SCLL_deleteHead(NAME##_SCLL* self, TYPE* out) {                           \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            return NAME##_SCLL_delete(self, 0, out);                                                         \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Remove the tail node and optionally copy its value to out.                                       \
            Time: O(n) for singly linked variants; O(1) for doubly linked variants.                          \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline Error NAME##_SCLL_deleteTail(NAME##_SCLL* self, TYPE* out) {                           \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            return NAME##_SCLL_delete(self, self->len - 1, out);                                             \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Reverse the linked list in place without allocating nodes.                                       \
            Time: O(n).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline void NAME##_SCLL_reverse(NAME##_SCLL* self) {                                          \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                            \
                return;                                                                                      \
            }                                                                                                \
            NAME##_SCLLNode *prev_node, *curr_node, *next_node;                                              \
            prev_node = self->tail;                                                                          \
            curr_node = next_node = self->head;                                                              \
            for (int i = 0; i < self->len; i++) {                                                            \
                next_node = next_node->next;                                                                 \
                curr_node->next = prev_node;                                                                 \
                prev_node = curr_node;                                                                       \
                curr_node = next_node;                                                                       \
            }                                                                                                \
            self->tail = self->head;                                                                         \
            self->head = prev_node;                                                                          \
            LOG_TRACE("%s: reversed len=%d", __func__, self->len);                                           \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Return the number of nodes, or -1 when self is NULL.                                             \
            Time: O(1).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline int NAME##_SCLL_len(NAME##_SCLL* self) { return self == NULL ? -1 : self->len; }       \
                                                                                                             \
        /**                                                                                                  \
            Read the head value without removing it. out may be NULL.                                        \
            Time: O(1).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline Error NAME##_SCLL_peekHead(NAME##_SCLL* self, TYPE* out) {                             \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            if (self->len == 0) {                                                                            \
                LOG_ERROR("%s: empty, nothing to peek", __func__);                                           \
                return ERR_EMPTY;                                                                            \
            }                                                                                                \
            if (out != NULL) *out = self->head->value;                                                       \
            return ERR_NONE;                                                                                 \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Read the tail value without removing it. out may be NULL.                                        \
            Time: O(1).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline Error NAME##_SCLL_peekTail(NAME##_SCLL* self, TYPE* out) {                             \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            if (self->len == 0) {                                                                            \
                LOG_ERROR("%s: empty, nothing to peek", __func__);                                           \
                return ERR_EMPTY;                                                                            \
            }                                                                                                \
            if (out != NULL) *out = self->tail->value;                                                       \
            return ERR_NONE;                                                                                 \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Visit nodes from head to tail and invoke callback(value, index, user_data); \                    \
            stop when the callback returns 0.\                                                               \
            Time: O(n) worst case, excluding callback work.\                                                 \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline void NAME##_SCLL_forEach(                                                              \
            NAME##_SCLL* self, int (*callback)(TYPE, int, void*), void* user_data) {                         \
            if (callback == NULL || self == NULL) return;                                                    \
            NAME##_SCLLNode* temp = self->head;                                                              \
            for (int i = 0; i < self->len; i++) {                                                            \
                LOG_TRACE("%s: visiting index %d", __func__, i);                                             \
                if (!callback(temp->value, i, user_data)) {                                                  \
                    LOG_DEBUG("%s: callback stopped iteration at index %d", __func__, i);                    \
                    break;                                                                                   \
                }                                                                                            \
                temp = temp->next;                                                                           \
            }                                                                                                \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Free all list nodes and the list wrapper.                                                        \
            Time: O(n).                                                                                      \
            Space: O(1) auxiliary.                                                                           \
        */                                                                                                   \
        static inline void NAME##_SCLL_free(NAME##_SCLL* self) {                                             \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                            \
                return;                                                                                      \
            }                                                                                                \
            LOG_TRACE("%s: freed len=%d", __func__, self->len);                                              \
            NAME##_SCLLNode* temp = self->head;                                                              \
            for (int i = 0; i < self->len; i++) {                                                            \
                NAME##_SCLLNode* to_free = temp;                                                             \
                temp = temp->next;                                                                           \
                free(to_free);                                                                               \
            }                                                                                                \
            free(self);                                                                                      \
        }

    #pragma endregion

    #pragma region DCLL

    /// Doubly Circular Linked List.
    #define DCLL(NAME, TYPE)                                                                                 \
        struct NAME##_DCLLNode {                                                                             \
            TYPE value;                                                                                      \
            struct NAME##_DCLLNode* prev;                                                                    \
            struct NAME##_DCLLNode* next;                                                                    \
        } typedef NAME##_DCLLNode;                                                                           \
                                                                                                             \
        struct NAME##_DCLL {                                                                                 \
            int len;                                                                                         \
            NAME##_DCLLNode* head;                                                                           \
            NAME##_DCLLNode* tail;                                                                           \
        } typedef NAME##_DCLL;                                                                               \
                                                                                                             \
        /**                                                                                                  \
            Create a linked list and copy the supplied initial values into newly allocated nodes.            \
            Time: O(n).                                                                                      \
            Space: O(n) for n nodes.                                                                         \
        */                                                                                                   \
        static inline Error NAME##_DCLL_init(NAME##_DCLL** out_self, TYPE arr[], int size) {                 \
            if (out_self == NULL || size < 0 || (size > 0 && arr == NULL)) {                                 \
                LOG_ERROR("%s: invalid argument (out_self=%p size=%d)", __func__, (void*)out_self, size);    \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            NAME##_DCLL* self = (NAME##_DCLL*)malloc(sizeof(NAME##_DCLL));                                   \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: allocation failed", __func__);                                                \
                return ERR_ALLOC_FAILED;                                                                     \
            }                                                                                                \
            NAME##_DCLLNode *head, *new_node, *temp;                                                         \
            head = temp = NULL;                                                                              \
            for (int i = 0; i < size; i++) {                                                                 \
                new_node = (NAME##_DCLLNode*)malloc(sizeof(NAME##_DCLLNode));                                \
                if (new_node == NULL) {                                                                      \
                    LOG_ERROR("%s: node %d of %d failed, freeing %d built nodes", __func__, i + 1, size, i); \
                    temp = head;                                                                             \
                    while (temp != NULL) {                                                                   \
                        new_node = temp;                                                                     \
                        temp = temp->next;                                                                   \
                        free(new_node);                                                                      \
                    }                                                                                        \
                    free(self);                                                                              \
                    return ERR_ALLOC_FAILED;                                                                 \
                }                                                                                            \
                new_node->value = arr[i];                                                                    \
                new_node->prev = temp;                                                                       \
                new_node->next = NULL;                                                                       \
                if (head == NULL) {                                                                          \
                    head = temp = new_node;                                                                  \
                } else {                                                                                     \
                    temp->next = new_node;                                                                   \
                    temp = new_node;                                                                         \
                }                                                                                            \
            }                                                                                                \
            self->head = head;                                                                               \
            self->tail = temp;                                                                               \
            self->len = size;                                                                                \
            if (self->head != NULL) {                                                                        \
                self->head->prev = self->tail;                                                               \
                self->tail->next = self->head;                                                               \
                LOG_TRACE("%s: tail relinked to head", __func__);                                            \
            }                                                                                                \
            LOG_TRACE("%s: created size=%d", __func__, size);                                                \
            *out_self = self;                                                                                \
            return ERR_NONE;                                                                                 \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Insert value at index. Valid indices are 0 through len.                                          \
            Time: O(min(i, n - i)).                                                                          \
            Space: O(1) auxiliary; O(1) for the newly allocated node.                                        \
        */                                                                                                   \
        static inline Error NAME##_DCLL_insert(NAME##_DCLL* self, int index, TYPE value) {                   \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            if (index < 0 || self->len < index) {                                                            \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, index);           \
                return ERR_OUT_OF_BOUND;                                                                     \
            }                                                                                                \
            NAME##_DCLLNode* new_node = (NAME##_DCLLNode*)malloc(sizeof(NAME##_DCLLNode));                   \
            if (new_node == NULL) {                                                                          \
                LOG_ERROR("%s: allocation failed", __func__);                                                \
                return ERR_ALLOC_FAILED;                                                                     \
            }                                                                                                \
            new_node->value = value;                                                                         \
            if (self->len == 0) {                                                                            \
                new_node->next = new_node;                                                                   \
                new_node->prev = new_node;                                                                   \
                self->head = self->tail = new_node;                                                          \
            } else if (index == 0) {                                                                         \
                new_node->prev = self->tail;                                                                 \
                new_node->next = self->head;                                                                 \
                self->head->prev = new_node;                                                                 \
                self->tail->next = new_node;                                                                 \
                self->head = new_node;                                                                       \
                LOG_TRACE("%s: tail relinked to head", __func__);                                            \
            } else if (index == self->len) {                                                                 \
                new_node->prev = self->tail;                                                                 \
                new_node->next = self->head;                                                                 \
                self->head->prev = new_node;                                                                 \
                self->tail->next = new_node;                                                                 \
                self->tail = new_node;                                                                       \
                LOG_TRACE("%s: tail relinked to head", __func__);                                            \
            } else {                                                                                         \
                if (index - 1 <= self->len - index) {                                                        \
                    LOG_TRACE("%s: walking from head", __func__);                                            \
                    NAME##_DCLLNode* temp = self->head;                                                      \
                    for (int i = 0; i < index - 1; i++) {                                                    \
                        temp = temp->next;                                                                   \
                    }                                                                                        \
                    new_node->prev = temp;                                                                   \
                    new_node->next = temp->next;                                                             \
                    temp->next->prev = new_node;                                                             \
                    temp->next = new_node;                                                                   \
                } else {                                                                                     \
                    LOG_TRACE("%s: walking from tail", __func__);                                            \
                    NAME##_DCLLNode* temp = self->tail;                                                      \
                    for (int i = 0; i < self->len - index - 1; i++) {                                        \
                        temp = temp->prev;                                                                   \
                    }                                                                                        \
                    new_node->next = temp;                                                                   \
                    new_node->prev = temp->prev;                                                             \
                    temp->prev->next = new_node;                                                             \
                    temp->prev = new_node;                                                                   \
                }                                                                                            \
            }                                                                                                \
            self->len += 1;                                                                                  \
            LOG_TRACE("%s: inserted at index=%d, len=%d", __func__, index, self->len);                       \
            return ERR_NONE;                                                                                 \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Insert value at the head of the list.                                                            \
            Time: O(1).                                                                                      \
            Space: O(1) for the newly allocated node.                                                        \
        */                                                                                                   \
        static inline Error NAME##_DCLL_insertHead(NAME##_DCLL* self, TYPE value) {                          \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            return NAME##_DCLL_insert(self, 0, value);                                                       \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Insert value at the tail of the list.                                                            \
            Time: O(1), using the stored tail pointer.                                                       \
            Space: O(1) for the newly allocated node.                                                        \
        */                                                                                                   \
        static inline Error NAME##_DCLL_insertTail(NAME##_DCLL* self, TYPE value) {                          \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            return NAME##_DCLL_insert(self, self->len, value);                                               \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Remove the node at index and optionally copy its value to out.                                   \
            Time: O(min(i, n - i)).                                                                          \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline Error NAME##_DCLL_delete(NAME##_DCLL* self, int index, TYPE* out) {                    \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            if (index < 0 || self->len <= index) {                                                           \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, self->len, index);           \
                return ERR_OUT_OF_BOUND;                                                                     \
            }                                                                                                \
            NAME##_DCLLNode *temp, *node_to_free;                                                            \
            if (self->len == 1) {                                                                            \
                node_to_free = self->head;                                                                   \
                self->head = self->tail = NULL;                                                              \
            } else if (index == 0) {                                                                         \
                node_to_free = self->head;                                                                   \
                self->head = node_to_free->next;                                                             \
                self->head->prev = self->tail;                                                               \
                self->tail->next = self->head;                                                               \
                LOG_TRACE("%s: tail relinked to head", __func__);                                            \
            } else if (index == self->len - 1) {                                                             \
                node_to_free = self->tail;                                                                   \
                self->tail = node_to_free->prev;                                                             \
                self->tail->next = self->head;                                                               \
                self->head->prev = self->tail;                                                               \
                LOG_TRACE("%s: tail relinked to head", __func__);                                            \
            } else {                                                                                         \
                if (index <= self->len - index - 1) {                                                        \
                    LOG_TRACE("%s: walking from head", __func__);                                            \
                    temp = self->head;                                                                       \
                    for (int i = 0; i < index - 1; i++) {                                                    \
                        temp = temp->next;                                                                   \
                    }                                                                                        \
                    node_to_free = temp->next;                                                               \
                    temp->next = temp->next->next;                                                           \
                    temp->next->prev = temp;                                                                 \
                } else {                                                                                     \
                    LOG_TRACE("%s: walking from tail", __func__);                                            \
                    temp = self->tail;                                                                       \
                    for (int i = 0; i < self->len - index - 2; i++) {                                        \
                        temp = temp->prev;                                                                   \
                    }                                                                                        \
                    node_to_free = temp->prev;                                                               \
                    temp->prev = temp->prev->prev;                                                           \
                    temp->prev->next = temp;                                                                 \
                }                                                                                            \
            }                                                                                                \
            self->len -= 1;                                                                                  \
            if (out != NULL) {                                                                               \
                *out = node_to_free->value;                                                                  \
            }                                                                                                \
            free(node_to_free);                                                                              \
            LOG_TRACE("%s: deleted index=%d, len=%d", __func__, index, self->len);                           \
            return ERR_NONE;                                                                                 \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Remove the head node and optionally copy its value to out.                                       \
            Time: O(1).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline Error NAME##_DCLL_deleteHead(NAME##_DCLL* self, TYPE* out) {                           \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            return NAME##_DCLL_delete(self, 0, out);                                                         \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Remove the tail node and optionally copy its value to out.                                       \
            Time: O(1).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline Error NAME##_DCLL_deleteTail(NAME##_DCLL* self, TYPE* out) {                           \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            return NAME##_DCLL_delete(self, self->len - 1, out);                                             \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Reverse the linked list in place without allocating nodes.                                       \
            Time: O(n).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline void NAME##_DCLL_reverse(NAME##_DCLL* self) {                                          \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                            \
                return;                                                                                      \
            }                                                                                                \
            NAME##_DCLLNode *curr_node, *next_node;                                                          \
            curr_node = self->head;                                                                          \
            for (int i = 0; i < self->len; i++) {                                                            \
                next_node = curr_node->next;                                                                 \
                curr_node->next = curr_node->prev;                                                           \
                curr_node->prev = next_node;                                                                 \
                curr_node = next_node;                                                                       \
            }                                                                                                \
            curr_node = self->tail;                                                                          \
            self->tail = self->head;                                                                         \
            self->head = curr_node;                                                                          \
            LOG_TRACE("%s: reversed len=%d", __func__, self->len);                                           \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Return the number of nodes, or -1 when self is NULL.                                             \
            Time: O(1).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline int NAME##_DCLL_len(NAME##_DCLL* self) { return self == NULL ? -1 : self->len; }       \
                                                                                                             \
        /**                                                                                                  \
            Read the head value without removing it. out may be NULL.                                        \
            Time: O(1).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline Error NAME##_DCLL_peekHead(NAME##_DCLL* self, TYPE* out) {                             \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            if (self->len == 0) {                                                                            \
                LOG_ERROR("%s: empty, nothing to peek", __func__);                                           \
                return ERR_EMPTY;                                                                            \
            }                                                                                                \
            if (out != NULL) *out = self->head->value;                                                       \
            return ERR_NONE;                                                                                 \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Read the tail value without removing it. out may be NULL.                                        \
            Time: O(1).                                                                                      \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline Error NAME##_DCLL_peekTail(NAME##_DCLL* self, TYPE* out) {                             \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL", __func__);                                                     \
                return ERR_INVALID_ARGUMENT;                                                                 \
            }                                                                                                \
            if (self->len == 0) {                                                                            \
                LOG_ERROR("%s: empty, nothing to peek", __func__);                                           \
                return ERR_EMPTY;                                                                            \
            }                                                                                                \
            if (out != NULL) *out = self->tail->value;                                                       \
            return ERR_NONE;                                                                                 \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Visit nodes from head to tail and invoke callback(value, index, user_data);\                     \
            stop when the callback returns 0.\                                                               \
            Time: O(n) worst case, excluding callback work.\                                                 \
            Space: O(1).                                                                                     \
        */                                                                                                   \
        static inline void NAME##_DCLL_forEach(                                                              \
            NAME##_DCLL* self, int (*callback)(TYPE, int, void*), void* user_data) {                         \
            if (callback == NULL || self == NULL) return;                                                    \
            NAME##_DCLLNode* temp = self->head;                                                              \
            for (int i = 0; i < self->len; i++) {                                                            \
                LOG_TRACE("%s: visiting index %d", __func__, i);                                             \
                if (!callback(temp->value, i, user_data)) {                                                  \
                    LOG_DEBUG("%s: callback stopped iteration at index %d", __func__, i);                    \
                    break;                                                                                   \
                }                                                                                            \
                temp = temp->next;                                                                           \
            }                                                                                                \
        }                                                                                                    \
                                                                                                             \
        /**                                                                                                  \
            Free all list nodes and the list wrapper.                                                        \
            Time: O(n).                                                                                      \
            Space: O(1) auxiliary.                                                                           \
        */                                                                                                   \
        static inline void NAME##_DCLL_free(NAME##_DCLL* self) {                                             \
            if (self == NULL) {                                                                              \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                            \
                return;                                                                                      \
            }                                                                                                \
            LOG_TRACE("%s: freed len=%d", __func__, self->len);                                              \
            NAME##_DCLLNode* temp = self->head;                                                              \
            for (int i = 0; i < self->len; i++) {                                                            \
                NAME##_DCLLNode* to_free = temp;                                                             \
                temp = temp->next;                                                                           \
                free(to_free);                                                                               \
            }                                                                                                \
            free(self);                                                                                      \
        }

    #pragma endregion

#endif

#if defined(NeedStack) && !defined(StackBuilder)

    /**
        Stack with a selected fixed-array or linked-list implementation.
        NAME: Name of the generated Stack type.
        TYPE: Type stored in the stack.
        IMP: Array for fixed-capacity storage, or LL for linked storage.
        N: Positive compile-time capacity when IMP is Array; unused by LL.
        Complexity: push, pop, and peek are O(1); freeing a linked stack is O(n).
    */
    #define StackBuilder(NAME, TYPE, IMP, N) Stack(NAME, TYPE, IMP, N)

    #pragma region Stack

    #define Stack(NAME, TYPE, IMP, N)                                                               \
        Stack##IMP(NAME, TYPE, N)                                                                   \
                                                                                                    \
            struct NAME##_Stack {                                                                   \
            NAME##_Stack##IMP* stack;                                                               \
        } typedef NAME##_Stack;                                                                     \
                                                                                                    \
        /**                                                                                         \
            Create a stack wrapper and initialize the selected array or linked-list implementation. \
            Time: O(1).                                                                             \
            Space: O(N) for StackArray capacity N; O(1) initial storage for StackLL.                \
        */                                                                                          \
        static inline Error NAME##_Stack_init(NAME##_Stack** out_self) {                            \
            if (out_self == NULL) {                                                                 \
                LOG_ERROR("%s: out_self is NULL", __func__);                                        \
                return ERR_INVALID_ARGUMENT;                                                        \
            }                                                                                       \
            Error err = ERR_NONE;                                                                   \
            NAME##_Stack* self = (NAME##_Stack*)malloc(sizeof(NAME##_Stack));                       \
            if (self == NULL) {                                                                     \
                LOG_ERROR("%s: allocation failed", __func__);                                       \
                return ERR_ALLOC_FAILED;                                                            \
            }                                                                                       \
            TRY_GO(NAME##_Stack##IMP##_init(&self->stack));                                         \
            LOG_INFO("%s: created impl=%s", __func__, #IMP);                                        \
            *out_self = self;                                                                       \
            return err;                                                                             \
        cleanup:                                                                                    \
            LOG_DEBUG("%s: rolled back, wrapper freed (err=%d)", __func__, err);                    \
            free(self);                                                                             \
            return err;                                                                             \
        }                                                                                           \
                                                                                                    \
        /**                                                                                         \
            Push value onto the selected stack implementation.                                      \
            Time: O(1).                                                                             \
            Space: O(1) auxiliary; StackLL allocates one node.                                      \
        */                                                                                          \
        static inline Error NAME##_Stack_push(NAME##_Stack* self, TYPE value) {                     \
            if (self == NULL) {                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                            \
                return ERR_INVALID_ARGUMENT;                                                        \
            }                                                                                       \
            return NAME##_Stack##IMP##_push(self->stack, value);                                    \
        }                                                                                           \
                                                                                                    \
        /**                                                                                         \
            Pop the top value from the selected stack implementation. out may be NULL.              \
            Time: O(1).                                                                             \
            Space: O(1).                                                                            \
        */                                                                                          \
        static inline Error NAME##_Stack_pop(NAME##_Stack* self, TYPE* out) {                       \
            if (self == NULL) {                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                            \
                return ERR_INVALID_ARGUMENT;                                                        \
            }                                                                                       \
            return NAME##_Stack##IMP##_pop(self->stack, out);                                       \
        }                                                                                           \
                                                                                                    \
        /**                                                                                         \
            Read the top value without removing it. out may be NULL.                                \
            Time: O(1).                                                                             \
            Space: O(1).                                                                            \
        */                                                                                          \
        static inline Error NAME##_Stack_peek(NAME##_Stack* self, TYPE* out) {                      \
            if (self == NULL) {                                                                     \
                LOG_ERROR("%s: self is NULL", __func__);                                            \
                return ERR_INVALID_ARGUMENT;                                                        \
            }                                                                                       \
            return NAME##_Stack##IMP##_peek(self->stack, out);                                      \
        }                                                                                           \
                                                                                                    \
        /**                                                                                         \
            Release the stack wrapper and its selected backing implementation.                      \
            Time: O(1) for Array; O(n) for LL.                                                      \
            Space: O(1) auxiliary.                                                                  \
        */                                                                                          \
        static inline void NAME##_Stack_free(NAME##_Stack* self) {                                  \
            if (self == NULL) {                                                                     \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                   \
                return;                                                                             \
            }                                                                                       \
            LOG_INFO("%s: freed", __func__);                                                        \
            NAME##_Stack##IMP##_free(self->stack);                                                  \
            free(self);                                                                             \
        }

    #pragma endregion

    #pragma region StackArray

    /// Stack using array of size N.
    #define StackArray(NAME, TYPE, N)                                                             \
        _Static_assert((N) > 0, "StackArray capacity N must be positive");                        \
                                                                                                  \
        struct NAME##_StackArray {                                                                \
            TYPE list[N];                                                                         \
            int len;                                                                              \
        } typedef NAME##_StackArray;                                                              \
                                                                                                  \
        /**                                                                                       \
            Create an empty fixed-capacity stack with capacity N.                                 \
            Time: O(1).                                                                           \
            Space: O(N) for the inline array stored in the stack object.                          \
        */                                                                                        \
        static inline Error NAME##_StackArray_init(NAME##_StackArray** out_self) {                \
            if (out_self == NULL) {                                                               \
                LOG_ERROR("%s: out_self is NULL", __func__);                                      \
                return ERR_INVALID_ARGUMENT;                                                      \
            }                                                                                     \
            NAME##_StackArray* self = (NAME##_StackArray*)malloc(sizeof(NAME##_StackArray));      \
            if (self == NULL) {                                                                   \
                LOG_ERROR("%s: allocation failed", __func__);                                     \
                return ERR_ALLOC_FAILED;                                                          \
            }                                                                                     \
            self->len = 0;                                                                        \
            LOG_DEBUG("%s: created capacity=%d", __func__, (N));                                  \
            *out_self = self;                                                                     \
            return ERR_NONE;                                                                      \
        }                                                                                         \
                                                                                                  \
        /**                                                                                       \
            Push value onto the stack; return ERR_OVERFLOW when all N slots are occupied.         \
            Time: O(1).                                                                           \
            Space: O(1).                                                                          \
        */                                                                                        \
        static inline Error NAME##_StackArray_push(NAME##_StackArray* self, TYPE value) {         \
            if (self == NULL) {                                                                   \
                LOG_ERROR("%s: self is NULL", __func__);                                          \
                return ERR_INVALID_ARGUMENT;                                                      \
            }                                                                                     \
            if (self->len == (N)) {                                                               \
                LOG_WARN("%s: capacity=%d is full, value rejected", __func__, (N));               \
                return ERR_OVERFLOW;                                                              \
            }                                                                                     \
            self->list[self->len] = value;                                                        \
            self->len += 1;                                                                       \
            LOG_TRACE("%s: len=%d/%d", __func__, self->len, (N));                                 \
            return ERR_NONE;                                                                      \
        }                                                                                         \
                                                                                                  \
        /**                                                                                       \
            Remove the top value and optionally write it to out. Return ERR_UNDERFLOW when empty. \
            Time: O(1).                                                                           \
            Space: O(1).                                                                          \
        */                                                                                        \
        static inline Error NAME##_StackArray_pop(NAME##_StackArray* self, TYPE* out) {           \
            if (self == NULL) {                                                                   \
                LOG_ERROR("%s: self is NULL", __func__);                                          \
                return ERR_INVALID_ARGUMENT;                                                      \
            }                                                                                     \
            if (self->len == 0) {                                                                 \
                LOG_WARN("%s: underflow, container is empty", __func__);                          \
                return ERR_UNDERFLOW;                                                             \
            }                                                                                     \
            self->len -= 1;                                                                       \
            if (out != NULL) {                                                                    \
                *out = self->list[self->len];                                                     \
            }                                                                                     \
            LOG_TRACE("%s: len=%d/%d", __func__, self->len, (N));                                 \
            return ERR_NONE;                                                                      \
        }                                                                                         \
                                                                                                  \
        /**                                                                                       \
            Read the top value without removing it. out may be NULL; return ERR_EMPTY when empty. \
            Time: O(1).                                                                           \
            Space: O(1).                                                                          \
        */                                                                                        \
        static inline Error NAME##_StackArray_peek(NAME##_StackArray* self, TYPE* out) {          \
            if (self == NULL) {                                                                   \
                LOG_ERROR("%s: self is NULL", __func__);                                          \
                return ERR_INVALID_ARGUMENT;                                                      \
            }                                                                                     \
            if (self->len == 0) {                                                                 \
                LOG_WARN("%s: container is empty, nothing to peek", __func__);                    \
                return ERR_EMPTY;                                                                 \
            }                                                                                     \
            if (out != NULL) {                                                                    \
                *out = self->list[self->len - 1];                                                 \
            }                                                                                     \
            return ERR_NONE;                                                                      \
        }                                                                                         \
                                                                                                  \
        /**                                                                                       \
            Free the stack object containing the fixed-size array.                                \
            Time: O(1).                                                                           \
            Space: O(1).                                                                          \
        */                                                                                        \
        static inline void NAME##_StackArray_free(NAME##_StackArray* self) {                      \
            if (self == NULL) {                                                                   \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                 \
                return;                                                                           \
            }                                                                                     \
            LOG_DEBUG("%s: freed len=%d", __func__, self->len);                                   \
            free(self);                                                                           \
        }

    #pragma endregion

    #pragma region StackLL

    /// Stack using Singly Linked List.
    #define StackLL(NAME, TYPE, N)                                                      \
        LLBuilder(NAME, TYPE, S)                                                        \
                                                                                        \
            struct NAME##_StackLL {                                                     \
            NAME##_LL* list;                                                            \
        } typedef NAME##_StackLL;                                                       \
                                                                                        \
        /**                                                                             \
            Create an empty stack backed by a singly linked list.                       \
            Time: O(1).                                                                 \
            Space: O(1) initial storage.                                                \
        */                                                                              \
        static inline Error NAME##_StackLL_init(NAME##_StackLL** out_self) {            \
            if (out_self == NULL) {                                                     \
                LOG_ERROR("%s: out_self is NULL", __func__);                            \
                return ERR_INVALID_ARGUMENT;                                            \
            }                                                                           \
            Error err = ERR_NONE;                                                       \
            NAME##_StackLL* self = (NAME##_StackLL*)malloc(sizeof(NAME##_StackLL));     \
            if (self == NULL) {                                                         \
                LOG_ERROR("%s: allocation failed", __func__);                           \
                return ERR_ALLOC_FAILED;                                                \
            }                                                                           \
            TRY_GO(NAME##_LL_init(&self->list, NULL, 0));                               \
            LOG_DEBUG("%s: created empty linked stack", __func__);                      \
            *out_self = self;                                                           \
            return err;                                                                 \
        cleanup:                                                                        \
            free(self);                                                                 \
            return err;                                                                 \
        }                                                                               \
                                                                                        \
        /**                                                                             \
            Insert a new node at the list head (the stack top).                         \
            Time: O(1).                                                                 \
            Space: O(1) for the new node.                                               \
        */                                                                              \
        static inline Error NAME##_StackLL_push(NAME##_StackLL* self, TYPE value) {     \
            if (self == NULL) {                                                         \
                LOG_ERROR("%s: self is NULL", __func__);                                \
                return ERR_INVALID_ARGUMENT;                                            \
            }                                                                           \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));   \
            return NAME##_LL_insertHead(self->list, value);                             \
        }                                                                               \
                                                                                        \
        /**                                                                             \
            Remove the list head (the stack top) and optionally write its value to out. \
            Time: O(1).                                                                 \
            Space: O(1).                                                                \
        */                                                                              \
        static inline Error NAME##_StackLL_pop(NAME##_StackLL* self, TYPE* out) {       \
            if (self == NULL) {                                                         \
                LOG_ERROR("%s: self is NULL", __func__);                                \
                return ERR_INVALID_ARGUMENT;                                            \
            }                                                                           \
            if (NAME##_LL_len(self->list) == 0) {                                       \
                LOG_WARN("%s: underflow, container is empty", __func__);                \
                return ERR_UNDERFLOW;                                                   \
            }                                                                           \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));   \
            return NAME##_LL_deleteHead(self->list, out);                               \
        }                                                                               \
                                                                                        \
        /**                                                                             \
            Read the list head (the stack top) without removing it. out may be NULL.    \
            Time: O(1).                                                                 \
            Space: O(1).                                                                \
        */                                                                              \
        static inline Error NAME##_StackLL_peek(NAME##_StackLL* self, TYPE* out) {      \
            if (self == NULL) {                                                         \
                LOG_ERROR("%s: self is NULL", __func__);                                \
                return ERR_INVALID_ARGUMENT;                                            \
            }                                                                           \
            if (NAME##_LL_len(self->list) == 0) {                                       \
                LOG_WARN("%s: container is empty, nothing to peek", __func__);          \
                return ERR_EMPTY;                                                       \
            }                                                                           \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));   \
            TRY(NAME##_LL_peekHead(self->list, out));                                   \
            return ERR_NONE;                                                            \
        }                                                                               \
                                                                                        \
        /**                                                                             \
            Free all stack nodes and the stack wrapper.                                 \
            Time: O(n).                                                                 \
            Space: O(1) auxiliary.                                                      \
        */                                                                              \
        static inline void NAME##_StackLL_free(NAME##_StackLL* self) {                  \
            if (self == NULL) {                                                         \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                       \
                return;                                                                 \
            }                                                                           \
            LOG_DEBUG("%s: freeing linked stack", __func__);                            \
            NAME##_LL_free(self->list);                                                 \
            free(self);                                                                 \
        }

    #pragma endregion

#endif

#if defined(NeedQueue) && !defined(QueueBuilder)

    /**
        Queue/deque with a selected fixed-array or linked implementation.
        NAME: Name of the generated Queue type.
        TYPE: Type stored in the queue.
        IMP: Array (fixed circular buffer), LL (singly linked queue), or DE (doubly linked deque).
        N: Positive compile-time capacity when IMP is Array; unused by linked variants.
        Complexity: standard enqueue/dequeue/peek operations are O(1); QueueLL rear deletion is O(n).
    */
    #define QueueBuilder(NAME, TYPE, IMP, N) Queue(NAME, TYPE, IMP, N)

    #pragma region Queue

    #define Queue(NAME, TYPE, IMP, N)                                                                      \
        Queue##IMP(NAME, TYPE, N)                                                                          \
                                                                                                           \
            struct NAME##_Queue {                                                                          \
            NAME##_Queue##IMP* queue;                                                                      \
        } typedef NAME##_Queue;                                                                            \
                                                                                                           \
        /**                                                                                                \
            Create a queue wrapper and initialize the selected Array, LL, or DE implementation.            \
            Time: O(1).                                                                                    \
            Space: O(N) for QueueArray capacity N; O(1) initial storage for linked variants.               \
        */                                                                                                 \
        static inline Error NAME##_Queue_init(NAME##_Queue** out_self) {                                   \
            if (out_self == NULL) {                                                                        \
                LOG_ERROR("%s: out_self is NULL", __func__);                                               \
                return ERR_INVALID_ARGUMENT;                                                               \
            }                                                                                              \
            Error err = ERR_NONE;                                                                          \
            NAME##_Queue* self = (NAME##_Queue*)malloc(sizeof(NAME##_Queue));                              \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: allocation failed", __func__);                                              \
                return ERR_ALLOC_FAILED;                                                                   \
            }                                                                                              \
            TRY_GO(NAME##_Queue##IMP##_init(&self->queue));                                                \
            LOG_INFO("%s: created impl=%s", __func__, #IMP);                                               \
            *out_self = self;                                                                              \
            return err;                                                                                    \
        cleanup:                                                                                           \
            LOG_DEBUG("%s: rolled back, wrapper freed (err=%d)", __func__, err);                           \
            free(self);                                                                                    \
            return err;                                                                                    \
        }                                                                                                  \
                                                                                                           \
        /**                                                                                                \
            Insert value at the front using the selected implementation.                                   \
            Time: O(1).                                                                                    \
            Space: O(1) auxiliary; linked variants allocate one node.                                      \
        */                                                                                                 \
        static inline Error NAME##_Queue_enqueueFront(NAME##_Queue* self, TYPE value) {                    \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                               \
            }                                                                                              \
            return NAME##_Queue##IMP##_enqueueFront(self->queue, value);                                   \
        }                                                                                                  \
                                                                                                           \
        /**                                                                                                \
            Insert value at the rear using the selected implementation.                                    \
            Time: O(1).                                                                                    \
            Space: O(1) auxiliary; linked variants allocate one node.                                      \
        */                                                                                                 \
        static inline Error NAME##_Queue_enqueueRear(NAME##_Queue* self, TYPE value) {                     \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                               \
            }                                                                                              \
            return NAME##_Queue##IMP##_enqueueRear(self->queue, value);                                    \
        }                                                                                                  \
                                                                                                           \
        /**                                                                                                \
            Insert value at the default rear end.                                                          \
            Time: O(1).                                                                                    \
            Space: O(1) auxiliary; linked variants allocate one node.                                      \
        */                                                                                                 \
        static inline Error NAME##_Queue_enqueue(NAME##_Queue* self, TYPE value) {                         \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                               \
            }                                                                                              \
            return NAME##_Queue##IMP##_enqueue(self->queue, value);                                        \
        }                                                                                                  \
                                                                                                           \
        /**                                                                                                \
            Remove the front value and optionally write it to out.                                         \
            Time: O(1).                                                                                    \
            Space: O(1).                                                                                   \
        */                                                                                                 \
        static inline Error NAME##_Queue_dequeueFront(NAME##_Queue* self, TYPE* out) {                     \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                               \
            }                                                                                              \
            return NAME##_Queue##IMP##_dequeueFront(self->queue, out);                                     \
        }                                                                                                  \
                                                                                                           \
        /**                                                                                                \
            Remove the rear value; QueueLL requires O(n) traversal, while QueueArray and QueueDE are O(1). \
            Time: O(n) for LL; O(1) for Array/DE.                                                          \
            Space: O(1).                                                                                   \
        */                                                                                                 \
        static inline Error NAME##_Queue_dequeueRear(NAME##_Queue* self, TYPE* out) {                      \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                               \
            }                                                                                              \
            return NAME##_Queue##IMP##_dequeueRear(self->queue, out);                                      \
        }                                                                                                  \
                                                                                                           \
        /**                                                                                                \
            Remove the default front value and optionally write it to out.                                 \
            Time: O(1).                                                                                    \
            Space: O(1).                                                                                   \
        */                                                                                                 \
        static inline Error NAME##_Queue_dequeue(NAME##_Queue* self, TYPE* out) {                          \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                               \
            }                                                                                              \
            return NAME##_Queue##IMP##_dequeue(self->queue, out);                                          \
        }                                                                                                  \
                                                                                                           \
        /**                                                                                                \
            Read the front value without removing it. out may be NULL.                                     \
            Time: O(1).                                                                                    \
            Space: O(1).                                                                                   \
        */                                                                                                 \
        static inline Error NAME##_Queue_peekFront(NAME##_Queue* self, TYPE* out) {                        \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                               \
            }                                                                                              \
            return NAME##_Queue##IMP##_peekFront(self->queue, out);                                        \
        }                                                                                                  \
                                                                                                           \
        /**                                                                                                \
            Read the rear value without removing it. out may be NULL.                                      \
            Time: O(1).                                                                                    \
            Space: O(1).                                                                                   \
        */                                                                                                 \
        static inline Error NAME##_Queue_peekRear(NAME##_Queue* self, TYPE* out) {                         \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                               \
            }                                                                                              \
            return NAME##_Queue##IMP##_peekRear(self->queue, out);                                         \
        }                                                                                                  \
                                                                                                           \
        /**                                                                                                \
            Read the default front value without removing it. out may be NULL.                             \
            Time: O(1).                                                                                    \
            Space: O(1).                                                                                   \
        */                                                                                                 \
        static inline Error NAME##_Queue_peek(NAME##_Queue* self, TYPE* out) {                             \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                               \
            }                                                                                              \
            return NAME##_Queue##IMP##_peek(self->queue, out);                                             \
        }                                                                                                  \
                                                                                                           \
        /**                                                                                                \
            Release the queue wrapper and its selected backing implementation.                             \
            Time: O(1) for Array; O(n) for linked variants.                                                \
            Space: O(1) auxiliary.                                                                         \
        */                                                                                                 \
        static inline void NAME##_Queue_free(NAME##_Queue* self) {                                         \
            if (self == NULL) {                                                                            \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                          \
                return;                                                                                    \
            }                                                                                              \
            LOG_INFO("%s: freed", __func__);                                                               \
            NAME##_Queue##IMP##_free(self->queue);                                                         \
            free(self);                                                                                    \
        }

    #pragma endregion

    #pragma region QueueArray

    /// Queue using array of size N.
    #define QueueArray(NAME, TYPE, N)                                                                \
        _Static_assert((N) > 0, "QueueArray capacity N must be positive");                           \
        struct NAME##_QueueArray {                                                                   \
            TYPE list[N];                                                                            \
            int front;                                                                               \
            int len;                                                                                 \
        } typedef NAME##_QueueArray;                                                                 \
                                                                                                     \
        /**                                                                                          \
            Translate a logical queue offset to its physical circular-buffer index.                  \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline int NAME##_QueueArray__at(NAME##_QueueArray* self, int off) {                  \
            int i = self->front + off;                                                               \
            return i >= (N) ? i - (N) : i;                                                           \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Create an empty fixed-capacity circular queue.                                           \
            Time: O(1).                                                                              \
            Space: O(N) for the inline array of capacity N.                                          \
        */                                                                                           \
        static inline Error NAME##_QueueArray_init(NAME##_QueueArray** out_self) {                   \
            if (out_self == NULL) {                                                                  \
                LOG_ERROR("%s: out_self is NULL", __func__);                                         \
                return ERR_INVALID_ARGUMENT;                                                         \
            }                                                                                        \
            NAME##_QueueArray* self = (NAME##_QueueArray*)malloc(sizeof(NAME##_QueueArray));         \
            if (self == NULL) {                                                                      \
                LOG_ERROR("%s: allocation failed", __func__);                                        \
                return ERR_ALLOC_FAILED;                                                             \
            }                                                                                        \
            self->front = 0;                                                                         \
            self->len = 0;                                                                           \
            LOG_DEBUG("%s: created capacity=%d", __func__, (N));                                     \
            *out_self = self;                                                                        \
            return ERR_NONE;                                                                         \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Insert value at the front, wrapping the front index when necessary.                      \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline Error NAME##_QueueArray_enqueueFront(NAME##_QueueArray* self, TYPE value) {    \
            if (self == NULL) {                                                                      \
                LOG_ERROR("%s: self is NULL", __func__);                                             \
                return ERR_INVALID_ARGUMENT;                                                         \
            }                                                                                        \
            if (self->len == (N)) {                                                                  \
                LOG_WARN("%s: capacity=%d is full, value rejected", __func__, (N));                  \
                return ERR_OVERFLOW;                                                                 \
            }                                                                                        \
            self->front = (self->front == 0) ? (N) - 1 : self->front - 1;                            \
            if (self->front == (N) - 1) LOG_DEBUG("%s: front wrapped to %d", __func__, self->front); \
            self->list[self->front] = value;                                                         \
            self->len += 1;                                                                          \
            LOG_TRACE("%s: len=%d/%d", __func__, self->len, (N));                                    \
            return ERR_NONE;                                                                         \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Insert value at the rear, wrapping the physical index when necessary.                    \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline Error NAME##_QueueArray_enqueueRear(NAME##_QueueArray* self, TYPE value) {     \
            if (self == NULL) {                                                                      \
                LOG_ERROR("%s: self is NULL", __func__);                                             \
                return ERR_INVALID_ARGUMENT;                                                         \
            }                                                                                        \
            if (self->len == (N)) {                                                                  \
                LOG_WARN("%s: capacity=%d is full, value rejected", __func__, (N));                  \
                return ERR_OVERFLOW;                                                                 \
            }                                                                                        \
            self->list[NAME##_QueueArray__at(self, self->len)] = value;                              \
            self->len += 1;                                                                          \
            LOG_TRACE("%s: len=%d/%d", __func__, self->len, (N));                                    \
            return ERR_NONE;                                                                         \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Insert value at the rear.                                                                \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline Error NAME##_QueueArray_enqueue(NAME##_QueueArray* self, TYPE value) {         \
            return NAME##_QueueArray_enqueueRear(self, value);                                       \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Remove the front value and advance the circular front index.                             \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline Error NAME##_QueueArray_dequeueFront(NAME##_QueueArray* self, TYPE* out) {     \
            if (self == NULL) {                                                                      \
                LOG_ERROR("%s: self is NULL", __func__);                                             \
                return ERR_INVALID_ARGUMENT;                                                         \
            }                                                                                        \
            if (self->len == 0) {                                                                    \
                LOG_WARN("%s: underflow, container is empty", __func__);                             \
                return ERR_UNDERFLOW;                                                                \
            }                                                                                        \
            if (out != NULL) *out = self->list[self->front];                                         \
            self->front = (self->front + 1 == (N)) ? 0 : self->front + 1;                            \
            if (self->front == 0) LOG_DEBUG("%s: front wrapped to 0", __func__);                     \
            self->len -= 1;                                                                          \
            LOG_TRACE("%s: len=%d/%d", __func__, self->len, (N));                                    \
            return ERR_NONE;                                                                         \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Remove the rear value without shifting other elements.                                   \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline Error NAME##_QueueArray_dequeueRear(NAME##_QueueArray* self, TYPE* out) {      \
            if (self == NULL) {                                                                      \
                LOG_ERROR("%s: self is NULL", __func__);                                             \
                return ERR_INVALID_ARGUMENT;                                                         \
            }                                                                                        \
            if (self->len == 0) {                                                                    \
                LOG_WARN("%s: underflow, container is empty", __func__);                             \
                return ERR_UNDERFLOW;                                                                \
            }                                                                                        \
            if (out != NULL) *out = self->list[NAME##_QueueArray__at(self, self->len - 1)];          \
            self->len -= 1;                                                                          \
            LOG_TRACE("%s: len=%d/%d", __func__, self->len, (N));                                    \
            return ERR_NONE;                                                                         \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Remove the front value.                                                                  \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline Error NAME##_QueueArray_dequeue(NAME##_QueueArray* self, TYPE* out) {          \
            return NAME##_QueueArray_dequeueFront(self, out);                                        \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Read the front value without removing it. out may be NULL.                               \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline Error NAME##_QueueArray_peekFront(NAME##_QueueArray* self, TYPE* out) {        \
            if (self == NULL) {                                                                      \
                LOG_ERROR("%s: self is NULL", __func__);                                             \
                return ERR_INVALID_ARGUMENT;                                                         \
            }                                                                                        \
            if (self->len == 0) {                                                                    \
                LOG_WARN("%s: container is empty, nothing to peek", __func__);                       \
                return ERR_EMPTY;                                                                    \
            }                                                                                        \
            if (out != NULL) *out = self->list[self->front];                                         \
            return ERR_NONE;                                                                         \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Read the rear value without removing it. out may be NULL.                                \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline Error NAME##_QueueArray_peekRear(NAME##_QueueArray* self, TYPE* out) {         \
            if (self == NULL) {                                                                      \
                LOG_ERROR("%s: self is NULL", __func__);                                             \
                return ERR_INVALID_ARGUMENT;                                                         \
            }                                                                                        \
            if (self->len == 0) {                                                                    \
                LOG_WARN("%s: container is empty, nothing to peek", __func__);                       \
                return ERR_EMPTY;                                                                    \
            }                                                                                        \
            if (out != NULL) *out = self->list[NAME##_QueueArray__at(self, self->len - 1)];          \
            return ERR_NONE;                                                                         \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Read the front value without removing it. out may be NULL.                               \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline Error NAME##_QueueArray_peek(NAME##_QueueArray* self, TYPE* out) {             \
            return NAME##_QueueArray_peekFront(self, out);                                           \
        }                                                                                            \
                                                                                                     \
        /**                                                                                          \
            Free the queue wrapper; the fixed array is part of the wrapper allocation.               \
            Time: O(1).                                                                              \
            Space: O(1).                                                                             \
        */                                                                                           \
        static inline void NAME##_QueueArray_free(NAME##_QueueArray* self) {                         \
            if (self == NULL) {                                                                      \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                    \
                return;                                                                              \
            }                                                                                        \
            LOG_DEBUG("%s: freed len=%d", __func__, self->len);                                      \
            free(self);                                                                              \
        }

    #pragma endregion

    #pragma region QueueLL

    /// Queue using Singly Linked List.
    #define QueueLL(NAME, TYPE, N)                                                               \
        LLBuilder(NAME, TYPE, S)                                                                 \
                                                                                                 \
            struct NAME##_QueueLL {                                                              \
            NAME##_LL* list;                                                                     \
        } typedef NAME##_QueueLL;                                                                \
                                                                                                 \
        /**                                                                                      \
            Create an empty queue backed by a singly linked list.                                \
            Time: O(1).                                                                          \
            Space: O(1) initial storage.                                                         \
        */                                                                                       \
        static inline Error NAME##_QueueLL_init(NAME##_QueueLL** out_self) {                     \
            if (out_self == NULL) {                                                              \
                LOG_ERROR("%s: out_self is NULL", __func__);                                     \
                return ERR_INVALID_ARGUMENT;                                                     \
            }                                                                                    \
            Error err = ERR_NONE;                                                                \
            NAME##_QueueLL* self = (NAME##_QueueLL*)malloc(sizeof(NAME##_QueueLL));              \
            if (self == NULL) {                                                                  \
                LOG_ERROR("%s: allocation failed", __func__);                                    \
                return ERR_ALLOC_FAILED;                                                         \
            }                                                                                    \
            TRY_GO(NAME##_LL_init(&self->list, NULL, 0));                                        \
            LOG_DEBUG("%s: created empty linked queue", __func__);                               \
            *out_self = self;                                                                    \
            return err;                                                                          \
        cleanup:                                                                                 \
            free(self);                                                                          \
            return err;                                                                          \
        }                                                                                        \
                                                                                                 \
        /**                                                                                      \
            Insert value at the head of the list.                                                \
            Time: O(1).                                                                          \
            Space: O(1) for the new node.                                                        \
        */                                                                                       \
        static inline Error NAME##_QueueLL_enqueueFront(NAME##_QueueLL* self, TYPE value) {      \
            if (self == NULL) {                                                                  \
                LOG_ERROR("%s: self is NULL", __func__);                                         \
                return ERR_INVALID_ARGUMENT;                                                     \
            }                                                                                    \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));            \
            return NAME##_LL_insertHead(self->list, value);                                      \
        }                                                                                        \
                                                                                                 \
        /**                                                                                      \
            Insert value at the tail of the list.                                                \
            Time: O(1).                                                                          \
            Space: O(1) for the new node.                                                        \
        */                                                                                       \
        static inline Error NAME##_QueueLL_enqueueRear(NAME##_QueueLL* self, TYPE value) {       \
            if (self == NULL) {                                                                  \
                LOG_ERROR("%s: self is NULL", __func__);                                         \
                return ERR_INVALID_ARGUMENT;                                                     \
            }                                                                                    \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));            \
            return NAME##_LL_insertTail(self->list, value);                                      \
        }                                                                                        \
                                                                                                 \
        /**                                                                                      \
            Insert value at the rear of the queue.                                               \
            Time: O(1).                                                                          \
            Space: O(1) for the new node.                                                        \
        */                                                                                       \
        static inline Error NAME##_QueueLL_enqueue(NAME##_QueueLL* self, TYPE value) {           \
            return NAME##_QueueLL_enqueueRear(self, value);                                      \
        }                                                                                        \
                                                                                                 \
        /**                                                                                      \
            Remove the head (front) node.                                                        \
            Time: O(1).                                                                          \
            Space: O(1).                                                                         \
        */                                                                                       \
        static inline Error NAME##_QueueLL_dequeueFront(NAME##_QueueLL* self, TYPE* out) {       \
            if (self == NULL) {                                                                  \
                LOG_ERROR("%s: self is NULL", __func__);                                         \
                return ERR_INVALID_ARGUMENT;                                                     \
            }                                                                                    \
            if (NAME##_LL_len(self->list) == 0) {                                                \
                LOG_WARN("%s: underflow, container is empty", __func__);                         \
                return ERR_UNDERFLOW;                                                            \
            }                                                                                    \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));            \
            return NAME##_LL_deleteHead(self->list, out);                                        \
        }                                                                                        \
                                                                                                 \
        /**                                                                                      \
            Remove the tail (rear) node; singly linked representation must find its predecessor. \
            Time: O(n).                                                                          \
            Space: O(1).                                                                         \
        */                                                                                       \
        static inline Error NAME##_QueueLL_dequeueRear(NAME##_QueueLL* self, TYPE* out) {        \
            if (self == NULL) {                                                                  \
                LOG_ERROR("%s: self is NULL", __func__);                                         \
                return ERR_INVALID_ARGUMENT;                                                     \
            }                                                                                    \
            if (NAME##_LL_len(self->list) == 0) {                                                \
                LOG_WARN("%s: underflow, container is empty", __func__);                         \
                return ERR_UNDERFLOW;                                                            \
            }                                                                                    \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));            \
            return NAME##_LL_deleteTail(self->list, out);                                        \
        }                                                                                        \
                                                                                                 \
        /**                                                                                      \
            Remove the front node.                                                               \
            Time: O(1).                                                                          \
            Space: O(1).                                                                         \
        */                                                                                       \
        static inline Error NAME##_QueueLL_dequeue(NAME##_QueueLL* self, TYPE* out) {            \
            return NAME##_QueueLL_dequeueFront(self, out);                                       \
        }                                                                                        \
                                                                                                 \
        /**                                                                                      \
            Read the head (front) value without removing it. out may be NULL.                    \
            Time: O(1).                                                                          \
            Space: O(1).                                                                         \
        */                                                                                       \
        static inline Error NAME##_QueueLL_peekFront(NAME##_QueueLL* self, TYPE* out) {          \
            if (self == NULL) {                                                                  \
                LOG_ERROR("%s: self is NULL", __func__);                                         \
                return ERR_INVALID_ARGUMENT;                                                     \
            }                                                                                    \
            if (NAME##_LL_len(self->list) == 0) {                                                \
                LOG_WARN("%s: container is empty, nothing to peek", __func__);                   \
                return ERR_EMPTY;                                                                \
            }                                                                                    \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));            \
            return NAME##_LL_peekHead(self->list, out);                                          \
        }                                                                                        \
                                                                                                 \
        /**                                                                                      \
            Read the tail (rear) value without removing it. out may be NULL.                     \
            Time: O(1).                                                                          \
            Space: O(1).                                                                         \
        */                                                                                       \
        static inline Error NAME##_QueueLL_peekRear(NAME##_QueueLL* self, TYPE* out) {           \
            if (self == NULL) {                                                                  \
                LOG_ERROR("%s: self is NULL", __func__);                                         \
                return ERR_INVALID_ARGUMENT;                                                     \
            }                                                                                    \
            if (NAME##_LL_len(self->list) == 0) {                                                \
                LOG_WARN("%s: container is empty, nothing to peek", __func__);                   \
                return ERR_EMPTY;                                                                \
            }                                                                                    \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));            \
            return NAME##_LL_peekTail(self->list, out);                                          \
        }                                                                                        \
                                                                                                 \
        /**                                                                                      \
            Read the front value without removing it. out may be NULL.                           \
            Time: O(1).                                                                          \
            Space: O(1).                                                                         \
        */                                                                                       \
        static inline Error NAME##_QueueLL_peek(NAME##_QueueLL* self, TYPE* out) {               \
            return NAME##_QueueLL_peekFront(self, out);                                          \
        }                                                                                        \
                                                                                                 \
        /**                                                                                      \
            Free all linked-list nodes and the queue wrapper.                                    \
            Time: O(n).                                                                          \
            Space: O(1) auxiliary.                                                               \
        */                                                                                       \
        static inline void NAME##_QueueLL_free(NAME##_QueueLL* self) {                           \
            if (self == NULL) {                                                                  \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                \
                return;                                                                          \
            }                                                                                    \
            LOG_DEBUG("%s: freeing linked queue", __func__);                                     \
            NAME##_LL_free(self->list);                                                          \
            free(self);                                                                          \
        }

    #pragma endregion

    #pragma region QueueDE

    /// Double-Ended queue using Doubly Linked List.
    #define QueueDE(NAME, TYPE, N)                                                          \
        LLBuilder(NAME, TYPE, D)                                                            \
                                                                                            \
            struct NAME##_QueueDE {                                                         \
            NAME##_LL* list;                                                                \
        } typedef NAME##_QueueDE;                                                           \
                                                                                            \
        /**                                                                                 \
            Create an empty double-ended queue backed by a doubly linked list.              \
            Time: O(1).                                                                     \
            Space: O(1) initial storage.                                                    \
        */                                                                                  \
        static inline Error NAME##_QueueDE_init(NAME##_QueueDE** out_self) {                \
            if (out_self == NULL) {                                                         \
                LOG_ERROR("%s: out_self is NULL", __func__);                                \
                return ERR_INVALID_ARGUMENT;                                                \
            }                                                                               \
            Error err = ERR_NONE;                                                           \
            NAME##_QueueDE* self = (NAME##_QueueDE*)malloc(sizeof(NAME##_QueueDE));         \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: allocation failed", __func__);                               \
                return ERR_ALLOC_FAILED;                                                    \
            }                                                                               \
            TRY_GO(NAME##_LL_init(&self->list, NULL, 0));                                   \
            LOG_DEBUG("%s: created empty deque", __func__);                                 \
            *out_self = self;                                                               \
            return err;                                                                     \
        cleanup:                                                                            \
            free(self);                                                                     \
            return err;                                                                     \
        }                                                                                   \
                                                                                            \
        /**                                                                                 \
            Insert value at the front of the deque.                                         \
            Time: O(1).                                                                     \
            Space: O(1) for the new node.                                                   \
        */                                                                                  \
        static inline Error NAME##_QueueDE_enqueueFront(NAME##_QueueDE* self, TYPE value) { \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: self is NULL", __func__);                                    \
                return ERR_INVALID_ARGUMENT;                                                \
            }                                                                               \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));       \
            return NAME##_LL_insertHead(self->list, value);                                 \
        }                                                                                   \
                                                                                            \
        /**                                                                                 \
            Insert value at the rear of the deque.                                          \
            Time: O(1).                                                                     \
            Space: O(1) for the new node.                                                   \
        */                                                                                  \
        static inline Error NAME##_QueueDE_enqueueRear(NAME##_QueueDE* self, TYPE value) {  \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: self is NULL", __func__);                                    \
                return ERR_INVALID_ARGUMENT;                                                \
            }                                                                               \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));       \
            return NAME##_LL_insertTail(self->list, value);                                 \
        }                                                                                   \
                                                                                            \
        /**                                                                                 \
            Insert value at the rear of the deque.                                          \
            Time: O(1).                                                                     \
            Space: O(1) for the new node.                                                   \
        */                                                                                  \
        static inline Error NAME##_QueueDE_enqueue(NAME##_QueueDE* self, TYPE value) {      \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: self is NULL", __func__);                                    \
                return ERR_INVALID_ARGUMENT;                                                \
            }                                                                               \
            return NAME##_QueueDE_enqueueRear(self, value);                                 \
        }                                                                                   \
                                                                                            \
        /**                                                                                 \
            Remove the front node.                                                          \
            Time: O(1).                                                                     \
            Space: O(1).                                                                    \
        */                                                                                  \
        static inline Error NAME##_QueueDE_dequeueFront(NAME##_QueueDE* self, TYPE* out) {  \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: self is NULL", __func__);                                    \
                return ERR_INVALID_ARGUMENT;                                                \
            }                                                                               \
            if (NAME##_LL_len(self->list) == 0) {                                           \
                LOG_WARN("%s: underflow, container is empty", __func__);                    \
                return ERR_UNDERFLOW;                                                       \
            }                                                                               \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));       \
            return NAME##_LL_deleteHead(self->list, out);                                   \
        }                                                                                   \
                                                                                            \
        /**                                                                                 \
            Remove the rear node.                                                           \
            Time: O(1).                                                                     \
            Space: O(1).                                                                    \
        */                                                                                  \
        static inline Error NAME##_QueueDE_dequeueRear(NAME##_QueueDE* self, TYPE* out) {   \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: self is NULL", __func__);                                    \
                return ERR_INVALID_ARGUMENT;                                                \
            }                                                                               \
            if (NAME##_LL_len(self->list) == 0) {                                           \
                LOG_WARN("%s: underflow, container is empty", __func__);                    \
                return ERR_UNDERFLOW;                                                       \
            }                                                                               \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));       \
            return NAME##_LL_deleteTail(self->list, out);                                   \
        }                                                                                   \
                                                                                            \
        /**                                                                                 \
            Remove the front node.                                                          \
            Time: O(1).                                                                     \
            Space: O(1).                                                                    \
        */                                                                                  \
        static inline Error NAME##_QueueDE_dequeue(NAME##_QueueDE* self, TYPE* out) {       \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: self is NULL", __func__);                                    \
                return ERR_INVALID_ARGUMENT;                                                \
            }                                                                               \
            return NAME##_QueueDE_dequeueFront(self, out);                                  \
        }                                                                                   \
                                                                                            \
        /**                                                                                 \
            Read the front value without removing it. out may be NULL.                      \
            Time: O(1).                                                                     \
            Space: O(1).                                                                    \
        */                                                                                  \
        static inline Error NAME##_QueueDE_peekFront(NAME##_QueueDE* self, TYPE* out) {     \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: self is NULL", __func__);                                    \
                return ERR_INVALID_ARGUMENT;                                                \
            }                                                                               \
            if (NAME##_LL_len(self->list) == 0) {                                           \
                LOG_WARN("%s: container is empty, nothing to peek", __func__);              \
                return ERR_EMPTY;                                                           \
            }                                                                               \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));       \
            return NAME##_LL_peekHead(self->list, out);                                     \
        }                                                                                   \
                                                                                            \
        /**                                                                                 \
            Read the rear value without removing it. out may be NULL.                       \
            Time: O(1).                                                                     \
            Space: O(1).                                                                    \
        */                                                                                  \
        static inline Error NAME##_QueueDE_peekRear(NAME##_QueueDE* self, TYPE* out) {      \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: self is NULL", __func__);                                    \
                return ERR_INVALID_ARGUMENT;                                                \
            }                                                                               \
            if (NAME##_LL_len(self->list) == 0) {                                           \
                LOG_WARN("%s: container is empty, nothing to peek", __func__);              \
                return ERR_EMPTY;                                                           \
            }                                                                               \
            LOG_TRACE("%s: delegating, len=%d", __func__, NAME##_LL_len(self->list));       \
            return NAME##_LL_peekTail(self->list, out);                                     \
        }                                                                                   \
                                                                                            \
        /**                                                                                 \
            Read the front value without removing it. out may be NULL.                      \
            Time: O(1).                                                                     \
            Space: O(1).                                                                    \
        */                                                                                  \
        static inline Error NAME##_QueueDE_peek(NAME##_QueueDE* self, TYPE* out) {          \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: self is NULL", __func__);                                    \
                return ERR_INVALID_ARGUMENT;                                                \
            }                                                                               \
            return NAME##_QueueDE_peekFront(self, out);                                     \
        }                                                                                   \
                                                                                            \
        /**                                                                                 \
            Free all deque nodes and the wrapper.                                           \
            Time: O(n).                                                                     \
            Space: O(1) auxiliary.                                                          \
        */                                                                                  \
        static inline void NAME##_QueueDE_free(NAME##_QueueDE* self) {                      \
            if (self == NULL) {                                                             \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                           \
                return;                                                                     \
            }                                                                               \
            LOG_DEBUG("%s: freeing deque", __func__);                                       \
            NAME##_LL_free(self->list);                                                     \
            free(self);                                                                     \
        }

    #pragma endregion

#endif

#if defined(NeedHeap) && !defined(HeapBuilder)

    /**
        Binary Min-Heap or Max-Heap stored in a Vector.
        NAME: Name of the generated Heap type.
        TYPE: Type of the elements.
        IMP: 0 for Min-Heap (smallest at root), 1 for Max-Heap (largest at root).
        CMP_FUNC: int f(TYPE a, TYPE b) returning negative/zero/positive; pass 0 for default comparison.
        Indexing: get/set/removeAt use zero-based indices only (0 <= idx < len).
        Complexity: peek is O(1), push/pop/replace are O(log n), and heapify is O(n).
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
        /**                                                                                                            \
            Compare two values using CMP_FUNC, or the default relational comparison.                                   \
            The comparator must define a consistent ordering.                                                          \
            Time: O(1), excluding the user comparator cost.                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Heap__compare(TYPE a, TYPE b) {                                                       \
            int (*_cmp)(TYPE, TYPE) = (int (*)(TYPE, TYPE))(CMP_FUNC);                                                 \
            if (_cmp != NULL) return _cmp(a, b);                                                                       \
            return (a > b) - (a < b);                                                                                  \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return whether a should precede b for the selected heap kind (Min when IMP == 0, Max when IMP == 1).       \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Heap__higherPriority(TYPE a, TYPE b) {                                                \
            if (IMP == 1) {                                                                                            \
                return NAME##_Heap__compare(a, b) > 0;                                                                 \
            }                                                                                                          \
            return NAME##_Heap__compare(a, b) < 0;                                                                     \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Restore heap order by repeatedly swapping an element with its parent while it has higher priority.         \
            Time: O(log n).                                                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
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
        /**                                                                                                            \
            Restore heap order by repeatedly swapping an element with its higher-priority child.                       \
            Time: O(log n).                                                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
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
        /**                                                                                                            \
            Convert the entire backing array into a valid heap using bottom-up sift-down.                              \
            Time: O(n).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline void NAME##_Heap_heapify(NAME##_Heap* self) {                                                    \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            int i = NAME##_Vector_len(self->arr) / 2 - 1;                                                              \
            for (; i >= 0; i--) {                                                                                      \
                NAME##_Heap__shiftDown(self, i);                                                                       \
            }                                                                                                          \
            LOG_DEBUG("%s: heapified len=%d", __func__, NAME##_Vector_len(self->arr));                                 \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Create a heap from the supplied array and heapify it. The input array is copied into the heap.             \
            Time: O(n).                                                                                                \
            Space: O(n) for the heap storage.                                                                          \
        */                                                                                                             \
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
            LOG_ERROR("%s: backing Vector initialization failed (err=%d)", __func__, err);                             \
            free(self);                                                                                                \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Free the heap and its backing Vector. Element payloads are not individually destroyed.                     \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline void NAME##_Heap_free(NAME##_Heap* self) {                                                       \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            LOG_INFO("%s: freed", __func__);                                                                           \
            NAME##_Vector_free(self->arr);                                                                             \
            free(self);                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Remove all logical elements and apply the backing Vector capacity policy.                                  \
            Time: O(capacity) if shrinking reallocates; otherwise O(log capacity) for the sizing loops.                \
            Space: O(1) auxiliary.                                                                                     \
        */                                                                                                             \
        static inline void NAME##_Heap_clear(NAME##_Heap* self) {                                                      \
            if (self == NULL) {                                                                                        \
                LOG_TRACE("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            int old_len = NAME##_Vector_len(self->arr);                                                                \
            NAME##_Vector_clear(self->arr);                                                                            \
            LOG_DEBUG("%s: cleared %d elements", __func__, old_len);                                                   \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Insert value and restore heap order.                                                                       \
            Time: O(log n) amortized; O(n) worst case if the backing Vector grows.                                     \
            Space: O(1) auxiliary; a resize may allocate O(n) storage.                                                 \
        */                                                                                                             \
        static inline Error NAME##_Heap_push(NAME##_Heap* self, TYPE value) {                                          \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int len = NAME##_Vector_len(self->arr);                                                                    \
            TRY(NAME##_Vector_append(self->arr, value));                                                               \
            NAME##_Heap__shiftUp(self, len);                                                                           \
            LOG_TRACE("%s: pushed element, len=%d", __func__, NAME##_Vector_len(self->arr));                           \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Remove the root (highest-priority value) and restore heap order. out may be NULL.                          \
            Time: O(log n) amortized; O(n) worst case if the backing Vector shrinks.                                   \
            Space: O(1) auxiliary.                                                                                     \
        */                                                                                                             \
        static inline Error NAME##_Heap_pop(NAME##_Heap* self, TYPE* out) {                                            \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (NAME##_Vector_len(self->arr) == 0) {                                                                   \
                LOG_WARN("%s: cannot pop; heap is empty", __func__);                                                   \
                return ERR_UNDERFLOW;                                                                                  \
            }                                                                                                          \
            TRY(NAME##_Vector_swapRemove(self->arr, 0, out));                                                          \
            NAME##_Heap__shiftDown(self, 0);                                                                           \
            LOG_TRACE("%s: popped root, len=%d", __func__, NAME##_Vector_len(self->arr));                              \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Read the root (highest-priority value) without removing it. out may be NULL.                               \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_Heap_peek(NAME##_Heap* self, TYPE* out) {                                           \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (NAME##_Vector_len(self->arr) == 0) {                                                                   \
                LOG_WARN("%s: cannot peek; heap is empty", __func__);                                                  \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            TRY(NAME##_Vector_get(self->arr, 0, out));                                                                 \
            LOG_TRACE("%s: read heap root", __func__);                                                                 \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Replace the root with value and restore heap order. The heap must be non-empty.                            \
            Time: O(log n).                                                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_Heap_replace(NAME##_Heap* self, TYPE value) {                                       \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (NAME##_Vector_len(self->arr) == 0) {                                                                   \
                LOG_WARN("%s: cannot replace root; heap is empty", __func__);                                          \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            TRY(NAME##_Vector_set(self->arr, 0, value));                                                               \
            NAME##_Heap__shiftDown(self, 0);                                                                           \
            LOG_TRACE("%s: replaced heap root", __func__);                                                             \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Append all values from other and rebuild this heap. other remains unchanged; self-merge is rejected.       \
            Time: O(n + m), for n elements in self and m in other.                                                     \
            Space: O(1) auxiliary beyond any destination Vector reallocation.                                          \
        */                                                                                                             \
        static inline Error NAME##_Heap_merge(NAME##_Heap* self, NAME##_Heap* other) {                                 \
            if (self == NULL || other == NULL || self == other) {                                                      \
                LOG_ERROR(                                                                                             \
                    "%s: invalid arguments or self-merge (self=%p other=%p)", __func__, (void*)self, (void*)other);    \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            int len = NAME##_Vector_len(self->arr);                                                                    \
            TRY_GO(NAME##_Vector_extend(self->arr, other->arr));                                                       \
            NAME##_Heap_heapify(self);                                                                                 \
            LOG_DEBUG(                                                                                                 \
                "%s: merged %d elements, len=%d",                                                                      \
                __func__,                                                                                              \
                NAME##_Vector_len(other->arr),                                                                         \
                NAME##_Vector_len(self->arr));                                                                         \
            return err;                                                                                                \
        cleanup:                                                                                                       \
            LOG_ERROR("%s: append failed (err=%d), rolling back to len=%d", __func__, err, len);                       \
            while (len < NAME##_Vector_len(self->arr)) {                                                               \
                NAME##_Vector_pop(self->arr, -1, NULL);                                                                \
            }                                                                                                          \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the first matching element index, or -1 when absent or self is NULL.                                \
            Time: O(n), excluding user comparator cost.                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Heap_find(NAME##_Heap* self, TYPE value) {                                            \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return -1;                                                                                             \
            }                                                                                                          \
            return NAME##_Vector_find(self->arr, value);                                                               \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Read the element at a zero-based heap-array index. Valid indices satisfy 0 <= idx < len.                   \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_Heap_get(NAME##_Heap* self, int idx, TYPE* out) {                                   \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int len = NAME##_Vector_len(self->arr);                                                                    \
            if (idx < 0 || idx >= len) {                                                                               \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, len, idx);                             \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            Error err = NAME##_Vector_get(self->arr, idx, out);                                                        \
            if (err != ERR_NONE) {                                                                                     \
                return err;                                                                                            \
            }                                                                                                          \
            LOG_TRACE("%s: read index=%d", __func__, idx);                                                             \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Replace the element at a zero-based heap-array index and restore heap order.                               \
            Time: O(log n).                                                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_Heap_set(NAME##_Heap* self, int idx, TYPE value) {                                  \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int len = NAME##_Vector_len(self->arr);                                                                    \
            if (idx < 0 || idx >= len) {                                                                               \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, len, idx);                             \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            TRY(NAME##_Vector_set(self->arr, idx, value));                                                             \
            NAME##_Heap__shiftUp(self, idx);                                                                           \
            NAME##_Heap__shiftDown(self, idx);                                                                         \
            LOG_TRACE("%s: updated index=%d", __func__, idx);                                                          \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Remove the element at a zero-based heap-array index and restore heap order.                                \
            Implementation caveat: the current body still calls shiftUp when idx was the old last slot. Guard the      \
           repair when idx >= the new heap length to avoid reading past the end. Time: O(log n). Space: O(1).          \
        */                                                                                                             \
        static inline Error NAME##_Heap_removeAt(NAME##_Heap* self, int idx, TYPE* out) {                              \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int len = NAME##_Vector_len(self->arr);                                                                    \
            if (idx < 0 || idx >= len) {                                                                               \
                LOG_ERROR("%s: index out of bound (len=%d index=%d)", __func__, len, idx);                             \
                return ERR_OUT_OF_BOUND;                                                                               \
            }                                                                                                          \
            TRY(NAME##_Vector_swapRemove(self->arr, idx, out));                                                        \
            NAME##_Heap__shiftUp(self, idx);                                                                           \
            NAME##_Heap__shiftDown(self, idx);                                                                         \
            LOG_TRACE("%s: removed index=%d, len=%d", __func__, idx, NAME##_Vector_len(self->arr));                    \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the number of heap elements, or 0 when self is NULL.                                                \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Heap_len(NAME##_Heap* self) {                                                         \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return 0;                                                                                              \
            }                                                                                                          \
            return NAME##_Vector_len(self->arr);                                                                       \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the edge-height of the complete heap: -1 when empty and floor(log2(n)) otherwise.                   \
            Time: O(log n).                                                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_Heap_height(NAME##_Heap* self) {                                                      \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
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
        /**                                                                                                            \
            Copy the heap-array representation into the caller-provided arr and write its length to size.\             \
            arr must have sufficient capacity.\                                                                        \
            Time: O(n).\                                                                                               \
            Space: O(1) auxiliary; O(n) caller-provided output storage.                                                \
        */                                                                                                             \
        static inline Error NAME##_Heap_toArray(NAME##_Heap* self, TYPE arr[], int* size) {                            \
            if (self == NULL || arr == NULL || size == NULL) {                                                         \
                LOG_ERROR(                                                                                             \
                    "%s: invalid argument (self=%p arr=%p size=%p)", __func__, (void*)self, (void*)arr, (void*)size);  \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            *size = NAME##_Vector_len(self->arr);                                                                      \
            for (int i = 0; i < *size; i++) {                                                                          \
                arr[i] = NAME##_Vector_getAt(self->arr, i);                                                            \
            }                                                                                                          \
            LOG_TRACE("%s: copied %d elements", __func__, *size);                                                      \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Sort arr in place by building a heap and repeatedly removing its root.\                                    \
            Min-heap yields ascending order;                                                                           \
            Max-heap yields descending order.\                                                                         \
            Time: O(n log n).\                                                                                         \
            Space: O(n) for the temporary heap.                                                                        \
        */                                                                                                             \
        static inline Error NAME##_Heap_sort(TYPE arr[], int size) {                                                   \
            NAME##_Heap* h = NULL;                                                                                     \
            TRY(NAME##_Heap_init(&h, arr, size));                                                                      \
            LOG_INFO("%s: sorting %d elements", __func__, size);                                                       \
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

#if defined(NeedTree) && !defined(TreeBuilder)

    /**
        Tree with specified representation.
        NAME: Name of the tree type.
        TYPE: Type of the nodes.
        IMP: Tree representation implementation (e.g. Binary, N-ary).
        Status: The tree regions below are placeholders in this file; no tree API is generated yet.
    */
    #define TreeBuilder(NAME, TYPE, IMP) Tree(NAME, TYPE, IMP)

    #pragma region Tree
    #pragma endregion

    #pragma region BinaryTree
    #pragma endregion

    #pragma region BSTTree
    #pragma endregion

    #pragma region AVLTree
    #pragma endregion

    #pragma region RBTree
    #pragma endregion

    #pragma region SplayTree
    #pragma endregion

    #pragma region BTree
    #pragma endregion

    #pragma region BPlusTree
    #pragma endregion

#endif

#if defined(NeedGraph) && !defined(GraphBuilder)

    /**
        Graph with a selected adjacency representation.
        NAME: Name of the generated Graph type.
        TYPE: Type used to identify nodes; CMP_FUNC defines node equality/order.
        DIRECTED: 1 for directed, 0 for undirected graphs.
        IMP: Matrix or List representation.
        Edge weights: INT_MAX is reserved to mean that no edge exists.
        Complexity: Matrix uses O(V^2) storage; List uses O(V + E) storage.
                    Node lookup is O(V) in both representations.
    */
    #define GraphBuilder(NAME, TYPE, DIRECTED, IMP, CMP_FUNC) Graph(NAME, TYPE, DIRECTED, IMP, CMP_FUNC)

    #pragma region Graph

    #define Graph(NAME, TYPE, DIRECTED, IMP, CMP_FUNC)                                                 \
        _Static_assert((DIRECTED) == 0 || (DIRECTED) == 1, "DIRECTED must be 0 or 1");                 \
        Graph##IMP(NAME, TYPE, DIRECTED, CMP_FUNC)                                                     \
                                                                                                       \
            struct NAME##_Graph {                                                                      \
            NAME##_Graph##IMP* graph;                                                                  \
        } typedef NAME##_Graph;                                                                        \
                                                                                                       \
        /**                                                                                            \
            Return whether this graph is directed (DIRECTED == 1).                                     \
            Time: O(1).                                                                                \
            Space: O(1).                                                                               \
        */                                                                                             \
        static inline int NAME##_Graph_isDirected(NAME##_Graph* self) {                                \
            (void)self;                                                                                \
            if (DIRECTED) {                                                                            \
                return 1;                                                                              \
            } else {                                                                                   \
                return 0;                                                                              \
            }                                                                                          \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Create the graph wrapper and initialize the selected Matrix or List representation.        \
            Time: O(V^2) for Matrix; O(V^2) for List initialization due to duplicate-node validation.  \
            Space: O(V^2) for Matrix; O(V) for List.                                                   \
        */                                                                                             \
        static inline Error NAME##_Graph_init(NAME##_Graph** out_self, TYPE* nodes, int len) {         \
            if (out_self == NULL) {                                                                    \
                LOG_ERROR("%s: out_self is NULL", __func__);                                           \
                return ERR_INVALID_ARGUMENT;                                                           \
            }                                                                                          \
            Error err = ERR_NONE;                                                                      \
            NAME##_Graph* self = (NAME##_Graph*)malloc(sizeof(NAME##_Graph));                          \
            if (self == NULL) {                                                                        \
                LOG_ERROR("%s: allocation failed", __func__);                                          \
                return ERR_ALLOC_FAILED;                                                               \
            }                                                                                          \
            TRY_GO(NAME##_Graph##IMP##_init(&self->graph, nodes, len));                                \
            LOG_INFO("%s: created nodes=%d directed=%d impl=%s", __func__, len, DIRECTED, #IMP);       \
            *out_self = self;                                                                          \
            return err;                                                                                \
        cleanup:                                                                                       \
            LOG_DEBUG("%s: rolled back, wrapper freed (err=%d)", __func__, err);                       \
            free(self);                                                                                \
            return err;                                                                                \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Free the graph representation and wrapper.                                                 \
            Time: O(V) for Matrix; O(V + E) for List.                                                  \
            Space: O(1) auxiliary.                                                                     \
        */                                                                                             \
        static inline void NAME##_Graph_free(NAME##_Graph* self) {                                     \
            if (self == NULL) {                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                      \
                return;                                                                                \
            }                                                                                          \
            LOG_INFO("%s: freed nodes=%d", __func__, NAME##_Graph##IMP##_numNodes(self->graph));       \
            NAME##_Graph##IMP##_free(self->graph);                                                     \
            free(self);                                                                                \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Create a graph with the same nodes and no edges.                                           \
            Time: O(V^2) for Matrix and List (List validates uniqueness pairwise).                     \
            Space: O(V^2) for Matrix; O(V) for List.                                                   \
        */                                                                                             \
        static inline Error NAME##_Graph_copyEmpty(NAME##_Graph* self, NAME##_Graph** out_self) {      \
            if (self == NULL || out_self == NULL) {                                                    \
                LOG_ERROR("%s: self or out_self is NULL", __func__);                                   \
                return ERR_INVALID_ARGUMENT;                                                           \
            }                                                                                          \
            Error err = ERR_NONE;                                                                      \
            NAME##_Graph* new_self = (NAME##_Graph*)malloc(sizeof(NAME##_Graph));                      \
            if (new_self == NULL) {                                                                    \
                LOG_ERROR("%s: allocation failed", __func__);                                          \
                return ERR_ALLOC_FAILED;                                                               \
            }                                                                                          \
            new_self->graph = NULL;                                                                    \
            TRY_GO(NAME##_Graph##IMP##_copyEmpty(self->graph, &new_self->graph));                      \
            LOG_INFO("%s: copied nodes=%d", __func__, NAME##_Graph##IMP##_numNodes(self->graph));      \
            *out_self = new_self;                                                                      \
            return err;                                                                                \
        cleanup:                                                                                       \
            LOG_DEBUG("%s: rolled back, wrapper freed (err=%d)", __func__, err);                       \
            free(new_self);                                                                            \
            return err;                                                                                \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Return the number of graph nodes, or -1 when self is NULL.                                 \
            Time: O(1).                                                                                \
            Space: O(1).                                                                               \
        */                                                                                             \
        static inline int NAME##_Graph_numNodes(NAME##_Graph* self) {                                  \
            if (self == NULL) return -1;                                                               \
            return NAME##_Graph##IMP##_numNodes(self->graph);                                          \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Return the number of edges in the selected representation.                                 \
            Time: O(V^2) for Matrix; O(V + E) for List.                                                \
            Space: O(1).                                                                               \
        */                                                                                             \
        static inline int NAME##_Graph_numEdges(NAME##_Graph* self) {                                  \
            if (self == NULL) return -1;                                                               \
            return NAME##_Graph##IMP##_numEdges(self->graph);                                          \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Return the weight of from -> to, or INT_MAX when no edge exists.                           \
            Time: O(V) for Matrix; O(V + d(from)) for List.                                            \
            Space: O(1).                                                                               \
        */                                                                                             \
        static inline int NAME##_Graph_edgeWeight(NAME##_Graph* self, TYPE from, TYPE to) {            \
            if (self == NULL) return INT_MAX;                                                          \
            return NAME##_Graph##IMP##_edgeWeight(self->graph, from, to);                              \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Add or update an edge; INT_MAX is reserved to represent no edge.                           \
            Time: O(V) for Matrix; O(V + d(from) + d(to)) for List.                                    \
            Space: O(1) auxiliary.                                                                     \
        */                                                                                             \
        static inline Error NAME##_Graph_addEdge(NAME##_Graph* self, TYPE from, TYPE to, int weight) { \
            if (self == NULL) {                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                               \
                return ERR_INVALID_ARGUMENT;                                                           \
            }                                                                                          \
            return NAME##_Graph##IMP##_addEdge(self->graph, from, to, weight);                         \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Remove an edge if present; undirected implementations also remove the reverse arc/cell.    \
            Time: O(V) for Matrix; O(V + d(from) + d(to)) for List.                                    \
            Space: O(1).                                                                               \
        */                                                                                             \
        static inline Error NAME##_Graph_removeEdge(NAME##_Graph* self, TYPE from, TYPE to) {          \
            if (self == NULL) {                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                               \
                return ERR_INVALID_ARGUMENT;                                                           \
            }                                                                                          \
            return NAME##_Graph##IMP##_removeEdge(self->graph, from, to);                              \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Add a node to the selected graph representation.                                           \
            Time: O(V^2) for Matrix; O(V) for List.                                                    \
            Space: O(V) for Matrix growth; O(1) for List aside from backing-vector growth.             \
        */                                                                                             \
        static inline Error NAME##_Graph_addNode(NAME##_Graph* self, TYPE node) {                      \
            if (self == NULL) {                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                               \
                return ERR_INVALID_ARGUMENT;                                                           \
            }                                                                                          \
            return NAME##_Graph##IMP##_addNode(self->graph, node);                                     \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Remove a node and all incident edges.                                                      \
            Time: O(V^2) for Matrix; O(V^2 + E) for List.                                              \
            Space: O(V) for Matrix; O(1) auxiliary for List.                                           \
        */                                                                                             \
        static inline Error NAME##_Graph_removeNode(NAME##_Graph* self, TYPE node) {                   \
            if (self == NULL) {                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                               \
                return ERR_INVALID_ARGUMENT;                                                           \
            }                                                                                          \
            return NAME##_Graph##IMP##_removeNode(self->graph, node);                                  \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Return the number of outgoing edges from node, or -1 when absent.                          \
            Time: O(V) for Matrix; O(V) for List node lookup.                                          \
            Space: O(1).                                                                               \
        */                                                                                             \
        static inline int NAME##_Graph_outDegree(NAME##_Graph* self, TYPE node) {                      \
            if (self == NULL) return -1;                                                               \
            return NAME##_Graph##IMP##_outDegree(self->graph, node);                                   \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Return the number of incoming edges to node, or -1 when absent.                            \
            Time: O(V) for Matrix; O(V) for List node lookup.                                          \
            Space: O(1).                                                                               \
        */                                                                                             \
        static inline int NAME##_Graph_inDegree(NAME##_Graph* self, TYPE node) {                       \
            if (self == NULL) return -1;                                                               \
            return NAME##_Graph##IMP##_inDegree(self->graph, node);                                    \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Return the degree according to the graph directedness and selected representation.         \
            Time: O(V).                                                                                \
            Space: O(1).                                                                               \
        */                                                                                             \
        static inline int NAME##_Graph_degree(NAME##_Graph* self, TYPE node) {                         \
            if (self == NULL) return -1;                                                               \
            return NAME##_Graph##IMP##_degree(self->graph, node);                                      \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Return the node index of the i-th outgoing neighbor, or -1 when absent.                    \
            Time: O(V) for Matrix and List.                                                            \
            Space: O(1).                                                                               \
        */                                                                                             \
        static inline int NAME##_Graph_neighbor(NAME##_Graph* self, TYPE node, int i) {                \
            if (self == NULL) return -1;                                                               \
            return NAME##_Graph##IMP##_neighbor(self->graph, node, i);                                 \
        }                                                                                              \
                                                                                                       \
        /**                                                                                            \
            Print the selected graph representation.                                                   \
            Time: O(V^2) for Matrix; O(V + E * V) for List.                                            \
            Space: O(1) auxiliary.                                                                     \
        */                                                                                             \
        static inline void NAME##_Graph_print(NAME##_Graph* self) {                                    \
            if (self == NULL) {                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                      \
                return;                                                                                \
            }                                                                                          \
            NAME##_Graph##IMP##_print(self->graph);                                                    \
        }

    #pragma endregion

    #pragma region GraphMatrix

    /**
        Graph with adjacency matrix representation.
        Storage: O(V^2), including INT_MAX entries for absent edges.
        Node lookup: O(V). Edge lookup/update: O(V) including endpoint lookup.
        Degree and neighbor queries: O(V); counting/printing the full matrix: O(V^2).
            nodes  : Vector<TYPE>
            matrix : Vector<Vector<int>*>
        Cell value INT_MAX = no edge. addEdge keeps minimum weight.
    */
    #define GraphMatrix(NAME, TYPE, DIRECTED, CMP_FUNC)                                                                \
        VectorBuilder(NAME##_GMInt, int, 2, 0) VectorBuilder(NAME##_GMRow, NAME##_GMInt_Vector*, 2, 0)                 \
            VectorBuilder(NAME##_GMNodes, TYPE, 2, CMP_FUNC)                                                           \
                                                                                                                       \
                struct NAME##_GraphMatrix {                                                                            \
            NAME##_GMRow_Vector* matrix;                                                                               \
            NAME##_GMNodes_Vector* nodes;                                                                              \
        } typedef NAME##_GraphMatrix;                                                                                  \
                                                                                                                       \
        /**                                                                                                            \
            Compare node values using CMP_FUNC or the default relational comparison.                                   \
            Time: O(1), excluding the user comparator cost.                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphMatrix__compare(TYPE a, TYPE b) {                                                \
            int (*_cmp)(TYPE, TYPE) = (int (*)(TYPE, TYPE))(CMP_FUNC);                                                 \
            if (_cmp != NULL) return _cmp(a, b);                                                                       \
            return (a > b) - (a < b);                                                                                  \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Create a graph with the supplied node set and an empty V by V adjacency matrix.\                           \
            Duplicate nodes are rejected.\                                                                             \
            Time: O(V^2).\                                                                                             \
            Space: O(V^2) for the matrix and O(V) for node storage.                                                    \
        */                                                                                                             \
        static inline Error NAME##_GraphMatrix_init(NAME##_GraphMatrix** out_self, TYPE* nodes, int len) {             \
            if (out_self == NULL || len < 0 || (len > 0 && nodes == NULL)) {                                           \
                LOG_ERROR("%s: invalid argument (out_self=%p len=%d)", __func__, (void*)out_self, len);                \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            for (int i = 0; i < len; i++) {                                                                            \
                for (int j = 0; j < i; j++) {                                                                          \
                    if (NAME##_GraphMatrix__compare(nodes[i], nodes[j]) == 0) {                                        \
                        LOG_ERROR("%s: duplicate node at positions %d and %d", __func__, j, i);                        \
                        return ERR_INVALID_ARGUMENT;                                                                   \
                    }                                                                                                  \
                }                                                                                                      \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            NAME##_GraphMatrix* self = (NAME##_GraphMatrix*)malloc(sizeof(NAME##_GraphMatrix));                        \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: allocation failed", __func__);                                                          \
                return ERR_ALLOC_FAILED;                                                                               \
            }                                                                                                          \
            NAME##_GMInt_Vector* row = NULL;                                                                           \
            self->nodes = NULL;                                                                                        \
            self->matrix = NULL;                                                                                       \
            TRY_GO(NAME##_GMNodes_Vector_init(&self->nodes, nodes, len));                                              \
            TRY_GO(NAME##_GMRow_Vector_init(&self->matrix, NULL, 0));                                                  \
            for (int i = 0; i < len; i++) {                                                                            \
                TRY_GO(NAME##_GMInt_Vector_init(&row, NULL, len));                                                     \
                for (int j = 0; j < len; j++) {                                                                        \
                    TRY_GO(NAME##_GMInt_Vector_append(row, INT_MAX));                                                  \
                }                                                                                                      \
                TRY_GO(NAME##_GMRow_Vector_append(self->matrix, row));                                                 \
                row = NULL;                                                                                            \
            }                                                                                                          \
            LOG_TRACE("%s: created nodes=%d", __func__, len);                                                          \
            *out_self = self;                                                                                          \
            return err;                                                                                                \
        cleanup:                                                                                                       \
            LOG_DEBUG("%s: rolled back after %d rows (err=%d)", __func__, NAME##_GMRow_Vector_len(self->matrix), err); \
            if (row != NULL) NAME##_GMInt_Vector_free(row);                                                            \
            if (self->matrix != NULL) {                                                                                \
                int n = NAME##_GMRow_Vector_len(self->matrix);                                                         \
                for (int i = 0; i < n; i++) {                                                                          \
                    NAME##_GMInt_Vector_free(NAME##_GMRow_Vector_getAt(self->matrix, i));                              \
                }                                                                                                      \
                NAME##_GMRow_Vector_free(self->matrix);                                                                \
            }                                                                                                          \
            if (self->nodes != NULL) NAME##_GMNodes_Vector_free(self->nodes);                                          \
            free(self);                                                                                                \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Free the matrix rows, node storage, and graph wrapper.                                                     \
            Time: O(V).                                                                                                \
            Space: O(1) auxiliary.                                                                                     \
        */                                                                                                             \
        static inline void NAME##_GraphMatrix_free(NAME##_GraphMatrix* self) {                                         \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            LOG_TRACE("%s: freed nodes=%d", __func__, NAME##_GMRow_Vector_len(self->matrix));                          \
            int n = NAME##_GMRow_Vector_len(self->matrix);                                                             \
            for (int i = 0; i < n; i++) {                                                                              \
                NAME##_GMInt_Vector_free(NAME##_GMRow_Vector_getAt(self->matrix, i));                                  \
            }                                                                                                          \
            NAME##_GMRow_Vector_free(self->matrix);                                                                    \
            NAME##_GMNodes_Vector_free(self->nodes);                                                                   \
            free(self);                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Create a graph containing the same nodes but no edges.                                                     \
            Time: O(V^2).                                                                                              \
            Space: O(V^2) for the new matrix.                                                                          \
        */                                                                                                             \
        static inline Error NAME##_GraphMatrix_copyEmpty(NAME##_GraphMatrix* self, NAME##_GraphMatrix** out_self) {    \
            if (self == NULL || out_self == NULL) {                                                                    \
                LOG_ERROR("%s: self or out_self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            return NAME##_GraphMatrix_init(out_self, self->nodes->data, NAME##_GMNodes_Vector_len(self->nodes));       \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Find the index of node, or -1 when it is absent.                                                           \
            Time: O(V), excluding comparator cost.                                                                     \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphMatrix_nodeIndex(NAME##_GraphMatrix* self, TYPE node) {                          \
            if (self == NULL) return -1;                                                                               \
            return NAME##_GMNodes_Vector_find(self->nodes, node);                                                      \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the number of graph nodes, or -1 when self is NULL.                                                 \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphMatrix_numNodes(NAME##_GraphMatrix* self) {                                      \
            if (self == NULL) return -1;                                                                               \
            return NAME##_GMNodes_Vector_len(self->nodes);                                                             \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Count the graph edges by scanning the adjacency matrix.                                                    \
            Time: O(V^2).                                                                                              \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphMatrix_numEdges(NAME##_GraphMatrix* self) {                                      \
            if (self == NULL) return -1;                                                                               \
            int n = NAME##_GMNodes_Vector_len(self->nodes);                                                            \
            int res = 0;                                                                                               \
            int diag = 0;                                                                                              \
            for (int i = 0; i < n; i++) {                                                                              \
                NAME##_GMInt_Vector* row = NAME##_GMRow_Vector_getAt(self->matrix, i);                                 \
                for (int j = 0; j < n; j++) {                                                                          \
                    if (NAME##_GMInt_Vector_getAt(row, j) < INT_MAX) {                                                 \
                        if (i == j) {                                                                                  \
                            diag++;                                                                                    \
                        } else {                                                                                       \
                            res++;                                                                                     \
                        }                                                                                              \
                    }                                                                                                  \
                }                                                                                                      \
            }                                                                                                          \
            if (DIRECTED == 0) {                                                                                       \
                res >>= 1;                                                                                             \
            }                                                                                                          \
            res += diag;                                                                                               \
            return res;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the weight of edge from -> to, or INT_MAX when no edge exists or an endpoint is absent.             \
            Time: O(V), including node-index lookups.                                                                  \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphMatrix_edgeWeight(NAME##_GraphMatrix* self, TYPE from, TYPE to) {                \
            if (self == NULL) return INT_MAX;                                                                          \
            int from_idx = NAME##_GraphMatrix_nodeIndex(self, from);                                                   \
            int to_idx = NAME##_GraphMatrix_nodeIndex(self, to);                                                       \
            if (from_idx == -1 || to_idx == -1) return INT_MAX;                                                        \
            int w = NAME##_GMInt_Vector_getAt(NAME##_GMRow_Vector_getAt(self->matrix, from_idx), to_idx);              \
            LOG_TRACE("%s: %d->%d weight=%d", __func__, from_idx, to_idx, w);                                          \
            return w;                                                                                                  \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Add or update an edge. INT_MAX is reserved to represent no edge.                                           \
            Time: O(V), including node-index lookups.                                                                  \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_GraphMatrix_addEdge(NAME##_GraphMatrix* self, TYPE from, TYPE to, int weight) {     \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (weight == INT_MAX) {                                                                                   \
                LOG_ERROR("%s: weight INT_MAX is reserved for 'no edge'", __func__);                                   \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int from_idx = NAME##_GraphMatrix_nodeIndex(self, from);                                                   \
            int to_idx = NAME##_GraphMatrix_nodeIndex(self, to);                                                       \
            if (from_idx == -1 || to_idx == -1) {                                                                      \
                LOG_ERROR("%s: node not in graph (from_idx=%d to_idx=%d)", __func__, from_idx, to_idx);                \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            NAME##_GMInt_Vector* row_from = NAME##_GMRow_Vector_getAt(self->matrix, from_idx);                         \
            int old = NAME##_GMInt_Vector_getAt(row_from, to_idx);                                                     \
            if (old > weight) {                                                                                        \
                NAME##_GMInt_Vector_setAt(row_from, to_idx, weight);                                                   \
            }                                                                                                          \
            LOG_DEBUG(                                                                                                 \
                "%s: %d->%d %s, weight=%d",                                                                            \
                __func__,                                                                                              \
                from_idx,                                                                                              \
                to_idx,                                                                                                \
                old == INT_MAX ? "added" : (weight < old ? "lowered" : "kept"),                                        \
                weight);                                                                                               \
            if (DIRECTED == 0) {                                                                                       \
                NAME##_GMInt_Vector* row_to = NAME##_GMRow_Vector_getAt(self->matrix, to_idx);                         \
                old = NAME##_GMInt_Vector_getAt(row_to, from_idx);                                                     \
                if (old > weight) {                                                                                    \
                    NAME##_GMInt_Vector_setAt(row_to, from_idx, weight);                                               \
                }                                                                                                      \
                LOG_DEBUG(                                                                                             \
                    "%s: %d->%d %s, weight=%d",                                                                        \
                    __func__,                                                                                          \
                    to_idx,                                                                                            \
                    from_idx,                                                                                          \
                    old == INT_MAX ? "added" : (weight < old ? "lowered" : "kept"),                                    \
                    weight);                                                                                           \
            }                                                                                                          \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Remove edge from -> to if present; removing an absent edge is a no-op.                                     \
            Time: O(V), including node-index lookups.                                                                  \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_GraphMatrix_removeEdge(NAME##_GraphMatrix* self, TYPE from, TYPE to) {              \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int from_idx = NAME##_GraphMatrix_nodeIndex(self, from);                                                   \
            int to_idx = NAME##_GraphMatrix_nodeIndex(self, to);                                                       \
            if (from_idx == -1 || to_idx == -1) {                                                                      \
                LOG_ERROR("%s: node not in graph (from_idx=%d to_idx=%d)", __func__, from_idx, to_idx);                \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (NAME##_GMInt_Vector_getAt(NAME##_GMRow_Vector_getAt(self->matrix, from_idx), to_idx) == INT_MAX) {     \
                LOG_WARN("%s: edge %d->%d not present, nothing removed", __func__, from_idx, to_idx);                  \
                return ERR_NONE;                                                                                       \
            }                                                                                                          \
            NAME##_GMInt_Vector_setAt(NAME##_GMRow_Vector_getAt(self->matrix, from_idx), to_idx, INT_MAX);             \
            LOG_DEBUG("%s: removed %d->%d", __func__, from_idx, to_idx);                                               \
            if (DIRECTED == 0 && from_idx != to_idx) {                                                                 \
                NAME##_GMInt_Vector_setAt(NAME##_GMRow_Vector_getAt(self->matrix, to_idx), from_idx, INT_MAX);         \
                LOG_DEBUG("%s: removed %d->%d", __func__, to_idx, from_idx);                                           \
            }                                                                                                          \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Add a node and expand the matrix with a new row and column initialized to no-edge values.                  \
            Time: O(V^2).                                                                                              \
            Space: O(V) additional cells for the new row/column, excluding the existing matrix.                        \
        */                                                                                                             \
        static inline Error NAME##_GraphMatrix_addNode(NAME##_GraphMatrix* self, TYPE node) {                          \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            if (-1 != NAME##_GraphMatrix_nodeIndex(self, node)) {                                                      \
                LOG_WARN("%s: node already present, nothing added", __func__);                                         \
                return err;                                                                                            \
            }                                                                                                          \
            int n = NAME##_GMNodes_Vector_len(self->nodes);                                                            \
            int columns_added = 0;                                                                                     \
            NAME##_GMInt_Vector* new_row = NULL;                                                                       \
            TRY(NAME##_GMNodes_Vector_append(self->nodes, node));                                                      \
            for (int i = 0; i < n; i++) {                                                                              \
                TRY_GO(NAME##_GMInt_Vector_append(NAME##_GMRow_Vector_getAt(self->matrix, i), INT_MAX));               \
                columns_added += 1;                                                                                    \
            }                                                                                                          \
            TRY_GO(NAME##_GMInt_Vector_init(&new_row, NULL, 0));                                                       \
            for (int j = 0; j <= n; j++) {                                                                             \
                TRY_GO(NAME##_GMInt_Vector_append(new_row, INT_MAX));                                                  \
            }                                                                                                          \
            TRY_GO(NAME##_GMRow_Vector_append(self->matrix, new_row));                                                 \
            new_row = NULL;                                                                                            \
            LOG_DEBUG("%s: added index=%d, nodes=%d", __func__, n, n + 1);                                             \
            return err;                                                                                                \
        cleanup:                                                                                                       \
            LOG_DEBUG("%s: rolled back %d columns (err=%d)", __func__, columns_added, err);                            \
            if (new_row != NULL) NAME##_GMInt_Vector_free(new_row);                                                    \
            for (int i = 0; i < columns_added; i++) {                                                                  \
                NAME##_GMInt_Vector_pop(NAME##_GMRow_Vector_getAt(self->matrix, i), -1, NULL);                         \
            }                                                                                                          \
            if (NAME##_GMNodes_Vector_len(self->nodes) > n) {                                                          \
                NAME##_GMNodes_Vector_pop(self->nodes, -1, NULL);                                                      \
            }                                                                                                          \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Remove a node and its incident row/column from the adjacency matrix.                                       \
            Time: O(V^2).                                                                                              \
            Space: O(V) auxiliary, excluding the matrix storage.                                                       \
        */                                                                                                             \
        static inline Error NAME##_GraphMatrix_removeNode(NAME##_GraphMatrix* self, TYPE node) {                       \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int idx = NAME##_GraphMatrix_nodeIndex(self, node);                                                        \
            if (idx == -1) {                                                                                           \
                LOG_WARN("%s: node not present, nothing removed", __func__);                                           \
                return ERR_NONE;                                                                                       \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            int n = 0;                                                                                                 \
            NAME##_GMInt_Vector* removed_row = NULL;                                                                   \
            TRY_GO(NAME##_GMRow_Vector_swapRemove(self->matrix, idx, &removed_row));                                   \
            TRY_GO(NAME##_GMNodes_Vector_swapRemove(self->nodes, idx, NULL));                                          \
            n = NAME##_GMRow_Vector_len(self->matrix);                                                                 \
            for (int i = 0; i < n; i++) {                                                                              \
                TRY_GO(NAME##_GMInt_Vector_swapRemove(NAME##_GMRow_Vector_getAt(self->matrix, i), idx, NULL));         \
            }                                                                                                          \
            NAME##_GMInt_Vector_free(removed_row);                                                                     \
            LOG_DEBUG("%s: removed index=%d, nodes=%d", __func__, idx, n);                                             \
            return ERR_NONE;                                                                                           \
        cleanup:                                                                                                       \
            LOG_ERROR("%s: removal failed mid-operation; graph may be partially modified (err=%d)", __func__, err);    \
            if (removed_row != NULL) NAME##_GMInt_Vector_free(removed_row);                                            \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Count outgoing edges from node.                                                                            \
            Time: O(V), including node lookup and row scan.                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphMatrix_outDegree(NAME##_GraphMatrix* self, TYPE node) {                          \
            if (self == NULL) return -1;                                                                               \
            int idx = NAME##_GraphMatrix_nodeIndex(self, node);                                                        \
            if (idx == -1) return -1;                                                                                  \
            int n = NAME##_GMNodes_Vector_len(self->nodes);                                                            \
            NAME##_GMInt_Vector* row = NAME##_GMRow_Vector_getAt(self->matrix, idx);                                   \
            int res = 0;                                                                                               \
            for (int i = 0; i < n; i++) {                                                                              \
                if (NAME##_GMInt_Vector_getAt(row, i) < INT_MAX) res++;                                                \
            }                                                                                                          \
            return res;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Count incoming edges to node.                                                                              \
            Time: O(V), including node lookup and column scan.                                                         \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphMatrix_inDegree(NAME##_GraphMatrix* self, TYPE node) {                           \
            if (self == NULL) return -1;                                                                               \
            int idx = NAME##_GraphMatrix_nodeIndex(self, node);                                                        \
            if (idx == -1) return -1;                                                                                  \
            int n = NAME##_GMNodes_Vector_len(self->nodes);                                                            \
            int res = 0;                                                                                               \
            for (int i = 0; i < n; i++) {                                                                              \
                if (NAME##_GMInt_Vector_getAt(NAME##_GMRow_Vector_getAt(self->matrix, i), idx) < INT_MAX) res++;       \
            }                                                                                                          \
            return res;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the degree according to DIRECTED:                                                                   \
            out-degree for undirected graphs,                                                                          \
            out-degree plus in-degree for directed graphs.                                                             \
            Time: O(V).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphMatrix_degree(NAME##_GraphMatrix* self, TYPE node) {                             \
            int out = NAME##_GraphMatrix_outDegree(self, node);                                                        \
            if (out < 0) return -1;                                                                                    \
            return out + ((DIRECTED == 0) ? 0 : NAME##_GraphMatrix_inDegree(self, node));                              \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the node index of the i-th outgoing neighbor, or -1 when absent.                                    \
            Time: O(V).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphMatrix_neighbor(NAME##_GraphMatrix* self, TYPE node, int i) {                    \
            if (self == NULL) return -1;                                                                               \
            int idx = NAME##_GraphMatrix_nodeIndex(self, node);                                                        \
            if (idx == -1) return -1;                                                                                  \
            int n = NAME##_GMNodes_Vector_len(self->nodes);                                                            \
            NAME##_GMInt_Vector* row = NAME##_GMRow_Vector_getAt(self->matrix, idx);                                   \
            int k = 0;                                                                                                 \
            for (int j = 0; j < n; j++) {                                                                              \
                if (NAME##_GMInt_Vector_getAt(row, j) < INT_MAX) {                                                     \
                    if (k == i) return j;                                                                              \
                    k++;                                                                                               \
                }                                                                                                      \
            }                                                                                                          \
            LOG_TRACE("%s: no neighbor at position %d", __func__, i);                                                  \
            return -1;                                                                                                 \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Print the adjacency matrix.                                                                                \
            Time: O(V^2).                                                                                              \
            Space: O(1) auxiliary.                                                                                     \
        */                                                                                                             \
        static inline void NAME##_GraphMatrix_print(NAME##_GraphMatrix* self) {                                        \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            int n = NAME##_GMNodes_Vector_len(self->nodes);                                                            \
            fprintf(stderr, "Matrix:\n");                                                                              \
            fprintf(stderr, "x ");                                                                                     \
            for (int i = 0; i < n; i++) fprintf(stderr, "%d ", i + 1);                                                 \
            fprintf(stderr, "\n");                                                                                     \
            for (int i = 0; i < n; i++) {                                                                              \
                fprintf(stderr, "%d ", i + 1);                                                                         \
                NAME##_GMInt_Vector* row = NAME##_GMRow_Vector_getAt(self->matrix, i);                                 \
                for (int j = 0; j < n; j++) {                                                                          \
                    fprintf(stderr, "%d ", NAME##_GMInt_Vector_getAt(row, j));                                         \
                }                                                                                                      \
                fprintf(stderr, "\n");                                                                                 \
            }                                                                                                          \
        }

    #pragma endregion

    #pragma region GraphList

    /**
        Graph with adjacency list representation.
        Storage:
            nodes   : Vector<TYPE>
            list    : Vector<Vector<GraphListEdge*>*>
            out_deg : Vector<int>
            in_deg  : Vector<int>
        Single edge per (from,to); addEdge keeps minimum weight.
        Storage: O(V + E). Node lookup: O(V); adjacency lookup: O(out-degree).
        Edge count/free: O(V + E); a node removal may take O(V^2 + E).
    */
    #define GraphList(NAME, TYPE, DIRECTED, CMP_FUNC)                                                                  \
        struct NAME##_GraphListEdge {                                                                                  \
            TYPE dest;                                                                                                 \
            int weight;                                                                                                \
        } typedef NAME##_GraphListEdge;                                                                                \
                                                                                                                       \
        VectorBuilder(NAME##_GraphListEdge, NAME##_GraphListEdge*, 2, 0)                                               \
            VectorBuilder(NAME##_GLList, NAME##_GraphListEdge_Vector*, 2, 0) VectorBuilder(NAME##_GLDeg, int, 2, 0)    \
                VectorBuilder(NAME##_GLNodes, TYPE, 2, CMP_FUNC)                                                       \
                                                                                                                       \
                    struct NAME##_GraphList {                                                                          \
            NAME##_GLList_Vector* list;                                                                                \
            NAME##_GLDeg_Vector* out_deg;                                                                              \
            NAME##_GLDeg_Vector* in_deg;                                                                               \
            NAME##_GLNodes_Vector* nodes;                                                                              \
        } typedef NAME##_GraphList;                                                                                    \
                                                                                                                       \
        /**                                                                                                            \
            Compare node values using CMP_FUNC or the default relational comparison.                                   \
            Time: O(1), excluding the user comparator cost.                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphList__compare(TYPE a, TYPE b) {                                                  \
            int (*_cmp)(TYPE, TYPE) = (int (*)(TYPE, TYPE))(CMP_FUNC);                                                 \
            if (_cmp != NULL) return _cmp(a, b);                                                                       \
            return (a > b) - (a < b);                                                                                  \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Find dest in one adjacency list and return its position, or -1 when absent.                                \
            Time: O(d), where d is the source node out-degree.                                                         \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphList__edgeIndex(NAME##_GraphListEdge_Vector* list, TYPE dest) {                  \
            if (list == NULL) return -1;                                                                               \
            for (int i = 0; i < NAME##_GraphListEdge_Vector_len(list); i++) {                                          \
                NAME##_GraphListEdge* edge = NAME##_GraphListEdge_Vector_getAt(list, i);                               \
                if (edge != NULL && NAME##_GraphList__compare(edge->dest, dest) == 0) return i;                        \
            }                                                                                                          \
            return -1;                                                                                                 \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Insert or update one directed adjacency arc; an existing arc keeps the lower weight.                       \
            Time: O(d) amortized, where d is the source out-degree.                                                    \
            Space: O(1) auxiliary; O(1) for the newly allocated arc.                                                   \
        */                                                                                                             \
        static inline Error NAME##_GraphList__appendArc(                                                               \
            NAME##_GraphList* self, int from_idx, int to_idx, TYPE dest, int weight) {                                 \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (self->nodes == NULL || self->list == NULL || self->out_deg == NULL || self->in_deg == NULL) {          \
                LOG_FATAL("%s: graph corrupted: NULL internal vector", __func__);                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int n = NAME##_GLNodes_Vector_len(self->nodes);                                                            \
            if (NAME##_GLList_Vector_len(self->list) != n || NAME##_GLDeg_Vector_len(self->out_deg) != n ||            \
                NAME##_GLDeg_Vector_len(self->in_deg) != n) {                                                          \
                LOG_FATAL(                                                                                             \
                    "%s: graph corrupted: nodes=%d list=%d out_deg=%d in_deg=%d",                                      \
                    __func__,                                                                                          \
                    n,                                                                                                 \
                    NAME##_GLList_Vector_len(self->list),                                                              \
                    NAME##_GLDeg_Vector_len(self->out_deg),                                                            \
                    NAME##_GLDeg_Vector_len(self->in_deg));                                                            \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (from_idx < 0 || from_idx >= n || to_idx < 0 || to_idx >= n) {                                          \
                LOG_ERROR("%s: arc index out of range (from=%d to=%d nodes=%d)", __func__, from_idx, to_idx, n);       \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            NAME##_GraphListEdge_Vector* list = NAME##_GLList_Vector_getAt(self->list, from_idx);                      \
            if (list == NULL) {                                                                                        \
                LOG_FATAL("%s: graph corrupted: NULL adjacency list at index %d", __func__, from_idx);                 \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int edge_idx = NAME##_GraphList__edgeIndex(list, dest);                                                    \
            if (edge_idx >= 0) {                                                                                       \
                NAME##_GraphListEdge* existing = NAME##_GraphListEdge_Vector_getAt(list, edge_idx);                    \
                if (existing == NULL) {                                                                                \
                    LOG_FATAL("%s: graph corrupted: NULL edge at %d->%d", __func__, from_idx, to_idx);                 \
                    return ERR_INVALID_ARGUMENT;                                                                       \
                }                                                                                                      \
                LOG_DEBUG(                                                                                             \
                    "%s: %d->%d %s, weight %d -> %d",                                                                  \
                    __func__,                                                                                          \
                    from_idx,                                                                                          \
                    to_idx,                                                                                            \
                    weight < existing->weight ? "lowered" : "kept",                                                    \
                    existing->weight,                                                                                  \
                    weight);                                                                                           \
                if (weight < existing->weight) {                                                                       \
                    existing->weight = weight;                                                                         \
                }                                                                                                      \
                return ERR_NONE;                                                                                       \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            NAME##_GraphListEdge* edge = NULL;                                                                         \
            edge = (NAME##_GraphListEdge*)malloc(sizeof(*edge));                                                       \
            if (edge == NULL) {                                                                                        \
                LOG_ERROR("%s: allocation failed for edge %d->%d", __func__, from_idx, to_idx);                        \
                return ERR_ALLOC_FAILED;                                                                               \
            }                                                                                                          \
            edge->dest = dest;                                                                                         \
            edge->weight = weight;                                                                                     \
            err = NAME##_GraphListEdge_Vector_append(list, edge);                                                      \
            if (err != ERR_NONE) {                                                                                     \
                goto cleanup;                                                                                          \
            }                                                                                                          \
            edge = NULL;                                                                                               \
            NAME##_GLDeg_Vector_setAt(                                                                                 \
                self->out_deg, from_idx, NAME##_GLDeg_Vector_getAt(self->out_deg, from_idx) + 1);                      \
            NAME##_GLDeg_Vector_setAt(self->in_deg, to_idx, NAME##_GLDeg_Vector_getAt(self->in_deg, to_idx) + 1);      \
            LOG_DEBUG(                                                                                                 \
                "%s: added %d->%d weight=%d out_deg=%d in_deg=%d",                                                     \
                __func__,                                                                                              \
                from_idx,                                                                                              \
                to_idx,                                                                                                \
                weight,                                                                                                \
                NAME##_GLDeg_Vector_getAt(self->out_deg, from_idx),                                                    \
                NAME##_GLDeg_Vector_getAt(self->in_deg, to_idx));                                                      \
            return ERR_NONE;                                                                                           \
        cleanup:                                                                                                       \
            free(edge);                                                                                                \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Remove one directed adjacency arc, update degree counters, and free its edge record.                       \
            Time: O(d), where d is the source out-degree.                                                              \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_GraphList__removeArc(NAME##_GraphList* self, int from_idx, int to_idx) {            \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (self->nodes == NULL || self->list == NULL || self->out_deg == NULL || self->in_deg == NULL) {          \
                LOG_FATAL("%s: graph corrupted: NULL internal vector", __func__);                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int n = NAME##_GLNodes_Vector_len(self->nodes);                                                            \
            if (NAME##_GLList_Vector_len(self->list) != n || NAME##_GLDeg_Vector_len(self->out_deg) != n ||            \
                NAME##_GLDeg_Vector_len(self->in_deg) != n) {                                                          \
                LOG_FATAL(                                                                                             \
                    "%s: graph corrupted: nodes=%d list=%d out_deg=%d in_deg=%d",                                      \
                    __func__,                                                                                          \
                    n,                                                                                                 \
                    NAME##_GLList_Vector_len(self->list),                                                              \
                    NAME##_GLDeg_Vector_len(self->out_deg),                                                            \
                    NAME##_GLDeg_Vector_len(self->in_deg));                                                            \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (from_idx < 0 || from_idx >= n || to_idx < 0 || to_idx >= n) {                                          \
                LOG_ERROR("%s: arc index out of range (from=%d to=%d nodes=%d)", __func__, from_idx, to_idx, n);       \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            NAME##_GraphListEdge_Vector* list = NAME##_GLList_Vector_getAt(self->list, from_idx);                      \
            if (list == NULL) {                                                                                        \
                LOG_FATAL("%s: graph corrupted: NULL adjacency list at index %d", __func__, from_idx);                 \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            TYPE dest = NAME##_GLNodes_Vector_getAt(self->nodes, to_idx);                                              \
            int edge_idx = NAME##_GraphList__edgeIndex(list, dest);                                                    \
            if (edge_idx < 0) {                                                                                        \
                LOG_TRACE("%s: arc %d->%d not present", __func__, from_idx, to_idx);                                   \
                return ERR_NONE;                                                                                       \
            }                                                                                                          \
            int out_degree = NAME##_GLDeg_Vector_getAt(self->out_deg, from_idx);                                       \
            int in_degree = NAME##_GLDeg_Vector_getAt(self->in_deg, to_idx);                                           \
            if (out_degree <= 0 || in_degree <= 0) {                                                                   \
                LOG_FATAL(                                                                                             \
                    "%s: graph corrupted: arc %d->%d exists but out_deg=%d in_deg=%d",                                 \
                    __func__,                                                                                          \
                    from_idx,                                                                                          \
                    to_idx,                                                                                            \
                    out_degree,                                                                                        \
                    in_degree);                                                                                        \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            NAME##_GraphListEdge* removed = NULL;                                                                      \
            Error err = NAME##_GraphListEdge_Vector_pop(list, edge_idx, &removed);                                     \
            if (err != ERR_NONE) {                                                                                     \
                return err;                                                                                            \
            }                                                                                                          \
            free(removed);                                                                                             \
            NAME##_GLDeg_Vector_setAt(self->out_deg, from_idx, out_degree - 1);                                        \
            NAME##_GLDeg_Vector_setAt(self->in_deg, to_idx, in_degree - 1);                                            \
            LOG_DEBUG(                                                                                                 \
                "%s: removed %d->%d out_deg=%d in_deg=%d", __func__, from_idx, to_idx, out_degree - 1, in_degree - 1); \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Free every edge record owned by one adjacency list and then free the list Vector.                          \
            Time: O(d).                                                                                                \
            Space: O(1) auxiliary.                                                                                     \
        */                                                                                                             \
        static inline void NAME##_GraphList__freeArcList(NAME##_GraphListEdge_Vector* list) {                          \
            if (list == NULL) {                                                                                        \
                return;                                                                                                \
            }                                                                                                          \
            int n = NAME##_GraphListEdge_Vector_len(list);                                                             \
            for (int i = 0; i < n; i++) {                                                                              \
                free(NAME##_GraphListEdge_Vector_getAt(list, i));                                                      \
            }                                                                                                          \
            NAME##_GraphListEdge_Vector_free(list);                                                                    \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Roll back nodes and adjacency lists appended after old_n during a failed multi-step operation.             \
            Time: O(k + E_k), for k appended nodes and E_k arcs owned by them.                                         \
            Space: O(1) auxiliary.                                                                                     \
        */                                                                                                             \
        static inline void NAME##_GraphList__rollbackNodeAppend(NAME##_GraphList* self, int old_n) {                   \
            if (self == NULL || old_n < 0) {                                                                           \
                return;                                                                                                \
            }                                                                                                          \
            while (NAME##_GLList_Vector_len(self->list) > old_n) {                                                     \
                NAME##_GraphListEdge_Vector* list = NULL;                                                              \
                if (NAME##_GLList_Vector_pop(self->list, -1, &list) != ERR_NONE) {                                     \
                    break;                                                                                             \
                }                                                                                                      \
                NAME##_GraphList__freeArcList(list);                                                                   \
            }                                                                                                          \
            while (NAME##_GLDeg_Vector_len(self->in_deg) > old_n) {                                                    \
                if (NAME##_GLDeg_Vector_pop(self->in_deg, -1, NULL) != ERR_NONE) {                                     \
                    break;                                                                                             \
                }                                                                                                      \
            }                                                                                                          \
            while (NAME##_GLDeg_Vector_len(self->out_deg) > old_n) {                                                   \
                if (NAME##_GLDeg_Vector_pop(self->out_deg, -1, NULL) != ERR_NONE) {                                    \
                    break;                                                                                             \
                }                                                                                                      \
            }                                                                                                          \
            while (NAME##_GLNodes_Vector_len(self->nodes) > old_n) {                                                   \
                if (NAME##_GLNodes_Vector_pop(self->nodes, -1, NULL) != ERR_NONE) {                                    \
                    break;                                                                                             \
                }                                                                                                      \
            }                                                                                                          \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Create an adjacency-list graph from a node array. Duplicate nodes are rejected; every node receives an     \
           empty adjacency list and degree counters. Time: O(V^2) because duplicate nodes are checked pairwise. Space: \
           O(V) for nodes, adjacency-list headers, and degree arrays.                                                  \
        */                                                                                                             \
        static inline Error NAME##_GraphList_init(NAME##_GraphList** out_self, TYPE* nodes, int len) {                 \
            if (out_self == NULL || len < 0 || (len > 0 && nodes == NULL)) {                                           \
                LOG_ERROR("%s: invalid argument (out_self=%p len=%d)", __func__, (void*)out_self, len);                \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            for (int i = 0; i < len; i++) {                                                                            \
                for (int j = 0; j < i; j++) {                                                                          \
                    if (NAME##_GraphList__compare(nodes[i], nodes[j]) == 0) {                                          \
                        LOG_ERROR("%s: duplicate node at positions %d and %d", __func__, j, i);                        \
                        return ERR_INVALID_ARGUMENT;                                                                   \
                    }                                                                                                  \
                }                                                                                                      \
            }                                                                                                          \
            NAME##_GraphList* self = (NAME##_GraphList*)malloc(sizeof(NAME##_GraphList));                              \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: allocation failed", __func__);                                                          \
                return ERR_ALLOC_FAILED;                                                                               \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            NAME##_GraphListEdge_Vector* row = NULL;                                                                   \
            self->list = NULL;                                                                                         \
            self->out_deg = NULL;                                                                                      \
            self->in_deg = NULL;                                                                                       \
            self->nodes = NULL;                                                                                        \
            TRY_GO(NAME##_GLList_Vector_init(&self->list, NULL, 0));                                                   \
            TRY_GO(NAME##_GLDeg_Vector_init(&self->out_deg, NULL, 0));                                                 \
            TRY_GO(NAME##_GLDeg_Vector_init(&self->in_deg, NULL, 0));                                                  \
            TRY_GO(NAME##_GLNodes_Vector_init(&self->nodes, nodes, len));                                              \
            for (int i = 0; i < len; i++) {                                                                            \
                TRY_GO(NAME##_GraphListEdge_Vector_init(&row, NULL, 0));                                               \
                TRY_GO(NAME##_GLList_Vector_append(self->list, row));                                                  \
                row = NULL;                                                                                            \
                TRY_GO(NAME##_GLDeg_Vector_append(self->out_deg, 0));                                                  \
                TRY_GO(NAME##_GLDeg_Vector_append(self->in_deg, 0));                                                   \
            }                                                                                                          \
            LOG_TRACE("%s: created nodes=%d", __func__, len);                                                          \
            *out_self = self;                                                                                          \
            return err;                                                                                                \
        cleanup:                                                                                                       \
            LOG_DEBUG("%s: rolled back (err=%d)", __func__, err);                                                      \
            if (row != NULL) NAME##_GraphListEdge_Vector_free(row);                                                    \
            if (self->list != NULL) {                                                                                  \
                int n = NAME##_GLList_Vector_len(self->list);                                                          \
                for (int i = 0; i < n; i++) {                                                                          \
                    NAME##_GraphListEdge_Vector_free(NAME##_GLList_Vector_getAt(self->list, i));                       \
                }                                                                                                      \
                NAME##_GLList_Vector_free(self->list);                                                                 \
            }                                                                                                          \
            if (self->out_deg != NULL) NAME##_GLDeg_Vector_free(self->out_deg);                                        \
            if (self->in_deg != NULL) NAME##_GLDeg_Vector_free(self->in_deg);                                          \
            if (self->nodes != NULL) NAME##_GLNodes_Vector_free(self->nodes);                                          \
                                                                                                                       \
            free(self);                                                                                                \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Free every adjacency list and edge record, then release all graph vectors and the wrapper.                 \
            Time: O(V + E).                                                                                            \
            Space: O(1) auxiliary.                                                                                     \
        */                                                                                                             \
        static inline void NAME##_GraphList_free(NAME##_GraphList* self) {                                             \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            LOG_TRACE("%s: freed nodes=%d", __func__, NAME##_GLList_Vector_len(self->list));                           \
            int n = NAME##_GLList_Vector_len(self->list);                                                              \
            for (int i = 0; i < n; i++) {                                                                              \
                NAME##_GraphList__freeArcList(NAME##_GLList_Vector_getAt(self->list, i));                              \
            }                                                                                                          \
            NAME##_GLList_Vector_free(self->list);                                                                     \
            NAME##_GLNodes_Vector_free(self->nodes);                                                                   \
            NAME##_GLDeg_Vector_free(self->out_deg);                                                                   \
            NAME##_GLDeg_Vector_free(self->in_deg);                                                                    \
            free(self);                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Create a graph containing the same nodes but no edges.                                                     \
            Time: O(V^2) because initialization checks node uniqueness.                                                \
            Space: O(V).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_GraphList_copyEmpty(NAME##_GraphList* self, NAME##_GraphList** out_self) {          \
            if (self == NULL || out_self == NULL) {                                                                    \
                LOG_ERROR("%s: self or out_self is NULL", __func__);                                                   \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            return NAME##_GraphList_init(out_self, self->nodes->data, NAME##_GLNodes_Vector_len(self->nodes));         \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Find the index of node, or -1 when it is absent.                                                           \
            Time: O(V), excluding comparator cost.                                                                     \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphList_nodeIndex(NAME##_GraphList* self, TYPE node) {                              \
            if (self == NULL) return -1;                                                                               \
            return NAME##_GLNodes_Vector_find(self->nodes, node);                                                      \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the number of graph nodes, or -1 when self is NULL.                                                 \
            Time: O(1).                                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphList_numNodes(NAME##_GraphList* self) {                                          \
            if (self == NULL) return -1;                                                                               \
            return NAME##_GLNodes_Vector_len(self->nodes);                                                             \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Count logical graph edges by traversing all adjacency lists.                                               \
            Time: O(V + E).                                                                                            \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphList_numEdges(NAME##_GraphList* self) {                                          \
            if (self == NULL) return -1;                                                                               \
            int n = NAME##_GraphList_numNodes(self);                                                                   \
            int res = 0;                                                                                               \
            int diag = 0;                                                                                              \
            for (int i = 0; i < n; i++) {                                                                              \
                NAME##_GraphListEdge_Vector* list = NAME##_GLList_Vector_getAt(self->list, i);                         \
                TYPE node = NAME##_GLNodes_Vector_getAt(self->nodes, i);                                               \
                for (int j = 0; j < NAME##_GraphListEdge_Vector_len(list); j++) {                                      \
                    NAME##_GraphListEdge* edge = NAME##_GraphListEdge_Vector_getAt(list, j);                           \
                    if (NAME##_GraphList__compare(node, edge->dest) == 0) {                                            \
                        diag += 1;                                                                                     \
                    } else {                                                                                           \
                        res += 1;                                                                                      \
                    }                                                                                                  \
                }                                                                                                      \
            }                                                                                                          \
            if (DIRECTED == 0) {                                                                                       \
                res >>= 1;                                                                                             \
            }                                                                                                          \
            res += diag;                                                                                               \
            return res;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the weight of edge from -> to, or INT_MAX when no edge exists or an endpoint is absent.             \
            Time: O(V + d(from)).                                                                                      \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphList_edgeWeight(NAME##_GraphList* self, TYPE from, TYPE to) {                    \
            if (self == NULL) return INT_MAX;                                                                          \
            int from_idx = NAME##_GraphList_nodeIndex(self, from);                                                     \
            int to_idx = NAME##_GraphList_nodeIndex(self, to);                                                         \
            if (from_idx == -1 || to_idx == -1) return INT_MAX;                                                        \
            NAME##_GraphListEdge_Vector* list = NAME##_GLList_Vector_getAt(self->list, from_idx);                      \
            for (int i = 0; i < NAME##_GraphListEdge_Vector_len(list); i++) {                                          \
                NAME##_GraphListEdge* edge = NAME##_GraphListEdge_Vector_getAt(list, i);                               \
                if (NAME##_GraphList__compare(to, edge->dest) == 0) {                                                  \
                    LOG_TRACE("%s: %d->%d weight=%d", __func__, from_idx, to_idx, edge->weight);                       \
                    return edge->weight;                                                                               \
                }                                                                                                      \
            }                                                                                                          \
            return INT_MAX;                                                                                            \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Add or update an edge; undirected graphs store the reverse arc as well. A duplicate edge retains the       \
           minimum weight. INT_MAX is reserved for no edge. Time: O(V + d(from) + d(to)). Space: O(1) auxiliary; O(1)  \
           per newly allocated arc.                                                                                    \
        */                                                                                                             \
        static inline Error NAME##_GraphList_addEdge(NAME##_GraphList* self, TYPE from, TYPE to, int weight) {         \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (weight == INT_MAX) {                                                                                   \
                LOG_ERROR("%s: weight INT_MAX is reserved for 'no edge'", __func__);                                   \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int from_idx = NAME##_GraphList_nodeIndex(self, from);                                                     \
            int to_idx = NAME##_GraphList_nodeIndex(self, to);                                                         \
            if (from_idx == -1 || to_idx == -1) {                                                                      \
                LOG_ERROR("%s: node not in graph (from_idx=%d to_idx=%d)", __func__, from_idx, to_idx);                \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            int first_done = 0;                                                                                        \
            int old_weight = NAME##_GraphList_edgeWeight(self, from, to);                                              \
            TRY_GO(NAME##_GraphList__appendArc(self, from_idx, to_idx, to, weight));                                   \
            LOG_TRACE("%s: first arc %d->%d committed", __func__, from_idx, to_idx);                                   \
            first_done = 1;                                                                                            \
            if (DIRECTED == 0 && from_idx != to_idx) {                                                                 \
                TRY_GO(NAME##_GraphList__appendArc(self, to_idx, from_idx, from, weight));                             \
            }                                                                                                          \
            return err;                                                                                                \
        cleanup:                                                                                                       \
            /* Second arc failed: undo the first so the graph stays symmetric. */                                      \
            if (first_done) {                                                                                          \
                LOG_DEBUG(                                                                                             \
                    "%s: second arc failed (err=%d), %s",                                                              \
                    __func__,                                                                                          \
                    err,                                                                                               \
                    old_weight == INT_MAX ? "removing the new first arc" : "restoring the old first-arc weight");      \
                if (old_weight == INT_MAX) {                                                                           \
                    /* Arc was newly created: remove it (fixes edge, out_deg and in_deg). */                           \
                    NAME##_GraphList__removeArc(self, from_idx, to_idx);                                               \
                } else {                                                                                               \
                    /* Arc already existed and only had its weight lowered: restore it. */                             \
                    NAME##_GraphListEdge_Vector* row = NAME##_GLList_Vector_getAt(self->list, from_idx);               \
                    int e = NAME##_GraphList__edgeIndex(row, to);                                                      \
                    if (e >= 0) NAME##_GraphListEdge_Vector_getAt(row, e)->weight = old_weight;                        \
                }                                                                                                      \
            }                                                                                                          \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Remove edge from -> to and its reverse arc for an undirected non-self edge.                                \
            Time: O(V + d(from) + d(to)).                                                                              \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline Error NAME##_GraphList_removeEdge(NAME##_GraphList* self, TYPE from, TYPE to) {                  \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int from_idx = NAME##_GraphList_nodeIndex(self, from);                                                     \
            int to_idx = NAME##_GraphList_nodeIndex(self, to);                                                         \
            if (from_idx == -1 || to_idx == -1) {                                                                      \
                LOG_ERROR("%s: node not in graph (from_idx=%d to_idx=%d)", __func__, from_idx, to_idx);                \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (NAME##_GraphList_edgeWeight(self, from, to) == INT_MAX) {                                              \
                LOG_WARN("%s: edge %d->%d not present, nothing removed", __func__, from_idx, to_idx);                  \
                return ERR_NONE;                                                                                       \
            }                                                                                                          \
            TRY(NAME##_GraphList__removeArc(self, from_idx, to_idx));                                                  \
            if (DIRECTED == 0 && from_idx != to_idx) {                                                                 \
                TRY(NAME##_GraphList__removeArc(self, to_idx, from_idx));                                              \
            }                                                                                                          \
            return ERR_NONE;                                                                                           \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Append a node, an empty adjacency list, and zeroed degree counters.                                        \
            Time: O(V) for duplicate-node lookup; O(1) amortized append work.                                          \
            Space: O(1) auxiliary plus O(1) storage for the new node/list headers.                                     \
        */                                                                                                             \
        static inline Error NAME##_GraphList_addNode(NAME##_GraphList* self, TYPE node) {                              \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (self->nodes == NULL || self->list == NULL || self->out_deg == NULL || self->in_deg == NULL) {          \
                LOG_FATAL("%s: graph corrupted: NULL internal vector", __func__);                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int n = NAME##_GLNodes_Vector_len(self->nodes);                                                            \
            if (NAME##_GLList_Vector_len(self->list) != n || NAME##_GLDeg_Vector_len(self->out_deg) != n ||            \
                NAME##_GLDeg_Vector_len(self->in_deg) != n) {                                                          \
                LOG_FATAL(                                                                                             \
                    "%s: graph corrupted: nodes=%d list=%d out_deg=%d in_deg=%d",                                      \
                    __func__,                                                                                          \
                    n,                                                                                                 \
                    NAME##_GLList_Vector_len(self->list),                                                              \
                    NAME##_GLDeg_Vector_len(self->out_deg),                                                            \
                    NAME##_GLDeg_Vector_len(self->in_deg));                                                            \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (NAME##_GraphList_nodeIndex(self, node) >= 0) {                                                         \
                LOG_WARN("%s: node already present, nothing added", __func__);                                         \
                return ERR_NONE;                                                                                       \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            NAME##_GraphListEdge_Vector* list = NULL;                                                                  \
            TRY_GO(NAME##_GraphListEdge_Vector_init(&list, NULL, 0));                                                  \
            TRY_GO(NAME##_GLNodes_Vector_append(self->nodes, node));                                                   \
            TRY_GO(NAME##_GLDeg_Vector_append(self->out_deg, 0));                                                      \
            TRY_GO(NAME##_GLDeg_Vector_append(self->in_deg, 0));                                                       \
            TRY_GO(NAME##_GLList_Vector_append(self->list, list));                                                     \
            list = NULL;                                                                                               \
            LOG_DEBUG("%s: added index=%d, nodes=%d", __func__, n, n + 1);                                             \
            return ERR_NONE;                                                                                           \
        cleanup:                                                                                                       \
            LOG_DEBUG("%s: rolled back to %d nodes (err=%d)", __func__, n, err);                                       \
            NAME##_GraphList__freeArcList(list);                                                                       \
            NAME##_GraphList__rollbackNodeAppend(self, n);                                                             \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Remove a node, all outgoing and incoming arcs, its adjacency list, and its degree counters.                \
            An internal failure after removal begins can leave earlier arc removals applied;                           \
            this operation is not fully transactional.                                                                 \
            Time: O(V^2 + E) worst case.                                                                               \
            Space: O(1) auxiliary, excluding the removed adjacency list.                                               \
        */                                                                                                             \
        static inline Error NAME##_GraphList_removeNode(NAME##_GraphList* self, TYPE node) {                           \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL", __func__);                                                               \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            if (self->nodes == NULL || self->list == NULL || self->out_deg == NULL || self->in_deg == NULL) {          \
                LOG_FATAL("%s: graph corrupted: NULL internal vector", __func__);                                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int n = NAME##_GLNodes_Vector_len(self->nodes);                                                            \
            if (NAME##_GLList_Vector_len(self->list) != n || NAME##_GLDeg_Vector_len(self->out_deg) != n ||            \
                NAME##_GLDeg_Vector_len(self->in_deg) != n) {                                                          \
                LOG_FATAL(                                                                                             \
                    "%s: graph corrupted: nodes=%d list=%d out_deg=%d in_deg=%d",                                      \
                    __func__,                                                                                          \
                    n,                                                                                                 \
                    NAME##_GLList_Vector_len(self->list),                                                              \
                    NAME##_GLDeg_Vector_len(self->out_deg),                                                            \
                    NAME##_GLDeg_Vector_len(self->in_deg));                                                            \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            int idx = NAME##_GraphList_nodeIndex(self, node);                                                          \
            if (idx < 0) {                                                                                             \
                LOG_WARN("%s: node not present, nothing removed", __func__);                                           \
                return ERR_NONE;                                                                                       \
            }                                                                                                          \
            NAME##_GraphListEdge_Vector* outgoing = NAME##_GLList_Vector_getAt(self->list, idx);                       \
            if (outgoing == NULL) {                                                                                    \
                LOG_FATAL("%s: graph corrupted: NULL adjacency list at index %d", __func__, idx);                      \
                return ERR_INVALID_ARGUMENT;                                                                           \
            }                                                                                                          \
            /* Validate outgoing destinations before mutating the graph. */                                            \
            int out_len = NAME##_GraphListEdge_Vector_len(outgoing);                                                   \
            for (int i = 0; i < out_len; i++) {                                                                        \
                NAME##_GraphListEdge* edge = NAME##_GraphListEdge_Vector_getAt(outgoing, i);                           \
                if (edge == NULL || NAME##_GraphList_nodeIndex(self, edge->dest) < 0) {                                \
                    LOG_FATAL("%s: graph corrupted: arc from index %d points to a missing node", __func__, idx);       \
                    return ERR_INVALID_ARGUMENT;                                                                       \
                }                                                                                                      \
            }                                                                                                          \
            Error err = ERR_NONE;                                                                                      \
            NAME##_GraphListEdge_Vector* removed_list = NULL;                                                          \
            while (NAME##_GraphListEdge_Vector_len(outgoing) > 0) {                                                    \
                NAME##_GraphListEdge* edge = NAME##_GraphListEdge_Vector_getAt(outgoing, 0);                           \
                int dest_idx = NAME##_GraphList_nodeIndex(self, edge->dest);                                           \
                TRY_GO(NAME##_GraphList__removeArc(self, idx, dest_idx));                                              \
            }                                                                                                          \
            /* Remove incoming arcs; the outgoing pass already removed self-loops. */                                  \
            for (int i = 0; i < n; i++) {                                                                              \
                if (i == idx) {                                                                                        \
                    continue;                                                                                          \
                }                                                                                                      \
                TRY_GO(NAME##_GraphList__removeArc(self, i, idx));                                                     \
            }                                                                                                          \
            /* Detach the adjacency list before freeing its owned memory. */                                           \
            TRY_GO(NAME##_GLList_Vector_swapRemove(self->list, idx, &removed_list));                                   \
            TRY_GO(NAME##_GLDeg_Vector_swapRemove(self->out_deg, idx, NULL));                                          \
            TRY_GO(NAME##_GLDeg_Vector_swapRemove(self->in_deg, idx, NULL));                                           \
            TRY_GO(NAME##_GLNodes_Vector_swapRemove(self->nodes, idx, NULL));                                          \
            NAME##_GraphList__freeArcList(removed_list);                                                               \
            LOG_DEBUG("%s: removed index=%d, nodes=%d", __func__, idx, n - 1);                                         \
            if (idx != n - 1) LOG_DEBUG("%s: last node (index %d) moved into index %d", __func__, n - 1, idx);         \
            return ERR_NONE;                                                                                           \
        cleanup:                                                                                                       \
            LOG_ERROR("%s: removal failed mid-operation; graph may be partially modified (err=%d)", __func__, err);    \
            NAME##_GraphList__freeArcList(removed_list);                                                               \
            return err;                                                                                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the cached number of outgoing edges from node, or -1 when node is absent.                           \
            Time: O(V) for node lookup.                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphList_outDegree(NAME##_GraphList* self, TYPE node) {                              \
            if (self == NULL) return -1;                                                                               \
            int idx = NAME##_GraphList_nodeIndex(self, node);                                                          \
            if (idx == -1) return -1;                                                                                  \
            return NAME##_GLDeg_Vector_getAt(self->out_deg, idx);                                                      \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the cached number of incoming edges to node, or -1 when node is absent.                             \
            Time: O(V) for node lookup.                                                                                \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphList_inDegree(NAME##_GraphList* self, TYPE node) {                               \
            if (self == NULL) return -1;                                                                               \
            int idx = NAME##_GraphList_nodeIndex(self, node);                                                          \
            if (idx == -1) return -1;                                                                                  \
            return NAME##_GLDeg_Vector_getAt(self->in_deg, idx);                                                       \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the degree according to DIRECTED:                                                                   \
            out-degree for undirected graphs,                                                                          \
            out-degree plus in-degree for directed graphs.                                                             \
            Time: O(V) for node lookup(s).                                                                             \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphList_degree(NAME##_GraphList* self, TYPE node) {                                 \
            int out = NAME##_GraphList_outDegree(self, node);                                                          \
            if (out < 0) return -1;                                                                                    \
            return out + ((DIRECTED == 0) ? 0 : NAME##_GraphList_inDegree(self, node));                                \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Return the node index of the i-th outgoing neighbor, or -1 when absent.                                    \
            Time: O(V) for source and destination node lookups.                                                        \
            Space: O(1).                                                                                               \
        */                                                                                                             \
        static inline int NAME##_GraphList_neighbor(NAME##_GraphList* self, TYPE node, int i) {                        \
            if (self == NULL) return -1;                                                                               \
            int idx = NAME##_GraphList_nodeIndex(self, node);                                                          \
            if (idx == -1) return -1;                                                                                  \
            NAME##_GraphListEdge_Vector* list = NAME##_GLList_Vector_getAt(self->list, idx);                           \
            if (list == NULL || i < 0 || i >= NAME##_GraphListEdge_Vector_len(list)) {                                 \
                LOG_TRACE("%s: no neighbor at position %d", __func__, i);                                              \
                return -1;                                                                                             \
            }                                                                                                          \
            NAME##_GraphListEdge* edge = NULL;                                                                         \
            if (NAME##_GraphListEdge_Vector_get(list, i, &edge) != ERR_NONE || edge == NULL) return -1;                \
            return NAME##_GraphList_nodeIndex(self, edge->dest);                                                       \
        }                                                                                                              \
                                                                                                                       \
        /**                                                                                                            \
            Print all adjacency-list edges.                                                                            \
            Time: O(V + E * V), because each printed destination is translated through a linear node lookup.           \
            Space: O(1) auxiliary.                                                                                     \
        */                                                                                                             \
        static inline void NAME##_GraphList_print(NAME##_GraphList* self) {                                            \
            if (self == NULL) {                                                                                        \
                LOG_ERROR("%s: self is NULL, ignored", __func__);                                                      \
                return;                                                                                                \
            }                                                                                                          \
            int n = NAME##_GraphList_numNodes(self);                                                                   \
            fprintf(stderr, "Edges:\n");                                                                               \
            for (int i = 0; i < n; i++) {                                                                              \
                NAME##_GraphListEdge_Vector* list = NAME##_GLList_Vector_getAt(self->list, i);                         \
                for (int j = 0; j < NAME##_GraphListEdge_Vector_len(list); j++) {                                      \
                    NAME##_GraphListEdge* edge = NAME##_GraphListEdge_Vector_getAt(list, j);                           \
                    fprintf(                                                                                           \
                        stderr,                                                                                        \
                        "From: %d, To: %d, Weight: %d.\n",                                                             \
                        i,                                                                                             \
                        NAME##_GraphList_nodeIndex(self, edge->dest),                                                  \
                        edge->weight);                                                                                 \
                }                                                                                                      \
            }                                                                                                          \
        }

    #pragma endregion

#endif

#pragma endregion

// Enums, Macros, Structs, Unions

// Functions

// Main
