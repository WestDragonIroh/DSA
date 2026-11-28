// Graph Representation and Traversals

const std = @import("std");

// Main

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer {
        _ = gpa.deinit();
    }
    const allocator = gpa.allocator();

    // var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    // defer arena.deinit();
    // const allocator = arena.allocator();

    const T = []const u8;
    const Matrix = GraphMatrix(T, 0);
    const List = GraphList(T, 0);
    const len: usize = 4;
    var nodes = [len]T{ "1", "2", "3", "4" };

    var matrix: Matrix = undefined;
    try matrix.init(allocator, len, &nodes);
    try matrix.addNode("5");
    matrix.addEdge("3", "5", 1);
    matrix.addEdge("1", "2", 3);
    matrix.addEdge("3", "1", 2);
    matrix.addEdge("4", "2", 7);
    matrix.addEdge("5", "1", 9);
    // matrix.printMatrix();
    try matrix.removeNode("3");
    matrix.removeEdge("1", "2");
    try dfsMatrix(Matrix, matrix);
    try bfsMatrix(Matrix, matrix);
    matrix.deinit();

    std.debug.print("\n", .{});

    var list: List = undefined;
    try list.init(allocator, len, &nodes);
    try list.addNode("5");
    try list.addEdge("3", "5", 1);
    try list.addEdge("1", "2", 3);
    try list.addEdge("3", "1", 2);
    try list.addEdge("4", "2", 7);
    try list.addEdge("5", "1", 9);
    try list.removeNode("3");
    list.removeEdge("1", "2");
    try dfsList(List, list);
    try bfsList(List, list);
    list.deinit();
}

// Enums, Structs, Unions

pub fn SLL(comptime T: type) type {
    return struct {
        const Self = @This();

        const SLLNode = struct {
            value: T,
            next: ?*SLLNode,

            fn init(allocator: std.mem.Allocator, value: T, next: ?*SLLNode) !*SLLNode {
                var node = try allocator.create(SLLNode);
                node.value = value;
                node.next = next;
                return node;
            }
        };

        allocator: std.mem.Allocator,
        head: ?*SLLNode,
        tail: ?*SLLNode,
        len: usize,

        fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
            self.allocator = allocator;
            var head: ?*SLLNode = null;
            var temp: ?*SLLNode = null;
            if (arr) |a| {
                for (0..size) |i| {
                    const new_node = try SLLNode.init(allocator, a[i], null);
                    if (temp) |t| {
                        t.next = new_node;
                        temp = new_node;
                    } else {
                        head = new_node;
                        temp = new_node;
                    }
                }
            }
            self.head = head;
            self.tail = temp;
            self.len = size;
        }

        fn insertHead(self: *Self, value: T) !void {
            const new_node = try SLLNode.init(self.allocator, value, self.head);
            self.head = new_node;
            self.len += 1;
            if (self.tail == null) {
                self.tail = new_node;
            }
        }

        fn insertTail(self: *Self, value: T) !void {
            const new_node = try SLLNode.init(self.allocator, value, null);
            if (self.tail) |tail| {
                tail.next = new_node;
            } else {
                self.head = new_node;
            }
            self.tail = new_node;
            self.len += 1;
        }

        fn insert(self: *Self, value: T, index: usize) !void {
            if (index > self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            if (index == 0) {
                self.insertHead(value);
            } else if (index == self.len) {
                self.insertTail(value);
            } else {
                const new_node = try SLLNode.init(self.allocator, value, null);
                var temp = self.head;
                for (0..(index - 1)) |_| {
                    temp = temp.?.next;
                }
                new_node.next = temp.?.next;
                temp.?.next = new_node;
                self.len += 1;
            }
        }

        fn delete(self: *Self, index: usize) !void {
            if (index >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            var temp = self.head;
            if (index == 0) {
                self.head = self.head.?.next;
                self.allocator.destroy(temp.?);
            } else {
                for (0..(index - 1)) |_| {
                    temp = temp.?.next;
                }
                const next_node = temp.?.next;
                if (index == self.len - 1) {
                    self.tail = temp;
                }
                temp.?.next = temp.?.next.?.next;
                self.allocator.destroy(next_node.?);
            }
            self.len -= 1;
            if (self.len == 0) {
                self.head = null;
                self.tail = null;
            }
        }

        fn reverse(self: *Self) void {
            var prev_node: ?*SLLNode = null;
            var curr_node = self.head;
            var next_node = self.head;
            while (next_node != null) {
                next_node = next_node.?.next;
                curr_node.?.next = prev_node;
                prev_node = curr_node;
                curr_node = next_node;
            }
            self.head = prev_node;
        }

        fn deinit(self: *Self) void {
            var temp = self.head;
            var free_value: u1 = 0;
            switch (@typeInfo(T)) {
                .pointer => {
                    free_value = 1;
                },
                else => {},
            }
            while (temp) |t| {
                const to_free = t;
                temp = t.next;
                if (free_value == 1) {
                    self.allocator.destroy(t.value);
                }
                self.allocator.destroy(to_free);
            }
        }
    };
}

pub fn StackSLL(comptime T: type) type {
    return struct {
        const Self = @This();
        const Sll = SLL(T);

        allocator: std.mem.Allocator,
        list: Sll,

        fn init(self: *Self, allocator: std.mem.Allocator) !void {
            self.allocator = allocator;
            try self.list.init(allocator, null, 0);
        }

        fn push(self: *Self, value: T) !void {
            try self.list.insertHead(value);
        }

        fn pop(self: *Self) !void {
            try self.list.delete(0);
        }

        fn peek(self: *Self) !T {
            if (self.list.len > 0) {
                return self.list.head.?.value;
            } else {
                std.debug.print("Stack is empty\n", .{});
                return error.Empty;
            }
        }

        fn deinit(self: *Self) void {
            self.list.deinit();
        }
    };
}

pub fn QueueSLL(comptime T: type) type {
    return struct {
        const Self = @This();
        const Sll = SLL(T);

        allocator: std.mem.Allocator,
        list: Sll,

        fn init(self: *Self, allocator: std.mem.Allocator) !void {
            self.allocator = allocator;
            try self.list.init(allocator, null, 0);
        }

        fn enqueue(self: *Self, x: T) !void {
            try self.list.insertTail(x);
        }

        fn dequeue(self: *Self) !void {
            try self.list.delete(0);
        }

        fn peek(self: *Self) !T {
            if (self.list.len > 0) {
                return self.list.head.?.value;
            } else {
                std.debug.print("Queue is empty\n", .{});
                return error.Empty;
            }
        }

        fn deinit(self: *Self) void {
            self.list.deinit();
        }
    };
}

pub fn GraphMatrix(T: type, directed: u1) type {
    return struct {
        const Self = @This();

        allocator: std.mem.Allocator,
        matrix: [][]usize,
        nodes: []T,
        size: usize,
        len: usize,

        fn init(self: *Self, allocator: std.mem.Allocator, len: usize, nodes: ?[]T) !void {
            self.allocator = allocator;
            self.len = len;
            var size: usize = 4;
            while (len > size) : (size <<= 1) {}
            self.size = size;
            self.nodes = try allocator.alloc(T, size);
            if (len > 0) {
                for (nodes.?, 0..size) |*v, i| {
                    self.nodes[i] = v.*;
                }
            }
            self.matrix = try allocator.alloc([]usize, size);
            for (0..size) |i| {
                self.matrix[i] = try self.allocator.alloc(usize, size);
                for (0..size) |j| {
                    self.matrix[i][j] = 0;
                }
            }
        }

        fn resize(self: *Self, reduce: u1) !void {
            const old_nodes = self.nodes;
            const old_matrix = self.matrix;
            const old_size = self.size;
            if (reduce == 1) {
                self.size >>= 1;
            } else {
                self.size <<= 1;
            }
            self.nodes = try self.allocator.alloc(T, self.size);
            if (self.len > 0) {
                for (0..self.len) |i| {
                    self.nodes[i] = old_nodes[i];
                }
            }
            self.matrix = try self.allocator.alloc([]usize, self.size);
            for (0..self.size) |i| {
                self.matrix[i] = try self.allocator.alloc(usize, self.size);
                for (0..self.size) |j| {
                    if (i < self.len and j < self.len) {
                        self.matrix[i][j] = old_matrix[i][j];
                    } else {
                        self.matrix[i][j] = 0;
                    }
                }
            }
            self.freeNodesMatrix(old_nodes, old_matrix, old_size);
        }

        fn nodeIndex(self: *Self, node: T) usize {
            var idx: usize = 0;
            while (idx < self.len) : (idx += 1) {
                if (std.meta.eql(self.nodes[idx], node)) {
                    break;
                }
            }
            return idx;
        }

        fn addNode(self: *Self, node: T) !void {
            if (self.len != self.nodeIndex(node)) {
                return;
            }
            if (self.len == self.size) {
                try self.resize(0);
            }
            self.nodes[self.len] = node;
            for (0..self.len) |i| {
                self.matrix[i][self.len] = 0;
                self.matrix[self.len][i] = 0;
            }
            self.matrix[self.len][self.len] = 0;
            self.len += 1;
        }

        fn removeNode(self: *Self, node: T) !void {
            const idx = self.nodeIndex(node);
            if (idx == self.len) {
                return;
            }
            self.len -= 1;
            self.nodes[idx] = self.nodes[self.len];
            for (0..self.len) |i| {
                if (i == idx) {
                    self.matrix[idx][i] = self.matrix[self.len][self.len];
                } else {
                    self.matrix[idx][i] = self.matrix[self.len][i];
                    self.matrix[i][idx] = self.matrix[i][self.len];
                }
            }
            self.matrix[self.len][self.len] = 0;
            if ((self.len << 1) <= self.size) {
                try self.resize(1);
            }
        }

        fn addEdge(self: *Self, from: T, to: T, weight: usize) void {
            const from_idx = self.nodeIndex(from);
            const to_idx = self.nodeIndex(to);
            if (from_idx == self.len or to_idx == self.len) {
                return;
            }
            self.matrix[from_idx][to_idx] = weight;
            if (directed == 0) {
                self.matrix[to_idx][from_idx] = weight;
            }
        }

        fn removeEdge(self: *Self, from: T, to: T) void {
            const from_idx = self.nodeIndex(from);
            const to_idx = self.nodeIndex(to);
            if (from_idx == self.len or to_idx == self.len) {
                return;
            }
            self.matrix[from_idx][to_idx] = 0;
            if (directed == 0) {
                self.matrix[to_idx][from_idx] = 0;
            }
        }

        fn printMatrix(self: *Self) void {
            std.debug.print("Matrix\n", .{});
            for (0..self.len) |i| {
                for (0..self.len) |j| {
                    std.debug.print("{any} ", .{self.matrix[i][j]});
                }
                std.debug.print("\n", .{});
            }
        }

        fn freeNodesMatrix(self: *Self, nodes: []T, matrix: [][]usize, size: usize) void {
            self.allocator.free(nodes);
            for (0..size) |i| {
                self.allocator.free(matrix[i]);
            }
            self.allocator.free(matrix);
        }

        fn deinit(self: *Self) void {
            self.freeNodesMatrix(self.nodes, self.matrix, self.size);
        }
    };
}

pub fn GraphList(T: type, directed: u1) type {
    return struct {
        const Self = @This();

        const GraphListEdge = struct {
            dest: T,
            weight: usize,

            fn init(allocator: std.mem.Allocator, dest: T, weight: usize) !*GraphListEdge {
                var edge = try allocator.create(GraphListEdge);
                edge.dest = dest;
                edge.weight = weight;
                return edge;
            }
        };

        const Sll = SLL(*GraphListEdge);

        allocator: std.mem.Allocator,
        list: []Sll,
        nodes: []T,
        size: usize,
        len: usize,

        fn init(self: *Self, allocator: std.mem.Allocator, len: usize, nodes: ?[]T) !void {
            self.allocator = allocator;
            var size: usize = 4;
            while (len > size) : (size <<= 1) {}
            self.len = len;
            self.size = size;
            self.nodes = try allocator.alloc(T, size);
            self.list = try allocator.alloc(Sll, size);
            if (nodes) |arr| {
                for (arr, 0..) |n, i| {
                    self.nodes[i] = n;
                    try self.list[i].init(self.allocator, null, 0);
                }
            }
        }

        fn resize(self: *Self, reduce: u1) !void {
            const old_nodes = self.nodes;
            const old_list = self.list;
            if (reduce == 1) {
                self.size >>= 1;
            } else {
                self.size <<= 1;
            }
            self.nodes = try self.allocator.alloc(T, self.size);
            self.list = try self.allocator.alloc(Sll, self.size);
            for (0..self.len) |i| {
                self.nodes[i] = old_nodes[i];
                self.list[i] = old_list[i];
            }
            self.allocator.free(old_nodes);
            self.allocator.free(old_list);
        }

        fn nodeIndex(self: *Self, node: T) usize {
            var idx: usize = 0;
            while (idx < self.len) : (idx += 1) {
                if (std.meta.eql(self.nodes[idx], node)) {
                    break;
                }
            }
            return idx;
        }

        fn addNode(self: *Self, node: T) !void {
            if (self.len != self.nodeIndex(node)) {
                return;
            }
            if (self.len == self.size) {
                try self.resize(0);
            }
            self.nodes[self.len] = node;
            try self.list[self.len].init(self.allocator, null, 0);
            self.len += 1;
        }

        fn removeNode(self: *Self, node: T) !void {
            const idx = self.nodeIndex(node);
            if (idx == self.len) {
                return;
            }
            self.len -= 1;
            self.nodes[idx] = self.nodes[self.len];
            self.list[idx].deinit();
            self.list[idx] = self.list[self.len];
            if ((self.len << 1) <= self.size) {
                try self.resize(1);
            }
            for (0..self.len) |i| {
                self.removeEdgeFromList(self.list[i], node);
            }
        }

        fn addEdge(self: *Self, from: T, to: T, weight: usize) !void {
            const from_idx = self.nodeIndex(from);
            const to_idx = self.nodeIndex(to);
            if (from_idx == self.len or to_idx == self.len) {
                return;
            }
            var edge = try GraphListEdge.init(self.allocator, to, weight);
            try self.list[from_idx].insertHead(edge);
            if (directed == 0) {
                edge = try GraphListEdge.init(self.allocator, from, weight);
                try self.list[to_idx].insertHead(edge);
            }
        }

        fn removeEdgeFromList(self: *Self, sll: Sll, val: T) void {
            var list = sll;
            if (list.len == 0) {
                return;
            } else {
                var node_to_free: ?*Sll.SLLNode = null;
                if (list.head) |head| {
                    if (std.meta.eql(head.value.dest, val)) {
                        node_to_free = head;
                        list.head = head.next;
                        list.len -= 1;
                        if (list.len == 0) {
                            list.tail = null;
                        }
                    } else {
                        var temp = list.head orelse unreachable;
                        while (temp.next) |t| : (temp = t) {
                            if (std.meta.eql(t.value.dest, val)) {
                                node_to_free = t;
                                temp.next = t.next;
                                if (t.next == null) {
                                    list.tail = temp;
                                }
                                list.len -= 1;
                                break;
                            }
                        }
                    }
                }
                if (node_to_free) |n| {
                    self.allocator.destroy(n.value);
                    self.allocator.destroy(n);
                }
            }
        }

        fn removeEdge(self: *Self, from: T, to: T) void {
            const from_idx = self.nodeIndex(from);
            const to_idx = self.nodeIndex(to);
            if (from_idx == self.len or to_idx == self.len) {
                return;
            }
            self.removeEdgeFromList(self.list[from_idx], to);
            if (directed == 0) {
                self.removeEdgeFromList(self.list[to_idx], from);
            }
        }

        fn deinit(self: *Self) void {
            self.allocator.free(self.nodes);
            for (0..self.len) |i| {
                self.list[i].deinit();
            }
            self.allocator.free(self.list);
        }
    };
}

// Functions

fn dfsMatrix(T: type, graph: T) !void {
    var stack: StackSLL(usize) = undefined;
    try stack.init(graph.allocator);
    const len = graph.len;
    const visited = try graph.allocator.alloc(u1, len);
    defer graph.allocator.free(visited);

    for (0..len) |i| {
        visited[i] = 0;
    }
    for (0..len) |i| {
        if (visited[i] == 0) {
            std.debug.print("Visited {s}\n", .{graph.nodes[i]});
            visited[i] = 1;
            try stack.push(i);
            while (stack.list.len > 0) {
                const curr_idx = try stack.peek();
                var visit: u1 = 0;
                for (0..len) |j| {
                    if (visited[j] == 0 and graph.matrix[curr_idx][j] != 0) {
                        std.debug.print("Visited {s}\n", .{graph.nodes[j]});
                        visited[j] = 1;
                        try stack.push(j);
                        visit = 1;
                        break;
                    }
                }
                if (visit == 0) {
                    try stack.pop();
                }
            }
        }
    }
}

fn bfsMatrix(T: type, graph: T) !void {
    var queue: QueueSLL(usize) = undefined;
    try queue.init(graph.allocator);
    const len = graph.len;
    const visited = try graph.allocator.alloc(u1, len);
    defer graph.allocator.free(visited);

    for (0..len) |i| {
        visited[i] = 0;
    }
    for (0..len) |i| {
        if (visited[i] == 0) {
            std.debug.print("Visited {s}\n", .{graph.nodes[i]});
            visited[i] = 1;
            try queue.enqueue(i);
            while (queue.list.len > 0) {
                const curr_idx = try queue.peek();
                var visit: u1 = 0;
                for (0..len) |j| {
                    if (visited[j] == 0 and graph.matrix[curr_idx][j] != 0) {
                        std.debug.print("Visited {s}\n", .{graph.nodes[j]});
                        visited[j] = 1;
                        try queue.enqueue(j);
                        visit = 1;
                    }
                }
                if (visit == 0) {
                    try queue.dequeue();
                }
            }
        }
    }
}

fn dfsList(T: type, list: T) !void {
    var graph = list;
    var stack: StackSLL(usize) = undefined;
    try stack.init(graph.allocator);
    const len = graph.len;
    const visited = try graph.allocator.alloc(u1, len);
    defer graph.allocator.free(visited);

    for (0..len) |i| {
        visited[i] = 0;
    }
    for (0..len) |i| {
        if (visited[i] == 0) {
            std.debug.print("Visited {s}\n", .{graph.nodes[i]});
            visited[i] = 1;
            try stack.push(i);
            while (stack.list.len > 0) {
                const curr_idx = try stack.peek();
                var visit: u1 = 0;
                var temp = graph.list[curr_idx].head;
                while (temp) |t| : (temp = t.next) {
                    const j = graph.nodeIndex(t.value.dest);
                    if (visited[j] == 0) {
                        std.debug.print("Visited {s}\n", .{graph.nodes[j]});
                        visited[j] = 1;
                        try stack.push(j);
                        visit = 1;
                        break;
                    }
                }
                if (visit == 0) {
                    try stack.pop();
                }
            }
        }
    }
}

fn bfsList(T: type, list: T) !void {
    var graph = list;
    var stack: StackSLL(usize) = undefined;
    try stack.init(graph.allocator);
    const len = graph.len;
    const visited = try graph.allocator.alloc(u1, len);
    defer graph.allocator.free(visited);

    for (0..len) |i| {
        visited[i] = 0;
    }
    for (0..len) |i| {
        if (visited[i] == 0) {
            std.debug.print("Visited {s}\n", .{graph.nodes[i]});
            visited[i] = 1;
            try stack.push(i);
            while (stack.list.len > 0) {
                const curr_idx = try stack.peek();
                var visit: u1 = 0;
                var temp = graph.list[curr_idx].head;
                while (temp) |t| : (temp = t.next) {
                    const j = graph.nodeIndex(t.value.dest);
                    if (visited[j] == 0) {
                        std.debug.print("Visited {s}\n", .{graph.nodes[j]});
                        visited[j] = 1;
                        try stack.push(j);
                        visit = 1;
                        break;
                    }
                }
                if (visit == 0) {
                    try stack.pop();
                }
            }
        }
    }
}
