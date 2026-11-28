// Graph Representation and Traversals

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
        void NAME##_GraphMatrix_addEdge(NAME##_GraphMatrix *self, TYPE from,   \
                                        TYPE to, int weight) {                 \
            int from_idx = NAME##_GraphMatrix_nodeIndex(self, from);           \
            int to_idx = NAME##_GraphMatrix_nodeIndex(self, to);               \
            if (from_idx == -1 || to_idx == -1) {                              \
                return;                                                        \
            }                                                                  \
            self->matrix[from_idx][to_idx] = weight;                           \
            if (DIRECTED == 0) {                                               \
                self->matrix[to_idx][from_idx] = weight;                       \
            }                                                                  \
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
        void NAME##_GraphMatrix_printMatrix(NAME##_GraphMatrix *self) {        \
            printf("Matrix:\n");                                               \
            for (int i = 0; i < self->len; i++) {                              \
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
                                                                               \
        void NAME##_GraphList_free(NAME##_GraphList *self) {                   \
            free(self->nodes);                                                 \
            for (int i = 0; i < self->len; i++) {                              \
                free(self->list[i]);                                           \
            }                                                                  \
            free(self->list);                                                  \
            free(self);                                                        \
        }
#endif

// Macro Builder

StackSLLBuilder(stack, int);
QueueSLLBuilder(queue, int);
GraphMatrixBuilder(matrix, char *, 0);
GraphListBuilder(list, char *, 0);

// Functions

void dfsMatrix(matrix_GraphMatrix *graph) {
    stack_StackSLL *stack = stack_StackSLL_init();
    int len = graph->len;
    int visited[len];
    for (int i = 0; i < len; i++) {
        visited[i] = 0;
    }
    for (int i = 0; i < len; i++) {
        if (visited[i] == 0) {
            printf("Visited: %s\n", graph->nodes[i]);
            visited[i] = 1;
            stack_StackSLL_push(stack, i);
            while (stack->list->len > 0) {
                stack_StackSLL_peek(stack);
                int curr_idx = *(int *)(RESULT.out.result);
                int visit = 0;
                for (int j = 0; j < len; j++) {
                    if (visited[j] == 0 && graph->matrix[curr_idx][j] != 0) {
                        printf("Visited: %s\n", graph->nodes[j]);
                        visited[j] = 1;
                        stack_StackSLL_push(stack, j);
                        visit = 1;
                        break;
                    }
                }
                if (visit == 0) {
                    stack_StackSLL_pop(stack);
                }
            }
        }
    }
}

void bfsMatrix(matrix_GraphMatrix *graph) {
    queue_QueueSLL *queue = queue_QueueSLL_init();
    int len = graph->len;
    int visited[len];
    for (int i = 0; i < len; i++) {
        visited[i] = 0;
    }
    for (int i = 0; i < len; i++) {
        if (visited[i] == 0) {
            printf("Visited: %s\n", graph->nodes[i]);
            visited[i] = 1;
            queue_QueueSLL_enqueue(queue, i);
            while (queue->list->len > 0) {
                queue_QueueSLL_peek(queue);
                int curr_idx = *(int *)(RESULT.out.result);
                int visit = 0;
                for (int j = 0; j < len; j++) {
                    if (visited[j] == 0 && graph->matrix[curr_idx][j] != 0) {
                        printf("Visited: %s\n", graph->nodes[j]);
                        visited[j] = 1;
                        queue_QueueSLL_enqueue(queue, j);
                        visit = 1;
                    }
                }
                if (visit == 0) {
                    queue_QueueSLL_dequeue(queue);
                }
            }
        }
    }
}

void dfsList(list_GraphList *graph) {
    stack_StackSLL *stack = stack_StackSLL_init();
    int len = graph->len;
    int visited[len];
    for (int i = 0; i < len; i++) {
        visited[i] = 0;
    }
    for (int i = 0; i < len; i++) {
        if (visited[i] == 0) {
            printf("Visited: %s\n", graph->nodes[i]);
            visited[i] = 1;
            stack_StackSLL_push(stack, i);
            while (stack->list->len > 0) {
                stack_StackSLL_peek(stack);
                int curr_idx = *(int *)(RESULT.out.result);
                int visit = 0;
                list_GraphListEdge_SLLNode *temp = graph->list[curr_idx]->head;
                while (temp != NULL) {
                    int j = list_GraphList_nodeIndex(graph, temp->value->dest);
                    if (visited[j] == 0) {
                        printf("Visited: %s\n", graph->nodes[j]);
                        visited[j] = 1;
                        stack_StackSLL_push(stack, j);
                        visit = 1;
                        break;
                    }
                    temp = temp->next;
                }
                if (visit == 0) {
                    stack_StackSLL_pop(stack);
                }
            }
        }
    }
}

void bfsList(list_GraphList *graph) {
    queue_QueueSLL *queue = queue_QueueSLL_init();
    int len = graph->len;
    int visited[len];
    for (int i = 0; i < len; i++) {
        visited[i] = 0;
    }
    for (int i = 0; i < len; i++) {
        if (visited[i] == 0) {
            printf("Visited: %s\n", graph->nodes[i]);
            visited[i] = 1;
            queue_QueueSLL_enqueue(queue, i);
            while (queue->list->len > 0) {
                queue_QueueSLL_peek(queue);
                int curr_idx = *(int *)(RESULT.out.result);
                int visit = 0;
                list_GraphListEdge_SLLNode *temp = graph->list[curr_idx]->head;
                while (temp != NULL) {
                    int j = list_GraphList_nodeIndex(graph, temp->value->dest);
                    if (visited[j] == 0) {
                        printf("Visited: %s\n", graph->nodes[j]);
                        visited[j] = 1;
                        queue_QueueSLL_enqueue(queue, j);
                        visit = 1;
                    }
                    temp = temp->next;
                }
                if (visit == 0) {
                    queue_QueueSLL_dequeue(queue);
                }
            }
        }
    }
}

// Main

int main() {
    char *arr[] = {"1", "2", "3", "4"};
    matrix_GraphMatrix *matrix = matrix_GraphMatrix_init(4, arr);
    matrix_GraphMatrix_addNode(matrix, "5");
    matrix_GraphMatrix_addEdge(matrix, "3", "5", 1);
    matrix_GraphMatrix_addEdge(matrix, "1", "2", 3);
    matrix_GraphMatrix_addEdge(matrix, "3", "1", 2);
    matrix_GraphMatrix_addEdge(matrix, "4", "2", 7);
    matrix_GraphMatrix_addEdge(matrix, "5", "1", 9);
    matrix_GraphMatrix_printMatrix(matrix);
    matrix_GraphMatrix_removeNode(matrix, "3");
    matrix_GraphMatrix_removeEdge(matrix, "1", "2");
    dfsMatrix(matrix);
    bfsMatrix(matrix);

    printf("\n");

    list_GraphList *list = list_GraphList_init(4, arr);
    list_GraphList_addNode(list, "5");
    list_GraphList_addEdge(list, "3", "5", 1);
    list_GraphList_addEdge(list, "1", "2", 3);
    list_GraphList_addEdge(list, "3", "1", 2);
    list_GraphList_addEdge(list, "4", "2", 7);
    list_GraphList_addEdge(list, "5", "1", 9);
    list_GraphList_removeNode(list, "3");
    list_GraphList_removeEdge(list, "1", "2");
    dfsList(list);
    bfsList(list);

    matrix_GraphMatrix_free(matrix);
    list_GraphList_free(list);
    return 0;
}