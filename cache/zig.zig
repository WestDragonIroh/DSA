// Graph Representation and Traversals

const std = @import("std");
const USIZE_MAX = ~@as(usize, 0);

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

    const nodes_len: usize = 7;
    const edge_len: usize = 11;
    var nodes = [nodes_len]T{ "1", "2", "3", "4", "5", "6", "7" };
    var edges: [edge_len][3]usize = .{ .{ 0, 1, 2 }, .{ 0, 2, 3 }, .{ 0, 3, 3 }, .{ 1, 2, 4 }, .{ 1, 4, 3 }, .{ 2, 3, 5 }, .{ 2, 4, 1 }, .{ 2, 5, 6 }, .{ 3, 5, 7 }, .{ 4, 5, 8 }, .{ 5, 6, 9 } };
    var kruskals_mst: [edge_len][3]usize = undefined;
    var kruskals_len = edge_len;
    var parent: [nodes_len]usize = undefined;

    kruskals(edges[0..], parent[0..], kruskals_mst[0..], edge_len, &kruskals_len, nodes_len);
    std.debug.print("Kruskal Edges\n", .{});
    for (0..kruskals_len) |i| {
        std.debug.print("{} {} {}\n", .{ kruskals_mst[i][0], kruskals_mst[i][1], kruskals_mst[i][2] });
    }

    var matrix: Matrix = undefined;
    try matrix.init(allocator, nodes_len, &nodes);
    defer matrix.deinit();
    for (0..edge_len) |i| {
        matrix.addEdge(nodes[edges[i][0]], nodes[edges[i][1]], edges[i][2]);
    }
    matrix.print();

    var result_matrix: Matrix = undefined;
    try matrix.prims(&result_matrix);
    defer result_matrix.deinit();
    result_matrix.print();

    var list: List = undefined;
    try list.init(allocator, nodes_len, &nodes);
    defer list.deinit();
    for (0..edge_len) |i| {
        try list.addEdge(nodes[edges[i][0]], nodes[edges[i][1]], edges[i][2]);
    }
    list.print();

    var result_list: List = undefined;
    try list.prims(&result_list);
    defer result_list.deinit();
    result_list.print();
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
                for (nodes.?, 0..) |*v, i| {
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

        fn addEdgeIndex(self: *Self, from_idx: usize, to_idx: usize, weight: usize) void {
            if (from_idx == self.len or to_idx == self.len) {
                return;
            }
            self.matrix[from_idx][to_idx] = weight;
            if (directed == 0) {
                self.matrix[to_idx][from_idx] = weight;
            }
        }

        fn addEdge(self: *Self, from: T, to: T, weight: usize) void {
            self.addEdgeIndex(self.nodeIndex(from), self.nodeIndex(to), weight);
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

        fn print(self: *Self) void {
            std.debug.print("Matrix:\n", .{});
            std.debug.print("x ", .{});
            for (0..self.len) |i| {
                std.debug.print("{} ", .{i + 1});
            }
            std.debug.print("\n", .{});
            for (0..self.len) |i| {
                std.debug.print("{} ", .{i + 1});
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

        fn prims(self: *Self, result: *Self) !void {
            try result.init(self.allocator, self.len, self.nodes);
            const len = self.len;
            const visited = try self.allocator.alloc(usize, len);
            defer self.allocator.free(visited);
            for (0..len) |i| {
                visited[i] = len;
            }
            visited[0] = 0;
            var visit: usize = 1;
            while (visited[len - 1] == len) : (visit += 1) {
                var i: usize = 0;
                var min_x: usize = undefined;
                var min_y: usize = undefined;
                var min_weight: usize = USIZE_MAX;
                while (i < visit) : (i += 1) {
                    for (0..len) |j| {
                        var v: u1 = 0;
                        for (0..visit) |k| {
                            if (j == visited[k]) {
                                v = 1;
                                break;
                            }
                        }
                        if (v == 0 and self.matrix[visited[i]][j] > 0 and min_weight > self.matrix[visited[i]][j]) {
                            min_weight = self.matrix[visited[i]][j];
                            min_x = visited[i];
                            min_y = j;
                        }
                    }
                }
                if (min_weight == USIZE_MAX) {
                    std.debug.print("Disconected Graph\n", .{});
                    return error.DisconectedGraph;
                }
                result.addEdgeIndex(min_x, min_y, min_weight);
                visited[visit] = min_y;
            }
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

        fn print(self: *Self) void {
            std.debug.print("Edges:\n", .{});
            for (0..self.len) |i| {
                var temp = self.list[i].head;
                while (temp) |t| : (temp = t.next) {
                    std.debug.print("{} {} {}\n", .{ i + 1, self.nodeIndex(t.value.dest), t.value.weight });
                }
            }
        }

        fn deinit(self: *Self) void {
            self.allocator.free(self.nodes);
            for (0..self.len) |i| {
                self.list[i].deinit();
            }
            self.allocator.free(self.list);
        }

        fn prims(self: *Self, result: *Self) !void {
            try result.init(self.allocator, self.len, self.nodes);
            const len = self.len;
            const visited = try self.allocator.alloc(usize, len);
            defer self.allocator.free(visited);
            for (0..len) |i| {
                visited[i] = len;
            }
            visited[0] = 0;
            var visit: usize = 1;
            while (visited[len - 1] == len) : (visit += 1) {
                var i: usize = 0;
                var min_x: usize = undefined;
                var min_y: usize = undefined;
                var min_weight: usize = USIZE_MAX;
                while (i < visit) : (i += 1) {
                    var temp = self.list[visited[i]].head;
                    while (temp) |t| : (temp = t.next) {
                        var v: u1 = 0;
                        for (0..visit) |k| {
                            if (visited[k] == self.nodeIndex(t.value.dest)) {
                                v = 1;
                                break;
                            }
                        }
                        if (v == 0 and t.value.weight > 0 and min_weight > t.value.weight) {
                            min_weight = t.value.weight;
                            min_x = visited[i];
                            min_y = self.nodeIndex(t.value.dest);
                        }
                    }
                }
                if (min_weight == USIZE_MAX) {
                    std.debug.print("Disconected Graph\n", .{});
                    return error.DisconectedGraph;
                }
                try result.addEdge(self.nodes[min_x], self.nodes[min_y], min_weight);
                visited[visit] = min_y;
            }
        }
    };
}

// Functions

pub fn mergeSortEdges(edges: [][3]usize, buffer: [][3]usize, start_idx: usize, end_idx: usize) void {
    if (start_idx == end_idx) {
        return;
    }
    const mid_idx = start_idx + (end_idx - start_idx) / 2;
    mergeSortEdges(edges, buffer, start_idx, mid_idx);
    mergeSortEdges(edges, buffer, mid_idx + 1, end_idx);
    var i = start_idx;
    var j = mid_idx + 1;
    var k: usize = 0;
    while (i <= mid_idx or j <= end_idx) : (k += 1) {
        if (i <= mid_idx and j <= end_idx) {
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
    }
    for (start_idx..(end_idx + 1)) |l| {
        edges[l][0] = buffer[l - start_idx][0];
        edges[l][1] = buffer[l - start_idx][1];
        edges[l][2] = buffer[l - start_idx][2];
    }
}

pub fn unionFind(parent: []usize, node: usize) usize {
    if (parent[node] != node) {
        parent[node] = unionFind(parent, parent[node]);
    }
    return parent[node];
}

pub fn kruskals(edges: [][3]usize, parent: []usize, result: [][3]usize, edge_len: usize, result_len: *usize, node_num: usize) void {
    mergeSortEdges(edges, result, 0, edge_len - 1);
    for (0..node_num) |i| {
        parent[i] = i;
    }
    var k: usize = 0;
    for (0..edge_len) |i| {
        const x_parent = unionFind(parent, edges[i][0]);
        const y_parent = unionFind(parent, edges[i][1]);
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
        result_len.* = k;
    } else {
        std.debug.print("Disconected Graph\n", .{});
        result_len.* = 0;
    }
}
