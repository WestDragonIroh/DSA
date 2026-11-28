// Minimum Spanning Tree (MST)

#include <limits.h>
#include <stdio.h>
#include <stdlib.h>

#define GraphMatrixBuilder
#define GraphListBuilder

// Enums, Macros, Structs, Unions

enum Status { Success, Failed } typedef Status;

enum Error {
    None,
    Empty,
    OverFlow,
    UnderFLow,
    OutOfBound,
    AllocationFailed,
} typedef Error;

/// Result type for macros to handle errors.
struct Result {
    Status status;
    union {
        Error error;
        void *result;
    } out;
} typedef Result;
Result RESULT;

#ifndef DEBUG
    #define DEBUG 0
#endif

#ifdef GraphMatrixBuilder
    #ifndef StackSLLBuilder
        #define StackSLLBuilder
    #endif
    #ifndef QueueSLLBuilder
        #define QueueSLLBuilder
    #endif
#endif

#ifdef GraphListBuilder
    #ifndef StackSLLBuilder
        #define StackSLLBuilder
    #endif
    #ifndef QueueSLLBuilder
        #define QueueSLLBuilder
    #endif
#endif

#ifdef StackSLLBuilder
    #ifndef SLLBuilder
        #define SLLBuilder
    #endif
#endif

#ifdef QueueSLLBuilder
    #ifndef SLLBuilder
        #define SLLBuilder
    #endif
#endif

#ifdef DEBUG
    #if (DEBUG == 1)
        #undef DEBUG
        #define DEBUG(x) printf("%s\n", #x);
    #else
        #undef DEBUG
        #define DEBUG(x)
    #endif
#endif

#ifdef SLLBuilder
    #undef SLLBuilder
    #define SLLBuilder(NAME, TYPE) SLL(NAME, TYPE)

    /// Singly Linked List.
    #define SLL(NAME, TYPE)                                                  \
        struct NAME##_SLLNode {                                              \
            TYPE value;                                                      \
            struct NAME##_SLLNode *next;                                     \
        } typedef NAME##_SLLNode;                                            \
                                                                             \
        struct NAME##_SLL {                                                  \
            int len;                                                         \
            NAME##_SLLNode *head;                                            \
            NAME##_SLLNode *tail;                                            \
        } typedef NAME##_SLL;                                                \
                                                                             \
        NAME##_SLL *NAME##_SLL_init(TYPE arr[], int size) {                  \
            NAME##_SLL *self = (NAME##_SLL *)malloc(sizeof(NAME##_SLL));     \
            if (self == NULL) {                                              \
                DEBUG("Allocation Failed");                                  \
                RESULT.status = Failed;                                      \
                RESULT.out.error = AllocationFailed;                         \
                return NULL;                                                 \
            }                                                                \
            NAME##_SLLNode *head, *new_node, *temp;                          \
            head = temp = NULL;                                              \
            for (int i = 0; i < size; i++) {                                 \
                new_node = (NAME##_SLLNode *)malloc(sizeof(NAME##_SLLNode)); \
                if (new_node == NULL) {                                      \
                    DEBUG("Allocation Failed");                              \
                    RESULT.status = Failed;                                  \
                    RESULT.out.error = AllocationFailed;                     \
                    return NULL;                                             \
                }                                                            \
                new_node->value = arr[i];                                    \
                new_node->next = NULL;                                       \
                if (head == NULL) {                                          \
                    head = temp = new_node;                                  \
                } else {                                                     \
                    temp->next = new_node;                                   \
                    temp = new_node;                                         \
                }                                                            \
            }                                                                \
            self->head = head;                                               \
            self->tail = temp;                                               \
            self->len = size;                                                \
            RESULT.status = Success;                                         \
            return self;                                                     \
        }                                                                    \
                                                                             \
        void NAME##_SLL_insertHead(NAME##_SLL *self, TYPE value) {           \
            NAME##_SLLNode *new_node =                                       \
                (NAME##_SLLNode *)malloc(sizeof(NAME##_SLLNode));            \
            if (new_node == NULL) {                                          \
                DEBUG("Allocation Failed");                                  \
                RESULT.status = Failed;                                      \
                RESULT.out.error = AllocationFailed;                         \
                return;                                                      \
            }                                                                \
            new_node->value = value;                                         \
            new_node->next = self->head;                                     \
            self->head = new_node;                                           \
            self->len += 1;                                                  \
            if (self->tail == NULL) {                                        \
                self->tail = new_node;                                       \
            }                                                                \
            RESULT.status = Success;                                         \
        }                                                                    \
                                                                             \
        void NAME##_SLL_insertTail(NAME##_SLL *self, TYPE value) {           \
            NAME##_SLLNode *new_node =                                       \
                (NAME##_SLLNode *)malloc(sizeof(NAME##_SLLNode));            \
            if (new_node == NULL) {                                          \
                DEBUG("Allocation Failed");                                  \
                RESULT.status = Failed;                                      \
                RESULT.out.error = AllocationFailed;                         \
                return;                                                      \
            }                                                                \
            new_node->value = value;                                         \
            if (self->head == NULL) {                                        \
                self->head = new_node;                                       \
            } else {                                                         \
                self->tail->next = new_node;                                 \
            }                                                                \
            self->tail = new_node;                                           \
            self->len += 1;                                                  \
            RESULT.status = Success;                                         \
        }                                                                    \
                                                                             \
        void NAME##_SLL_insert(NAME##_SLL *self, TYPE value, int index) {    \
            if (index < 0 || self->len < index) {                            \
                DEBUG("Index out of bound");                                 \
                RESULT.status = Failed;                                      \
                RESULT.out.error = OutOfBound;                               \
                return;                                                      \
            }                                                                \
            if (index == 0) {                                                \
                NAME##_SLL_insertHead(self, value);                          \
            } else if (index == self->len) {                                 \
                NAME##_SLL_insertTail(self, value);                          \
            } else {                                                         \
                NAME##_SLLNode *new_node =                                   \
                    (NAME##_SLLNode *)malloc(sizeof(NAME##_SLLNode));        \
                if (new_node == NULL) {                                      \
                    DEBUG("Allocation Failed");                              \
                    RESULT.status = Failed;                                  \
                    RESULT.out.error = AllocationFailed;                     \
                    return;                                                  \
                }                                                            \
                new_node->value = value;                                     \
                NAME##_SLLNode *temp = self->head;                           \
                for (int i = 0; i < index - 1; i++) {                        \
                    temp = temp->next;                                       \
                }                                                            \
                new_node->next = temp->next;                                 \
                temp->next = new_node;                                       \
                self->len += 1;                                              \
            }                                                                \
            RESULT.status = Success;                                         \
        }                                                                    \
                                                                             \
        void NAME##_SLL_delete(NAME##_SLL *self, int index) {                \
            if (index < 0 || self->len <= index) {                           \
                DEBUG("Index out of bound");                                 \
                RESULT.status = Failed;                                      \
                RESULT.out.error = OutOfBound;                               \
                return;                                                      \
            }                                                                \
            NAME##_SLLNode *temp, *node_to_free;                             \
            if (index == 0) {                                                \
                node_to_free = self->head;                                   \
                self->head = node_to_free->next;                             \
            } else {                                                         \
                int i = 0;                                                   \
                temp = self->head;                                           \
                while (i + 1 < index) {                                      \
                    temp = temp->next;                                       \
                    i++;                                                     \
                }                                                            \
                node_to_free = temp->next;                                   \
                if (index == self->len - 1) {                                \
                    self->tail = temp;                                       \
                }                                                            \
                temp->next = temp->next->next;                               \
            }                                                                \
            self->len -= 1;                                                  \
            RESULT.status = Success;                                         \
            RESULT.out.result = (void *)(&node_to_free->value);              \
            free(node_to_free);                                              \
            if (self->len == 0) {                                            \
                self->head = self->tail = NULL;                              \
            }                                                                \
        }                                                                    \
                                                                             \
        void NAME##_SLL_reverse(NAME##_SLL *self) {                          \
            NAME##_SLLNode *prev_node, *curr_node, *next_node;               \
            prev_node = NULL;                                                \
            curr_node = next_node = self->head;                              \
            while (next_node != NULL) {                                      \
                next_node = next_node->next;                                 \
                curr_node->next = prev_node;                                 \
                prev_node = curr_node;                                       \
                curr_node = next_node;                                       \
            }                                                                \
            self->tail = self->head;                                         \
            self->head = prev_node;                                          \
        }                                                                    \
                                                                             \
        void NAME##_SLL_free(NAME##_SLL *self) {                             \
            NAME##_SLLNode *temp = self->head;                               \
            while (temp != NULL) {                                           \
                NAME##_SLLNode *to_free = temp;                              \
                temp = temp->next;                                           \
                free(to_free);                                               \
            }                                                                \
            free(self);                                                      \
        }
#endif

#ifdef StackArrayBuilder
    #undef StackArrayBuilder
    #define StackArrayBuilder(NAME, TYPE, N) StackArray(NAME, TYPE, N)

    /// Stack using array of size N.
    #define StackArray(NAME, TYPE, N)                                      \
        struct NAME##_StackArray {                                         \
            TYPE list[N];                                                  \
            int len;                                                       \
        } typedef NAME##_StackArray;                                       \
                                                                           \
        NAME##_StackArray *NAME##_StackArray_init() {                      \
            NAME##_StackArray *self =                                      \
                (NAME##_StackArray *)malloc(sizeof(NAME##_StackArray));    \
            if (self == NULL) {                                            \
                DEBUG("Allocation Failed");                                \
                RESULT.status = Failed;                                    \
                RESULT.out.error = AllocationFailed;                       \
                return NULL;                                               \
            }                                                              \
            self->len = 0;                                                 \
            RESULT.status = Success;                                       \
            return self;                                                   \
        }                                                                  \
                                                                           \
        void NAME##_StackArray_push(NAME##_StackArray *self, TYPE value) { \
            if (self->len == N) {                                          \
                DEBUG("Overflow");                                         \
                RESULT.status = Failed;                                    \
                RESULT.out.error = OverFlow;                               \
            } else {                                                       \
                self->list[self->len] = value;                             \
                self->len += 1;                                            \
                RESULT.status = Success;                                   \
            }                                                              \
        }                                                                  \
                                                                           \
        void NAME##_StackArray_pop(NAME##_StackArray *self) {              \
            if (self->len == 0) {                                          \
                DEBUG("Underflow");                                        \
                RESULT.status = Failed;                                    \
                RESULT.out.error = UnderFLow;                              \
            } else {                                                       \
                self->len -= 1;                                            \
                RESULT.status = Success;                                   \
                res.out.result = (void *)self->list[self->len];            \
            }                                                              \
        }                                                                  \
                                                                           \
        void NAME##_StackArray_peek(NAME##_StackArray *self) {             \
            if (self->len == 0) {                                          \
                DEBUG("Stack is empty");                                   \
                RESULT.status = Failed;                                    \
                RESULT.out.error = Empty;                                  \
            } else {                                                       \
                RESULT.status = Success;                                   \
                RESULT.result = (void *)self->list[self->len - 1];         \
            }                                                              \
            return res;                                                    \
        }                                                                  \
                                                                           \
        void NAME##_StackArray_free(NAME##_StackArray *self) { free(self); }
#endif

#ifdef StackSLLBuilder
    #undef StackSLLBuilder
    #define StackSLLBuilder(NAME, TYPE) \
        SLL(NAME, TYPE);                \
        StackSLL(NAME, TYPE);

    /// Stack using singly linked list.
    #define StackSLL(NAME, TYPE)                                        \
        struct NAME##_StackSLL {                                        \
            NAME##_SLL *list;                                           \
        } typedef NAME##_StackSLL;                                      \
                                                                        \
        NAME##_StackSLL *NAME##_StackSLL_init() {                       \
            NAME##_StackSLL *self =                                     \
                (NAME##_StackSLL *)malloc(sizeof(NAME##_StackSLL));     \
            if (self == NULL) {                                         \
                DEBUG("Allocation Failed");                             \
                RESULT.status = Failed;                                 \
                RESULT.out.error = AllocationFailed;                    \
                return NULL;                                            \
            }                                                           \
            self->list = NAME##_SLL_init(NULL, 0);                      \
            return self;                                                \
        }                                                               \
        void NAME##_StackSLL_push(NAME##_StackSLL *self, TYPE value) {  \
            NAME##_SLL_insertHead(self->list, value);                   \
        }                                                               \
                                                                        \
        void NAME##_StackSLL_pop(NAME##_StackSLL *self) {               \
            NAME##_SLL_delete(self->list, 0);                           \
        }                                                               \
                                                                        \
        void NAME##_StackSLL_peek(NAME##_StackSLL *self) {              \
            if (self->list->len == 0) {                                 \
                RESULT.status = Failed;                                 \
                RESULT.out.error = Empty;                               \
            } else {                                                    \
                RESULT.status = Success;                                \
                RESULT.out.result = (void *)(&self->list->head->value); \
            }                                                           \
        }                                                               \
                                                                        \
        void NAME##_StackSLL_free(NAME##_StackSLL *self) {              \
            NAME##_SLL_free(self->list);                                \
            free(self);                                                 \
        }
#endif

#ifdef QueueArrayBuilder
    #undef QueueArrayBuilder
    #define QueueArrayBuilder(NAME, TYPE, N) QueueArray(NAME, TYPE, N)

    /// Stack using array of size N.
    #define QueueArray(NAME, TYPE, N)                                         \
        struct NAME##_QueueArray {                                            \
            TYPE list[N];                                                     \
            int front;                                                        \
            int rear;                                                         \
        } typedef NAME##_QueueArray;                                          \
                                                                              \
        NAME##_QueueArray *NAME##_QueueArray_init() {                         \
            NAME##_QueueArray *self =                                         \
                (NAME##_QueueArray *)malloc(sizeof(NAME##_QueueArray));       \
            if (self == NULL) {                                               \
                DEBUG("Allocation Failed");                                   \
                RESULT.status = Failed;                                       \
                RESULT.out.error = AllocationFailed;                          \
                return NULL;                                                  \
            }                                                                 \
            self->front = -1;                                                 \
            self->rear = -1;                                                  \
            RESULT.status = Success;                                          \
            return self;                                                      \
        }                                                                     \
                                                                              \
        void NAME##_QueueArray_enqueue(NAME##_QueueArray *self, TYPE value) { \
            if ((self->rear + 1) % N == self->front) {                        \
                DEBUG("Overflow");                                            \
                RESULT.status = Failed;                                       \
                RESULT.out.error = OverFlow;                                  \
            } else {                                                          \
                if (self->rear == -1) {                                       \
                    self->front = self->rear = 0;                             \
                    self->list[self->rear] = value;                           \
                } else {                                                      \
                    self->rear = (self->rear + 1) % N;                        \
                    self->list[self->rear] = value;                           \
                }                                                             \
                RESULT.status = Success;                                      \
            }                                                                 \
        }                                                                     \
                                                                              \
        void NAME##_QueueArray_dequeue(NAME##_QueueArray *self) {             \
            if (self->front == -1) {                                          \
                DEBUG("Underflow");                                           \
                RESULT.status = Failed;                                       \
                RESULT.out.error = UnderFLow;                                 \
            } else {                                                          \
                RESULT.status = Success;                                      \
                RESULT.out.result = (void *)(&self->list[self->front]);       \
                if (self->front == self->rear) {                              \
                    self->front = self->rear = -1;                            \
                } else {                                                      \
                    self->front = (self->front + 1) % N;                      \
                }                                                             \
            }                                                                 \
        }                                                                     \
                                                                              \
        void NAME##_QueueArray_peek(NAME##_QueueArray *self) {                \
            if (self->front == -1) {                                          \
                DEBUG("Queue is empty");                                      \
                RESULT.status = Failed;                                       \
                RESULT.out.error = Empty;                                     \
            } else {                                                          \
                RESULT.status = Success;                                      \
                RESULT.out.result = (void *)(&self->list[self->front]);       \
            }                                                                 \
        }                                                                     \
                                                                              \
        void NAME##_QueueArray_free(NAME##_QueueArray *self) { free(self); }
#endif

#ifdef QueueSLLBuilder
    #undef QueueSLLBuilder
    #define QueueSLLBuilder(NAME, TYPE) \
        SLL(NAME, TYPE);                \
        QueueSLL(NAME, TYPE);

    /// Queue using singly linked list.
    #define QueueSLL(NAME, TYPE)                                          \
        struct NAME##_QueueSLL {                                          \
            NAME##_SLL *list;                                             \
        } typedef NAME##_QueueSLL;                                        \
                                                                          \
        NAME##_QueueSLL *NAME##_QueueSLL_init() {                         \
            NAME##_QueueSLL *self =                                       \
                (NAME##_QueueSLL *)malloc(sizeof(NAME##_QueueSLL));       \
            if (self == NULL) {                                           \
                DEBUG("Allocation Failed");                               \
                RESULT.status = Failed;                                   \
                RESULT.out.error = AllocationFailed;                      \
                return NULL;                                              \
            }                                                             \
            self->list = NAME##_SLL_init(NULL, 0);                        \
            return self;                                                  \
        }                                                                 \
        void NAME##_QueueSLL_enqueue(NAME##_QueueSLL *self, TYPE value) { \
            NAME##_SLL_insertTail(self->list, value);                     \
        }                                                                 \
                                                                          \
        void NAME##_QueueSLL_dequeue(NAME##_QueueSLL *self) {             \
            NAME##_SLL_delete(self->list, 0);                             \
        }                                                                 \
                                                                          \
        void NAME##_QueueSLL_peek(NAME##_QueueSLL *self) {                \
            if (self->list->len == 0) {                                   \
                DEBUG("Queue is empty");                                  \
                RESULT.status = Failed;                                   \
                RESULT.out.error = Empty;                                 \
            } else {                                                      \
                RESULT.status = Success;                                  \
                RESULT.out.result = (void *)(&self->list->head->value);   \
            }                                                             \
        }                                                                 \
                                                                          \
        void NAME##_QueueSLL_free(NAME##_QueueSLL *self) {                \
            NAME##_SLL_free(self->list);                                  \
            free(self);                                                   \
        }
#endif

#ifdef GraphMatrixBuilder
    #undef GraphMatrixBuilder
    #define GraphMatrixBuilder(NAME, TYPE, DIRECTED) \
        GraphMatrix(NAME, TYPE, DIRECTED)

    /// Graph with adjacency matrix representation.
    #define GraphMatrix(NAME, TYPE, DIRECTED)                                  \
        struct NAME##_GraphMatrix {                                            \
            int **matrix;                                                      \
            TYPE *nodes;                                                       \
            int size;                                                          \
            int len;                                                           \
        } typedef NAME##_GraphMatrix;                                          \
                                                                               \
        NAME##_GraphMatrix *NAME##_GraphMatrix_init(int len, TYPE *nodes) {    \
            NAME##_GraphMatrix *self =                                         \
                (NAME##_GraphMatrix *)malloc(sizeof(NAME##_GraphMatrix));      \
            if (self == NULL) {                                                \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return NULL;                                                   \
            }                                                                  \
            self->len = len;                                                   \
            int size = 4;                                                      \
            for (; len > size; size <<= 1);                                    \
            self->size = size;                                                 \
            self->nodes = (TYPE *)malloc(size * sizeof(TYPE));                 \
            if (self->nodes == NULL) {                                         \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return NULL;                                                   \
            }                                                                  \
            for (int i = 0; i < len; i++) {                                    \
                self->nodes[i] = nodes[i];                                     \
            }                                                                  \
            self->matrix = (int **)malloc(size * sizeof(int *));               \
            if (self->matrix == NULL) {                                        \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return NULL;                                                   \
            }                                                                  \
            for (int i = 0; i < size; i++) {                                   \
                self->matrix[i] = (int *)malloc(size * sizeof(int));           \
                if (self->matrix[i] == NULL) {                                 \
                    DEBUG("Allocation Failed");                                \
                    RESULT.status = Failed;                                    \
                    RESULT.out.error = AllocationFailed;                       \
                    return NULL;                                               \
                }                                                              \
                for (int j = 0; j < size; j++) {                               \
                    self->matrix[i][j] = 0;                                    \
                }                                                              \
            }                                                                  \
            RESULT.status = Success;                                           \
            return self;                                                       \
        }                                                                      \
                                                                               \
        void NAME##_GraphMatrix_freeNodesMatrix(TYPE *nodes, int **matrix,     \
                                                int size) {                    \
            free(nodes);                                                       \
            for (int i = 0; i < size; i++) {                                   \
                free(matrix[i]);                                               \
            }                                                                  \
            free(matrix);                                                      \
        }                                                                      \
                                                                               \
        void NAME##_GraphMatrix_resize(NAME##_GraphMatrix *self, int reduce) { \
            TYPE *old_nodes = self->nodes;                                     \
            int **old_matrix = self->matrix;                                   \
            int old_size = self->size;                                         \
            if (reduce) {                                                      \
                self->size >>= 1;                                              \
            } else {                                                           \
                self->size <<= 1;                                              \
            }                                                                  \
            self->nodes = (TYPE *)malloc(self->size * sizeof(TYPE));           \
            if (self->nodes == NULL) {                                         \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return;                                                        \
            }                                                                  \
            for (int i = 0; i < self->len; i++) {                              \
                self->nodes[i] = old_nodes[i];                                 \
            }                                                                  \
            self->matrix = (int **)malloc(self->size * sizeof(int *));         \
            if (self->matrix == NULL) {                                        \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return;                                                        \
            }                                                                  \
            for (int i = 0; i < self->size; i++) {                             \
                self->matrix[i] = (int *)malloc(self->size * sizeof(int));     \
                if (self->matrix[i] == NULL) {                                 \
                    DEBUG("Allocation Failed");                                \
                    RESULT.status = Failed;                                    \
                    RESULT.out.error = AllocationFailed;                       \
                    return;                                                    \
                }                                                              \
                for (int j = 0; j < self->size; j++) {                         \
                    if (i < self->len && j < self->len) {                      \
                        self->matrix[i][j] = old_matrix[i][j];                 \
                    } else {                                                   \
                        self->matrix[i][j] = 0;                                \
                    }                                                          \
                }                                                              \
            }                                                                  \
            RESULT.status = Success;                                           \
            NAME##_GraphMatrix_freeNodesMatrix(old_nodes, old_matrix,          \
                                               old_size);                      \
        }                                                                      \
                                                                               \
        int NAME##_GraphMatrix_nodeIndex(NAME##_GraphMatrix *self,             \
                                         TYPE node) {                          \
            int idx = -1;                                                      \
            for (int i = 0; i < self->len; i++) {                              \
                if (self->nodes[i] == node) {                                  \
                    idx = i;                                                   \
                    break;                                                     \
                }                                                              \
            }                                                                  \
            return idx;                                                        \
        }                                                                      \
                                                                               \
        void NAME##_GraphMatrix_addNode(NAME##_GraphMatrix *self, TYPE node) { \
            if (-1 != NAME##_GraphMatrix_nodeIndex(self, node)) {              \
                return;                                                        \
            }                                                                  \
            if (self->len == self->size) {                                     \
                NAME##_GraphMatrix_resize(self, 0);                            \
            }                                                                  \
            self->nodes[self->len] = node;                                     \
            for (int i = 0; i < self->len; i++) {                              \
                self->matrix[i][self->len] = 0;                                \
                self->matrix[self->len][i] = 0;                                \
            }                                                                  \
            self->matrix[self->len][self->len] = 0;                            \
            self->len += 1;                                                    \
        }                                                                      \
                                                                               \
        void NAME##_GraphMatrix_removeNode(NAME##_GraphMatrix *self,           \
                                           TYPE node) {                        \
            int idx = NAME##_GraphMatrix_nodeIndex(self, node);                \
            if (idx == -1) {                                                   \
                return;                                                        \
            }                                                                  \
            self->len -= 1;                                                    \
            self->nodes[idx] = self->nodes[self->len];                         \
            for (int i = 0; i < self->len; i++) {                              \
                if (i == idx) {                                                \
                    self->matrix[idx][i] = self->matrix[self->len][self->len]; \
                } else {                                                       \
                    self->matrix[idx][i] = self->matrix[self->len][i];         \
                    self->matrix[i][idx] = self->matrix[i][self->len];         \
                }                                                              \
            }                                                                  \
            self->matrix[self->len][self->len] = 0;                            \
            if ((self->len << 1) <= self->size) {                              \
                NAME##_GraphMatrix_resize(self, 1);                            \
            }                                                                  \
        }                                                                      \
                                                                               \
        void NAME##_GraphMatrix_addEdgeIndex(                                  \
            NAME##_GraphMatrix *self, int from_idx, int to_idx, int weight) {  \
            if (from_idx == -1 || to_idx == -1) {                              \
                return;                                                        \
            }                                                                  \
            self->matrix[from_idx][to_idx] = weight;                           \
            if (DIRECTED == 0) {                                               \
                self->matrix[to_idx][from_idx] = weight;                       \
            }                                                                  \
        }                                                                      \
                                                                               \
        void NAME##_GraphMatrix_addEdge(NAME##_GraphMatrix *self, TYPE from,   \
                                        TYPE to, int weight) {                 \
            NAME##_GraphMatrix_addEdgeIndex(                                   \
                self, NAME##_GraphMatrix_nodeIndex(self, from),                \
                NAME##_GraphMatrix_nodeIndex(self, to), weight);               \
        }                                                                      \
                                                                               \
        void NAME##_GraphMatrix_removeEdge(NAME##_GraphMatrix *self,           \
                                           TYPE from, TYPE to) {               \
            int from_idx = NAME##_GraphMatrix_nodeIndex(self, from);           \
            int to_idx = NAME##_GraphMatrix_nodeIndex(self, to);               \
            if (from_idx == -1 || to_idx == -1) {                              \
                return;                                                        \
            }                                                                  \
            self->matrix[from_idx][to_idx] = 0;                                \
            if (DIRECTED == 0) {                                               \
                self->matrix[to_idx][from_idx] = 0;                            \
            }                                                                  \
        }                                                                      \
                                                                               \
        void NAME##_GraphMatrix_print(NAME##_GraphMatrix *self) {              \
            printf("Matrix:\n");                                               \
            printf("x ");                                                      \
            for (int i = 0; i < self->len; i++) {                              \
                printf("%d ", i + 1);                                          \
            }                                                                  \
            printf("\n");                                                      \
            for (int i = 0; i < self->len; i++) {                              \
                printf("%d ", i + 1);                                          \
                for (int j = 0; j < self->len; j++) {                          \
                    printf("%d ", self->matrix[i][j]);                         \
                }                                                              \
                printf("\n");                                                  \
            }                                                                  \
        }                                                                      \
                                                                               \
        void NAME##_GraphMatrix_free(NAME##_GraphMatrix *self) {               \
            NAME##_GraphMatrix_freeNodesMatrix(self->nodes, self->matrix,      \
                                               self->size);                    \
            free(self);                                                        \
        }                                                                      \
                                                                               \
        NAME##_GraphMatrix *NAME##_GraphMatrix_prims(                          \
            NAME##_GraphMatrix *self) {                                        \
            NAME##_GraphMatrix *result =                                       \
                NAME##_GraphMatrix_init(self->len, self->nodes);               \
            int len = self->len;                                               \
            int visited[len];                                                  \
            for (int i = 0; i < len; i++) {                                    \
                visited[i] = len;                                              \
            }                                                                  \
            visited[0] = 0;                                                    \
            int visit = 1;                                                     \
            while (visited[len - 1] == len) {                                  \
                int i = 0;                                                     \
                int min_x, min_y;                                              \
                int min_weight = INT_MAX;                                      \
                while (i < visit) {                                            \
                    for (int j = 0; j < len; j++) {                            \
                        int v = 0;                                             \
                        for (int k = 0; k < visit; k++) {                      \
                            if (j == visited[k]) {                             \
                                v = 1;                                         \
                                break;                                         \
                            }                                                  \
                        }                                                      \
                        if (v == 0 && self->matrix[visited[i]][j] > 0 &&       \
                            min_weight > self->matrix[visited[i]][j]) {        \
                            min_weight = self->matrix[visited[i]][j];          \
                            min_x = visited[i];                                \
                            min_y = j;                                         \
                        }                                                      \
                    }                                                          \
                    i += 1;                                                    \
                }                                                              \
                if (min_weight == INT_MAX) {                                   \
                    printf("Disconnected Graph\n");                            \
                    NAME##_GraphMatrix_free(result);                           \
                    return NULL;                                               \
                }                                                              \
                NAME##_GraphMatrix_addEdgeIndex(result, min_x, min_y,          \
                                                min_weight);                   \
                visited[visit] = min_y;                                        \
                visit += 1;                                                    \
            }                                                                  \
            return result;                                                     \
        }
#endif

#ifdef GraphListBuilder
    #undef GraphListBuilder
    #define GraphListBuilder(NAME, TYPE, DIRECTED) \
        GraphList(NAME, TYPE, DIRECTED)

    /// Graph with adjacency list representation.
    #define GraphList(NAME, TYPE, DIRECTED)                                    \
        struct NAME##_GraphListEdge {                                          \
            TYPE dest;                                                         \
            int weight;                                                        \
        } typedef NAME##_GraphListEdge;                                        \
                                                                               \
        SLL(NAME##_GraphListEdge, NAME##_GraphListEdge *);                     \
                                                                               \
        struct NAME##_GraphList {                                              \
            NAME##_GraphListEdge_SLL **list;                                   \
            TYPE *nodes;                                                       \
            int size;                                                          \
            int len;                                                           \
        } typedef NAME##_GraphList;                                            \
                                                                               \
        NAME##_GraphList *NAME##_GraphList_init(int len, TYPE *nodes) {        \
            NAME##_GraphList *self =                                           \
                (NAME##_GraphList *)malloc(sizeof(NAME##_GraphList));          \
            if (self == NULL) {                                                \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return NULL;                                                   \
            }                                                                  \
                                                                               \
            self->len = len;                                                   \
            int size = 4;                                                      \
            for (; len > size; size <<= 1);                                    \
            self->size = size;                                                 \
                                                                               \
            self->nodes = (TYPE *)malloc(size * sizeof(TYPE));                 \
            if (self->nodes == NULL) {                                         \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return NULL;                                                   \
            }                                                                  \
                                                                               \
            self->list = (NAME##_GraphListEdge_SLL **)malloc(                  \
                size * sizeof(NAME##_GraphListEdge_SLL *));                    \
            if (self->list == NULL) {                                          \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return NULL;                                                   \
            }                                                                  \
                                                                               \
            for (int i = 0; i < len; i++) {                                    \
                self->nodes[i] = nodes[i];                                     \
                self->list[i] = NAME##_GraphListEdge_SLL_init(NULL, 0);        \
                if (RESULT.status == Failed) {                                 \
                    return NULL;                                               \
                }                                                              \
            }                                                                  \
            RESULT.status = Success;                                           \
            return self;                                                       \
        }                                                                      \
                                                                               \
        void NAME##_GraphList_resize(NAME##_GraphList *self, int reduce) {     \
            TYPE *old_nodes = self->nodes;                                     \
            NAME##_GraphListEdge_SLL **old_list = self->list;                  \
            if (reduce) {                                                      \
                self->size >>= 1;                                              \
            } else {                                                           \
                self->size <<= 1;                                              \
            }                                                                  \
                                                                               \
            self->nodes = (TYPE *)malloc(self->size * sizeof(TYPE));           \
            if (self->nodes == NULL) {                                         \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return;                                                        \
            }                                                                  \
                                                                               \
            self->list = (NAME##_GraphListEdge_SLL **)malloc(                  \
                self->size * sizeof(NAME##_GraphListEdge_SLL *));              \
            if (self->list == NULL) {                                          \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return;                                                        \
            }                                                                  \
                                                                               \
            for (int i = 0; i < self->len; i++) {                              \
                self->nodes[i] = old_nodes[i];                                 \
                self->list[i] = old_list[i];                                   \
            }                                                                  \
            free(old_nodes);                                                   \
            free(old_list);                                                    \
            RESULT.status = Success;                                           \
        }                                                                      \
                                                                               \
        int NAME##_GraphList_nodeIndex(NAME##_GraphList *self, TYPE node) {    \
            int idx = -1;                                                      \
            for (int i = 0; i < self->len; i++) {                              \
                if (self->nodes[i] == node) {                                  \
                    idx = i;                                                   \
                    break;                                                     \
                }                                                              \
            }                                                                  \
            return idx;                                                        \
        }                                                                      \
                                                                               \
        void NAME##_GraphList_addEdge(NAME##_GraphList *self, TYPE from,       \
                                      TYPE to, int weight) {                   \
            int from_idx = NAME##_GraphList_nodeIndex(self, from);             \
            int to_idx = NAME##_GraphList_nodeIndex(self, to);                 \
            if (from_idx == -1 || to_idx == -1) {                              \
                return;                                                        \
            }                                                                  \
            NAME##_GraphListEdge *edge_from =                                  \
                (NAME##_GraphListEdge *)malloc(sizeof(NAME##_GraphListEdge));  \
            if (edge_from == NULL) {                                           \
                DEBUG("Allocation Failed");                                    \
                RESULT.status = Failed;                                        \
                RESULT.out.error = AllocationFailed;                           \
                return;                                                        \
            }                                                                  \
            edge_from->dest = to;                                              \
            edge_from->weight = weight;                                        \
            NAME##_GraphListEdge_SLL_insertHead(self->list[from_idx],          \
                                                edge_from);                    \
            if (RESULT.status == Failed) {                                     \
                return;                                                        \
            }                                                                  \
            if (DIRECTED == 0) {                                               \
                NAME##_GraphListEdge *edge_to =                                \
                    (NAME##_GraphListEdge *)malloc(                            \
                        sizeof(NAME##_GraphListEdge));                         \
                if (edge_to == NULL) {                                         \
                    DEBUG("Allocation Failed");                                \
                    RESULT.status = Failed;                                    \
                    RESULT.out.error = AllocationFailed;                       \
                    return;                                                    \
                }                                                              \
                edge_to->dest = from;                                          \
                edge_to->weight = weight;                                      \
                NAME##_GraphListEdge_SLL_insertHead(self->list[to_idx],        \
                                                    edge_to);                  \
                if (RESULT.status == Failed) {                                 \
                    return;                                                    \
                }                                                              \
            }                                                                  \
            RESULT.status = Success;                                           \
        }                                                                      \
                                                                               \
        void NAME##_GraphList_removeEdgeFromList(                              \
            NAME##_GraphListEdge_SLL *list, TYPE val) {                        \
            if (list->len == 0) {                                              \
                return;                                                        \
            } else {                                                           \
                NAME##_GraphListEdge_SLLNode *node_to_free = NULL;             \
                if (list->head->value->dest == val) {                          \
                    node_to_free = list->head;                                 \
                    list->head = node_to_free->next;                           \
                    list->len -= 1;                                            \
                    if (list->len == 0) {                                      \
                        list->tail = NULL;                                     \
                    }                                                          \
                } else {                                                       \
                    NAME##_GraphListEdge_SLLNode *temp = list->head;           \
                    while (temp->next != NULL) {                               \
                        if (temp->next->value->dest == val) {                  \
                            node_to_free = temp->next;                         \
                            temp->next = node_to_free->next;                   \
                            if (node_to_free->next == NULL) {                  \
                                list->tail = temp;                             \
                            }                                                  \
                            list->len -= 1;                                    \
                            break;                                             \
                        }                                                      \
                        temp = temp->next;                                     \
                    }                                                          \
                }                                                              \
                if (node_to_free != NULL) {                                    \
                    free(node_to_free->value);                                 \
                    free(node_to_free);                                        \
                }                                                              \
            }                                                                  \
        }                                                                      \
                                                                               \
        void NAME##_GraphList_removeEdge(NAME##_GraphList *self, TYPE from,    \
                                         TYPE to) {                            \
            int from_idx = NAME##_GraphList_nodeIndex(self, from);             \
            int to_idx = NAME##_GraphList_nodeIndex(self, to);                 \
            if (from_idx == -1 || to_idx == -1) {                              \
                return;                                                        \
            }                                                                  \
            NAME##_GraphList_removeEdgeFromList(self->list[from_idx], to);     \
            if (DIRECTED == 0) {                                               \
                NAME##_GraphList_removeEdgeFromList(self->list[to_idx], from); \
            }                                                                  \
        }                                                                      \
                                                                               \
        void NAME##_GraphList_addNode(NAME##_GraphList *self, TYPE node) {     \
            if (-1 != NAME##_GraphList_nodeIndex(self, node)) {                \
                return;                                                        \
            }                                                                  \
            if (self->len == self->size) {                                     \
                NAME##_GraphList_resize(self, 0);                              \
                if (RESULT.status == Failed) {                                 \
                    return;                                                    \
                }                                                              \
            }                                                                  \
            self->nodes[self->len] = node;                                     \
            self->list[self->len] = NAME##_GraphListEdge_SLL_init(NULL, 0);    \
            if (RESULT.status == Failed) {                                     \
                return;                                                        \
            }                                                                  \
            self->len += 1;                                                    \
        }                                                                      \
                                                                               \
        void NAME##_GraphList_removeNode(NAME##_GraphList *self, TYPE node) {  \
            int idx = NAME##_GraphList_nodeIndex(self, node);                  \
            if (idx == -1) {                                                   \
                return;                                                        \
            }                                                                  \
            self->len -= 1;                                                    \
            self->nodes[idx] = self->nodes[self->len];                         \
            NAME##_GraphListEdge_SLL_free(self->list[idx]);                    \
            self->list[idx] = self->list[self->len];                           \
            if ((self->len << 2) <= self->size) {                              \
                NAME##_GraphList_resize(self, 1);                              \
            }                                                                  \
            for (int i = 0; i < self->len; i++) {                              \
                NAME##_GraphList_removeEdgeFromList(self->list[i], node);      \
            }                                                                  \
        }                                                                      \
        void NAME##_GraphList_print(NAME##_GraphList *self) {                  \
            printf("Edges:\n");                                                \
            for (int i = 0; i < self->len; i++) {                              \
                NAME##_GraphListEdge_SLLNode *temp = self->list[i]->head;      \
                while (temp != NULL) {                                         \
                    int j =                                                    \
                        NAME##_GraphList_nodeIndex(self, temp->value->dest);   \
                    printf("%d %d %d\n", i + 1, j + 1, temp->value->weight);   \
                    temp = temp->next;                                         \
                }                                                              \
            }                                                                  \
        }                                                                      \
                                                                               \
        void NAME##_GraphList_free(NAME##_GraphList *self) {                   \
            free(self->nodes);                                                 \
            for (int i = 0; i < self->len; i++) {                              \
                free(self->list[i]);                                           \
            }                                                                  \
            free(self->list);                                                  \
            free(self);                                                        \
        }                                                                      \
                                                                               \
        NAME##_GraphList *NAME##_GraphList_prims(NAME##_GraphList *self) {     \
            NAME##_GraphList *result =                                         \
                NAME##_GraphList_init(self->len, self->nodes);                 \
            int len = self->len;                                               \
            int visited[len];                                                  \
            for (int i = 0; i < len; i++) {                                    \
                visited[i] = len;                                              \
            }                                                                  \
            visited[0] = 0;                                                    \
            int visit = 1;                                                     \
            while (visited[len - 1] == len) {                                  \
                int i = 0;                                                     \
                int min_x, min_y;                                              \
                int min_weight = INT_MAX;                                      \
                while (i < visit) {                                            \
                    NAME##_GraphListEdge_SLLNode *temp =                       \
                        self->list[visited[i]]->head;                          \
                    while (temp != NULL) {                                     \
                        int v = 0;                                             \
                        for (int k = 0; k < visit; k++) {                      \
                            if (visited[k] == NAME##_GraphList_nodeIndex(      \
                                                  self, temp->value->dest)) {  \
                                v = 1;                                         \
                                break;                                         \
                            }                                                  \
                        }                                                      \
                        if (v == 0 && temp->value->weight > 0 &&               \
                            min_weight > temp->value->weight) {                \
                            min_weight = temp->value->weight;                  \
                            min_x = visited[i];                                \
                            min_y = NAME##_GraphList_nodeIndex(                \
                                self, temp->value->dest);                      \
                        }                                                      \
                        temp = temp->next;                                     \
                    }                                                          \
                    i += 1;                                                    \
                }                                                              \
                if (min_weight == INT_MAX) {                                   \
                    printf("Disconnected Graph\n");                            \
                    NAME##_GraphList_free(result);                             \
                    return NULL;                                               \
                }                                                              \
                NAME##_GraphList_addEdge(result, self->nodes[min_x],           \
                                         self->nodes[min_y], min_weight);      \
                visited[visit] = min_y;                                        \
                visit += 1;                                                    \
            }                                                                  \
            return result;                                                     \
        }
#endif

// Macro Builder

GraphMatrixBuilder(matrix, char *, 0);
GraphListBuilder(list, char *, 0);

// Functions

void mergeSortEdges(int edges[][3], int buffer[][3], int start_idx,
                    int end_idx) {
    if (start_idx == end_idx) {
        return;
    }
    int mid_idx = start_idx + (end_idx - start_idx) / 2;
    mergeSortEdges(edges, buffer, start_idx, mid_idx);
    mergeSortEdges(edges, buffer, mid_idx + 1, end_idx);
    int i = start_idx;
    int j = mid_idx + 1;
    int k = 0;
    while (i <= mid_idx || j <= end_idx) {
        if (i <= mid_idx && j <= end_idx) {
            if (edges[i][2] < edges[j][2]) {
                buffer[k][0] = edges[i][0];
                buffer[k][1] = edges[i][1];
                buffer[k][2] = edges[i][2];
                i += 1;
            } else {
                buffer[k][0] = edges[j][0];
                buffer[k][1] = edges[j][1];
                buffer[k][2] = edges[j][2];
                j += 1;
            }
        } else if (i <= mid_idx) {
            buffer[k][0] = edges[i][0];
            buffer[k][1] = edges[i][1];
            buffer[k][2] = edges[i][2];
            i += 1;
        } else {
            buffer[k][0] = edges[j][0];
            buffer[k][1] = edges[j][1];
            buffer[k][2] = edges[j][2];
            j += 1;
        }
        k += 1;
    }
    for (i = start_idx; i <= end_idx; i++) {
        edges[i][0] = buffer[i - start_idx][0];
        edges[i][1] = buffer[i - start_idx][1];
        edges[i][2] = buffer[i - start_idx][2];
    }
}

int unionFind(int *parent, int node) {
    if (parent[node] != node) {
        parent[node] = unionFind(parent, parent[node]);
    }
    return parent[node];
}

void kruskals(int edges[][3], int result[][3], int edge_len, int *result_len,
              int node_num) {
    mergeSortEdges(edges, result, 0, edge_len - 1);
    int parent[node_num];
    for (int i = 0; i < node_num; i++) {
        parent[i] = i;
    }
    int k = 0;
    for (int i = 0; i < edge_len; i++) {
        int x_parent = unionFind(parent, edges[i][0]);
        int y_parent = unionFind(parent, edges[i][1]);
        if (x_parent != y_parent) {
            result[k][0] = edges[i][0];
            result[k][1] = edges[i][1];
            result[k][2] = edges[i][2];
            k += 1;
            parent[y_parent] = x_parent;
            if (k == node_num - 1) {
                break;
            }
        }
    }
    if (k == node_num - 1) {
        *result_len = k;
    } else {
        printf("Disconected Graph\n");
        *result_len = 0;
    }
}

// Main

int main() {
    int nodes_len = 7;
    int edge_len = 11;
    char *nodes[] = {"1", "2", "3", "4", "5", "6", "7"};
    /// x, y, weight
    int edges[][3] = {{0, 1, 2}, {0, 2, 3}, {0, 3, 3}, {1, 2, 4},
                      {1, 4, 3}, {2, 3, 5}, {2, 4, 1}, {2, 5, 6},
                      {3, 5, 7}, {4, 5, 8}, {5, 6, 9}};

    int kruskals_mst[edge_len][3];
    int kruskals_len = edge_len;
    kruskals(edges, kruskals_mst, edge_len, &kruskals_len, nodes_len);
    printf("Kruskal Edges\n");
    for (int i = 0; i < kruskals_len; i++) {
        printf("%d %d %d\n", kruskals_mst[i][0], kruskals_mst[i][1],
               kruskals_mst[i][2]);
    }

    matrix_GraphMatrix *matrix = matrix_GraphMatrix_init(7, nodes);
    for (int i = 0; i < edge_len; i++) {
        matrix_GraphMatrix_addEdgeIndex(matrix, edges[i][0], edges[i][1],
                                        edges[i][2]);
    }
    matrix_GraphMatrix_print(matrix);
    matrix_GraphMatrix *prims_m = matrix_GraphMatrix_prims(matrix);
    matrix_GraphMatrix_print(prims_m);
    matrix_GraphMatrix_free(prims_m);
    matrix_GraphMatrix_free(matrix);

    list_GraphList *list = list_GraphList_init(7, nodes);
    for (int i = 0; i < edge_len; i++) {
        list_GraphList_addEdge(list, nodes[edges[i][0]], nodes[edges[i][1]],
                               edges[i][2]);
    }
    list_GraphList_print(list);
    list_GraphList *prims_l = list_GraphList_prims(list);
    list_GraphList_print(prims_l);
    list_GraphList_free(prims_l);
    list_GraphList_free(list);

    return 0;
}