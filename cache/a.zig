//! Generic Template

const std = @import("std");
const USIZE_MAX = ~@as(usize, 0);

// Main

pub fn main() !void {
    std.debug.print("Hello World\n", .{});
}

// Enums, Structs, Unions

/// Dynamic array — behaves like a Python list.
/// T: Type of the elements.
/// g_fac: Growth factor of Vector.
///        g_fac below 1.2 or NaN falls back to VectorDefaultGrowthFactor.
/// cmp_func: int f(TYPE a, TYPE b) returning negative/0/positive.
///           Pass 0 to use default (a > b) - (a < b), only valid for
///           numeric types.
pub fn Vector(comptime T: type, comptime g_fac: ?f16, comptime cmp_func: ?fn (a: T, b: T) i8) type {
    const VectorDefaultGrowthFactor: f16 = 2.0;
    const VectorDefaultOccupancy: f16 = 0.8;
    const VectorDefaultEmpty: usize = 1;

    comptime var g = VectorDefaultGrowthFactor;
    if (g_fac) |g_f| {
        if (g_f >= 1.2) {
            g = g_f;
        }
    }

    return struct {
        const Self = @This();

        allocator: std.mem.Allocator,
        data: []T,
        len: usize,
        size: usize,

        fn _compare(self: *Self, a: T, b: T) i8 {
            _ = self;
            if (cmp_func) |f| {
                return f(a, b);
            } else {
                return (a > b) - (a < b);
            }
        }

        fn _nextSize(self: *Self, len: usize, size: usize) usize {
            _ = self;
            const occ = VectorDefaultOccupancy;
            if (size < 8) size = 8;
            while (len + occ >= size) {
                if (size * g >= USIZE_MAX) {
                    std.debug.print("Vector size capped at USIZE_MAX (len={})\n", .{len});
                    return USIZE_MAX;
                }
                size = @as(usize, size * g);
            }
            while ((len / occ) * g + VectorDefaultEmpty < size) {
                const n = @as(usize, (size / g));
                if (n < 8 or n <= len + (VectorDefaultEmpty) or n >= size) break;
                size = n;
            }
            return size;
        }

        fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
            self.allocator = allocator;
            self.len = (if (arr or size <= 0) 0 else size);
            self.size = 4;
            while (self.size < self.len) {
                self.size = @as(usize, self.size * g_fac);
            }
            self.data = try allocator.alloc(T, self.size);
            if (arr) |a| {
                for (a, 0..) |value, i| {
                    self.data[i] = value;
                }
            }
        }

        fn free(self: *Self) void {
            self.allocator.free(self.data);
        }

        fn _merge(self: *Self, data: []T, buf: []T, lo: usize, mid: usize, hi: usize) void {
            for (lo..(hi + 1)) |i| {
                buf[i] = data[i];
            }
            var i = lo;
            var j = mid + 1;
            var k = lo;
            while (i <= mid and j <= hi) {
                if (self._compare(buf[i], buf[j]) <= 0) {
                    data[k] = buf[i];
                    i += 1;
                } else {
                    data[k] = buf[j];
                    j += 1;
                }
                k += 1;
            }
            while (i <= mid) {
                data[k] = buf[i];
                i += 1;
                k += 1;
            }
            while (j <= hi) {
                data[k] = buf[j];
                j += 1;
                k += 1;
            }
        }

        fn _mergeSort(self: *Self, data: []T, buf: []T, lo: usize, hi: usize) void {
            if (lo >= hi) return;
            const mid = lo + (hi - lo) / 2;
            self._mergeSort(data, buf, lo, mid);
            self._mergeSort(data, buf, mid + 1, hi);
            self._merge(data, buf, lo, mid, hi);
        }

        fn get(self: *Self, i: usize) !T {
            if (i >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            return self.data[i];
        }

        fn set(self: *Self, i: usize, value: T) !void {
            if (i >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            self.data[i] = value;
        }

        fn getAt(self: *Self, i: usize) T {
            return self.data[i];
        }

        fn setAt(self: *Self, i: usize, value: T) void {
            self.data[i] = value;
        }

        fn swapRemove(self: *Self, i: usize) !T {
            if (i >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            const res = self.data[i];
            self.len -= 1;
            self.data[i] = self.data[self.len];
            return res;
        }

        fn swap(self: *Self, i: usize, j: usize) !void {
            if (i >= self.len or j >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            if (i != j) {
                const temp = self.data[i];
                self.data[i] = self.data[j];
                self.data[j] = temp;
            }
        }

        fn append(self: *Self, value: T) !void {
            if (self.len == self.size) {
                self._grow();
            }
            self.data[self.len] = value;
            self.len += 1;
        }

        fn insert(self: *Self, i: usize, value: T) !void {
            if (i >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            if (self.len == self.size) {
                try self._grow();
            }
            for (i..self.len) |j| {
                self.data[self.len - j] = self.data[self.len - j - 1];
            }
            self.data[i] = value;
            self.len += 1;
        }

        fn pop(self: *Self, i: ?usize) !T {
            var k: usize = self.len - 1;
            if (i) |idx| {
                k = idx;
            }
            if (k >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            const res = self.data[k];
            for (k..self.len) |j| {
                self.data[j] = self.data[j + 1];
            }
            return res;
        }

        fn find(self: *Self, value: T) usize {
            for (0..self.len) |i| {
                if (self._compare(self.data[i], value) == 0) {
                    return i;
                }
            }
            return self.len;
        }

        fn contains(self: *Self, value: T) bool {
            return self.find(value) != self.len;
        }

        fn count(self: *Self, value: T) usize {
            var res: usize = 0;
            for (0..self.len) |i| {
                if (self._compare(self.data[i], value) == 0) {
                    res += 1;
                }
            }
            return res;
        }

        fn removeVal(self: *Self, value: T) !T {
            const i = self.find(value);
            if (i == self.len) {
                std.debug.print("Value not Found\n", {});
                return error.ERR_OUT_OF_BOUND;
            }
            return self.pop(i);
        }

        fn reverse(self: *Self) void {
            var lo: usize = 0;
            var hi: usize = self.len - 1;
            while (lo < hi) {
                const temp = self.data[lo];
                self.data[lo] = self.data[hi];
                self.data[hi] = temp;
                lo += 1;
                hi -= 1;
            }
        }

        fn extend(self: *Self, other: *Self) !void {
            for (0..other.len) |i| {
                self.append(other.data[i]);
            }
        }

        fn copy(self: *Self, other: *Self) !void {
            other.init(self.allocator, self.data, self.size);
        }

        fn clear(self: *Self) void {
            self.len = 0;
        }

        fn shrinkToFit(self: *Self) !void {
            const new_size = if (self.len < 4) 4 else self.len;
            if (new_size == self.size) return;
            const new_data = try self.allocator.realloc(self.data, new_size);
            self.data = new_data;
            self.size = new_size;
        }

        fn sort(self: *Self) !void {
            if (self.len <= 1) return;
            const buf = try self.allocator.alloc(T, self.len);
            self._mergeSort(self.data, buf, 0, self.len - 1);
            self.allocator.free(buf);
        }
    };
}

pub fn LL(comptime T: type, comptime imp: enum { S, D, SC, DC }) type {
    return switch (imp) {
        .S => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                next: ?*Node,

                fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    var node = try allocator.create(Node);
                    node.value = value;
                    node.next = null;
                    return node;
                }
            };

            allocator: std.mem.Allocator,
            head: ?*Node,
            tail: ?*Node,
            len: usize,

            fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
                self.allocator = allocator;
                var head: ?*Node = null;
                var temp: ?*Node = null;
                errdefer {
                    var current = head;
                    while (current) |c| {
                        const next = c.next;
                        allocator.destroy(c);
                        current = next;
                    }
                }
                if (arr) |a| {
                    for (0..size) |i| {
                        const new_node = try Node.init(allocator, a[i]);
                        if (temp) |t| {
                            t.next = new_node;
                        } else {
                            head = new_node;
                        }
                        temp = new_node;
                    }
                } else {
                    size = 0;
                }
                self.head = head;
                self.tail = temp;
                self.len = size;
            }

            fn insert(self: *Self, index: usize, value: T) !void {
                if (index > self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                const new_node = try Node.init(self.allocator, value);
                if (index == 0) {
                    new_node.next = self.head;
                    self.head = new_node;
                    if (self.len == 0) {
                        self.tail = new_node;
                    }
                } else if (index == self.len) {
                    if (self.tail) |t| {
                        t.next = new_node;
                        self.tail = new_node;
                    }
                } else {
                    var temp = self.head;
                    for (0..(index - 1)) |_| {
                        temp = temp.?.next;
                    }
                    new_node.next = temp.?.next;
                    temp.?.next = new_node;
                }
                self.len += 1;
            }

            fn insertHead(self: *Self, value: T) !void {
                self.insert(0, value);
            }

            fn insertTail(self: *Self, value: T) !void {
                self.insert(self.len, value);
            }

            fn delete(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                var temp = self.head;
                var node_to_free = temp.?;
                if (index == 0) {
                    self.head = self.head.?.next;
                } else {
                    for (0..(index - 1)) |_| {
                        temp = temp.?.next;
                    }
                    node_to_free = temp.?.next.?;
                    if (index == self.len - 1) {
                        self.tail = temp;
                    }
                }
                self.allocator.destroy(node_to_free);
                self.len -= 1;
                if (self.len == 0) {
                    self.head = null;
                    self.tail = null;
                }
            }

            fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            fn deleteTail(self: *Self) !T {
                return self.delete(self.len - 1);
            }

            fn reverse(self: *Self) void {
                var prev_node: ?*Node = null;
                var curr_node = self.head;
                var next_node = self.head;
                while (next_node) |n| {
                    next_node = n.next;
                    curr_node.?.next = prev_node;
                    prev_node = curr_node;
                    curr_node = next_node;
                }
                self.tail = self.head;
                self.head = prev_node;
            }

            fn peek(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                // TODO: Complete this method
            }

            fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            /// TODO: Check if this method is working and safe to use.
            fn forEach(self: *Self, callback: anytype, context: anytype) void {
                var curr = self.head;
                while (curr) |node| {
                    callback(&node.data, context);
                    curr = node.next;
                }
            }

            fn free(self: *Self) void {
                var temp = self.head;
                while (temp) |t| {
                    const to_free = t;
                    temp = t.next;
                    self.allocator.destroy(to_free);
                }
            }
        },
        .D => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                prev: ?*Node,
                next: ?*Node,

                fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    var node = try allocator.create(Node);
                    node.value = value;
                    node.prev = null;
                    node.next = null;
                    return node;
                }
            };

            allocator: std.mem.Allocator,
            head: ?*Node,
            tail: ?*Node,
            len: usize,

            fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
                self.allocator = allocator;
                var head: ?*Node = null;
                var temp: ?*Node = null;
                errdefer {
                    var current = head;
                    while (current) |c| {
                        const next = c.next;
                        allocator.destroy(c);
                        current = next;
                    }
                }
                if (arr) |a| {
                    for (0..size) |i| {
                        const new_node = try Node.init(allocator, a[i]);
                        new_node.prev = temp;
                        if (temp) |t| {
                            t.next = new_node;
                        } else {
                            head = new_node;
                        }
                        temp = new_node;
                    }
                } else {
                    size = 0;
                }
                self.head = head;
                self.tail = temp;
                self.len = size;
            }

            fn insert(self: *Self, index: usize, value: T) !void {
                if (index > self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                const new_node = try Node.init(self.allocator, value);
                if (index == 0) {
                    new_node.next = self.head;
                    if (self.head) |h| {
                        h.prev = new_node;
                    } else {
                        self.tail = new_node;
                    }
                    self.head = new_node;
                } else if (index == self.len) {
                    if (self.tail) |t| {
                        new_node.prev = t;
                        t.next = new_node;
                        self.tail = new_node;
                    }
                } else {
                    if (index - 1 <= self.len - index) {
                        var temp = self.head;
                        for (0..(index - 1)) |_| {
                            temp = temp.?.next;
                        }
                        new_node.prev = temp;
                        new_node.next = temp.?.next;
                        temp.?.next.?.prev = new_node;
                        temp.?.next = new_node;
                    } else {
                        var temp = self.tail;
                        for (0..(self.len - index - 1)) |_| {
                            temp = temp.?.prev;
                        }
                        new_node.next = temp;
                        new_node.prev = temp.?.prev;
                        temp.?.prev.?.next = new_node;
                        temp.?.prev = new_node;
                    }
                }
                self.len += 1;
            }

            fn insertHead(self: *Self, value: T) !void {
                self.insert(0, value);
            }

            fn insertTail(self: *Self, value: T) !void {
                self.insert(self.len, value);
            }

            fn delete(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                var temp = self.head;
                var node_to_free = temp.?;
                if (index == 0) {
                    self.head = node_to_free.next;
                    if (self.head) {
                        self.head.prev = null;
                    } else {
                        self.tail = null;
                    }
                } else if (index == self.len - 1) {
                    node_to_free = self.tail.?;
                    self.tail = node_to_free.prev;
                    self.tail.?.next = null;
                } else {
                    if (index <= self.len - index - 1) {
                        for (0..(index - 1)) |_| {
                            temp = temp.?.next;
                        }
                        node_to_free = temp.?.next.?;
                        temp.?.next = node_to_free.next;
                        temp.?.next.?.prev = temp;
                    } else {
                        temp = self.tail;
                        for (0..(self.len - index - 2)) |_| {
                            temp = temp.?.prev;
                        }
                        node_to_free = temp.?.prev.?;
                        temp.?.prev = node_to_free.prev;
                        temp.?.prev.?.next = temp;
                    }
                }
                self.len -= 1;
                self.allocator.destroy(node_to_free);
            }

            fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            fn deleteTail(self: *Self) !T {
                return self.delete(self.len - 1);
            }

            fn reverse(self: *Self) void {
                var curr_node = self.head;
                var next_node = self.head;
                while (curr_node) |c| {
                    next_node = c.next;
                    c.next = c.prev;
                    c.prev = next_node;
                    curr_node = next_node;
                }
                curr_node = self.tail;
                self.tail = self.head;
                self.head = curr_node;
            }

            fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            fn free(self: *Self) void {
                var temp = self.head;
                while (temp) |t| {
                    const to_free = t;
                    temp = t.next;
                    self.allocator.destroy(to_free);
                }
            }
        },
        .SC => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                next: ?*Node,

                fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    var node = try allocator.create(Node);
                    node.value = value;
                    node.next = null;
                    return node;
                }
            };

            allocator: std.mem.Allocator,
            head: ?*Node,
            tail: ?*Node,
            len: usize,

            fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
                self.allocator = allocator;
                var head: ?*Node = null;
                var temp: ?*Node = null;
                errdefer {
                    var current = head;
                    while (current) |c| {
                        const next = c.next;
                        allocator.destroy(c);
                        current = next;
                    }
                }
                if (arr) |a| {
                    for (0..size) |i| {
                        const new_node = try Node.init(allocator, a[i]);
                        if (temp) |t| {
                            t.next = new_node;
                        } else {
                            head = new_node;
                        }
                        temp = new_node;
                    }
                } else {
                    size = 0;
                }
                self.head = head;
                self.tail = temp;
                self.len = size;
                if (self.tail) |t| {
                    t.next = self.head;
                }
            }

            fn insert(self: *Self, index: usize, value: T) !void {
                if (index > self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                const new_node = try Node.init(self.allocator, value);
                if (index == 0) {
                    new_node.next = self.head;
                    self.head = new_node;
                    if (self.len == 0) {
                        self.tail = new_node;
                    }
                    self.tail.next = new_node;
                } else if (index == self.len) {
                    if (self.tail) |t| {
                        new_node.next = self.head;
                        t.next = new_node;
                        self.tail = new_node;
                    }
                } else {
                    var temp = self.head;
                    for (0..(index - 1)) |_| {
                        temp = temp.?.next;
                    }
                    new_node.next = temp.?.next;
                    temp.?.next = new_node;
                }
                self.len += 1;
            }

            fn insertHead(self: *Self, value: T) !void {
                self.insert(0, value);
            }

            fn insertTail(self: *Self, value: T) !void {
                self.insert(self.len, value);
            }

            fn delete(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                var temp = self.head;
                var node_to_free = temp.?;
                if (self.len == 1) {
                    self.head = null;
                    self.tail = null;
                } else if (index == 0) {
                    self.head = self.head.?.next;
                    self.tail.?.next = self.head;
                } else {
                    for (0..(index - 1)) |_| {
                        temp = temp.?.next;
                    }
                    node_to_free = temp.?.next.?;
                    if (index == self.len - 1) {
                        self.tail = temp;
                    }
                    self.tail.?.next = self.head;
                }
                self.len -= 1;
                self.allocator.destroy(node_to_free);
            }

            fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            fn deleteTail(self: *Self) !T {
                return self.delete(self.len - 1);
            }

            fn reverse(self: *Self) void {
                var prev_node = self.tail;
                var curr_node = self.head;
                var next_node = self.head;
                for (0..self.len) |_| {
                    next_node = next_node.?.next;
                    curr_node.?.next = prev_node;
                    prev_node = curr_node;
                    curr_node = next_node;
                }
                self.tail = self.head;
                self.head = prev_node;
            }

            fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            fn free(self: *Self) void {
                var temp = self.head;
                for (0..self.len) |_| {
                    const to_free = temp.?;
                    temp = temp.?.next;
                    self.allocator.destroy(to_free);
                }
            }
        },
        .DC => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                prev: ?*Node,
                next: ?*Node,

                fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    var node = try allocator.create(Node);
                    node.value = value;
                    node.prev = null;
                    node.next = null;
                    return node;
                }
            };

            allocator: std.mem.Allocator,
            head: ?*Node,
            tail: ?*Node,
            len: usize,

            fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
                self.allocator = allocator;
                var head: ?*Node = null;
                var temp: ?*Node = null;
                errdefer {
                    var current = head;
                    while (current) |c| {
                        const next = c.next;
                        allocator.destroy(c);
                        current = next;
                    }
                }
                if (arr) |a| {
                    for (0..size) |i| {
                        const new_node = try Node.init(allocator, a[i]);
                        new_node.prev = temp;
                        if (temp) |t| {
                            t.next = new_node;
                        } else {
                            head = new_node;
                        }
                        temp = new_node;
                    }
                } else {
                    size = 0;
                }
                self.head = head;
                self.tail = temp;
                self.len = size;
                if (self.head) |h| {
                    h.prev = self.tail;
                    self.tail.?.next = self.head;
                }
            }

            fn insert(self: *Self, index: usize, value: T) !void {
                if (index > self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                const new_node = try Node.init(self.allocator, value);
                if (self.len == 0) {
                    new_node.prev = new_node;
                    new_node.next = new_node;
                    self.head = new_node;
                    self.tail = new_node;
                } else if (index == 0) {
                    new_node.prev = self.tail;
                    new_node.next = self.head;
                    self.head.?.prev = new_node;
                    self.tail.?.next = new_node;
                    self.head = new_node;
                } else if (index == self.len) {
                    new_node.prev = self.tail;
                    new_node.next = self.head;
                    self.head.?.prev = new_node;
                    self.tail.?.next = new_node;
                    self.tail = new_node;
                } else {
                    if (index - 1 <= self.len - index) {
                        var temp = self.head;
                        for (0..(index - 1)) |_| {
                            temp = temp.?.next;
                        }
                        new_node.prev = temp;
                        new_node.next = temp.?.next;
                        temp.?.next.?.prev = new_node;
                        temp.?.next = new_node;
                    } else {
                        var temp = self.tail;
                        for (0..(self.len - index - 1)) |_| {
                            temp = temp.?.prev;
                        }
                        new_node.next = temp;
                        new_node.prev = temp.?.prev;
                        temp.?.prev.?.next = new_node;
                        temp.?.prev = new_node;
                    }
                }
                self.len += 1;
            }

            fn insertHead(self: *Self, value: T) !void {
                self.insert(0, value);
            }

            fn insertTail(self: *Self, value: T) !void {
                self.insert(self.len, value);
            }

            fn delete(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                var temp = self.head;
                var node_to_free = temp.?;
                if (self.len == 1) {
                    self.head = null;
                    self.tail = null;
                } else if (index == 0) {
                    self.head = node_to_free.next;
                    self.head.?.prev = self.tail;
                    self.tail.?.next = self.head;
                } else if (index == self.len - 1) {
                    node_to_free = self.tail.?;
                    self.tail = node_to_free.prev;
                    self.tail.?.next = self.head;
                    self.head.?.prev = self.tail;
                } else {
                    if (index <= self.len - index - 1) {
                        for (0..(index - 1)) |_| {
                            temp = temp.?.next;
                        }
                        node_to_free = temp.?.next.?;
                        temp.?.next = node_to_free.next;
                        temp.?.next.?.prev = temp;
                    } else {
                        temp = self.tail;
                        for (0..(self.len - index - 2)) |_| {
                            temp = temp.?.prev;
                        }
                        node_to_free = temp.?.prev.?;
                        temp.?.prev = node_to_free.prev;
                        temp.?.prev.?.next = temp;
                    }
                }
                self.len -= 1;
                self.allocator.destroy(node_to_free);
            }

            fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            fn deleteTail(self: *Self) !T {
                return self.delete(self.len - 1);
            }

            fn reverse(self: *Self) void {
                var curr_node = self.head;
                var next_node = self.head;
                for (0..self.len) |_| {
                    next_node = curr_node.?.next;
                    curr_node.?.next = curr_node.?.prev;
                    curr_node.?.prev = next_node;
                    curr_node = next_node;
                }
                curr_node = self.tail;
                self.tail = self.head;
                self.head = curr_node;
            }

            fn peekHead(self: *Self) !T {
                if (self.len == 0) {
                    return self.head.?.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            fn peekTail(self: *Self) !T {
                if (self.len == 0) {
                    return self.tail.?.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            fn free(self: *Self) void {
                var temp = self.head;
                for (0..self.len) |_| {
                    const to_free = temp;
                    temp = temp.?.next;
                    self.allocator.destroy(to_free);
                }
            }
        },
    };
}

pub fn Stack(comptime T: type, comptime imp: enum { Array, LL }, comptime n: usize) type {
    return switch (imp) {
        .Array => struct {
            const Self = @This();

            list: [n]T,
            len: usize,

            fn init(self: *Self) void {
                self.len = 0;
            }

            fn push(self: *Self, value: T) !void {
                if (self.len == n) {
                    std.debug.print("Stack is full\n", .{});
                    return error.Overflow;
                }
                self.list[self.len] = value;
                self.len += 1;
            }

            fn pop(self: *Self) !T {
                if (self.len == 0) {
                    std.debug.print("Stack is empty\n", .{});
                    return error.Underflow;
                }
                self.len -= 1;
                return self.list[self.len];
            }

            fn peek(self: *Self) !T {
                if (self.len == 0) {
                    std.debug.print("Stack is empty\n", .{});
                    return error.Empty;
                }
                return self.list[self.len - 1];
            }

            fn free(self: *Self) void {
                self.len = 0;
            }
        },
        .LL => struct {
            const Self = @This();

            list: LL(T, .S),

            fn init(self: *Self, allocator: std.mem.Allocator) !void {
                try self.list.init(allocator, null, 0);
            }

            fn push(self: *Self, value: T) !void {
                try self.list.insertHead(value);
            }

            fn pop(self: *Self) !T {
                return self.list.deleteHead();
            }

            fn peek(self: *Self) !T {
                if (self.list.len == 0) {
                    std.debug.print("Stack is empty\n", .{});
                    return error.Empty;
                }
                return self.list.peekHead();
            }

            fn free(self: *Self) void {
                self.list.free();
            }
        },
    };
}

pub fn Queue(comptime T: type, comptime imp: enum { Array, LL, DE }, comptime n: usize) type {
    return switch (imp) {
        .Array => struct {
            const Self = @This();

            list: [n]T,
            front: usize,
            rear: usize,

            fn init(self: *Self) void {
                self.front = n;
                self.rear = n;
            }

            fn enqueue(self: *Self, value: T) !void {
                if (self.rear == n) {
                    self.front = 0;
                    self.rear = 0;
                } else {
                    self.rear = (self.rear + 1) % n;
                    if (self.rear == self.front) {
                        std.debug.print("Queue is full\n", .{});
                        return error.Overflow;
                    }
                }
                self.list[self.rear] = value;
            }

            fn dequeue(self: *Self) !T {
                if (self.front == -1) {
                    std.debug.print("Queue is empty\n", .{});
                    return error.Underflow;
                }
                const res = self.list[self.front];
                if (self.front == self.rear) {
                    self.front = -1;
                    self.rear = -1;
                } else {
                    self.front = (self.front + 1) % n;
                }
                return res;
            }

            fn peek(self: *Self) !T {
                if (self.front == -1) {
                    std.debug.print("Queue is empty\n", .{});
                    return error.Empty;
                }
                return self.list[self.front];
            }

            fn free(self: *Self) void {
                self.front = -1;
                self.rear = -1;
            }
        },
        .LL => struct {
            const Self = @This();

            list: LL(T, .S),

            fn init(self: *Self, allocator: std.mem.Allocator) !void {
                try self.list.init(allocator, null, 0);
            }

            fn enqueue(self: *Self, value: T) !void {
                try self.list.insertTail(value);
            }

            fn dequeue(self: *Self) !T {
                return self.list.deleteHead();
            }

            fn peek(self: *Self) !T {
                if (self.list.len == 0) {
                    std.debug.print("Queue is empty\n", .{});
                    return error.Empty;
                }
                return self.list.peekHead();
            }

            fn free(self: *Self) void {
                self.list.free();
            }
        },
        .DE => struct {
            const Self = @This();

            list: LL(T, .D),

            fn init(self: *Self, allocator: std.mem.Allocator) !void {
                try self.list.init(allocator, null, 0);
            }

            fn enqueueFront(self: *Self, value: T) !void {
                try self.list.insertHead(value);
            }
            fn enqueueRear(self: *Self, value: T) !void {
                try self.list.insertTail(value);
            }

            fn dequeueFront(self: *Self) !T {
                return self.list.deleteHead();
            }
            fn dequeueRear(self: *Self) !T {
                return self.list.deleteTail();
            }

            fn peekFront(self: *Self) !T {
                if (self.list.len == 0) {
                    std.debug.print("Queue is empty\n", .{});
                    return error.Empty;
                }
                return self.list.peekHead();
            }
            fn peekRear(self: *Self) !T {
                if (self.list.len == 0) {
                    std.debug.print("Queue is empty\n", .{});
                    return error.Empty;
                }
                return self.list.peekTail();
            }

            fn free(self: *Self) void {
                self.list.free();
            }
        },
    };
}

// TODO: Fix list implementation with degree similar to C file.
pub fn Graph(T: type, directed: u1, imp: enum { Matrix, List }, cmp_func: ?fn (a: T, b: T) i8) type {
    return switch (imp) {
        .Matrix => struct {
            const Self = @This();

            const Row = Vector(usize, 2, null);
            const Matrix = Vector(Row, 2, null);
            const Nodes = Vector(T, 2, _compare);

            allocator: std.mem.Allocator,
            matrix: Matrix,
            nodes: Nodes,

            fn _compare(self: *Self, a: T, b: T) i8 {
                _ = self;
                if (cmp_func) |f| {
                    return f(a, b);
                } else {
                    return (a > b) - (a < b);
                }
            }

            fn init(self: *Self, allocator: std.mem.Allocator, nodes: ?[]T, len: usize) !void {
                self.allocator = allocator;
                self.nodes.init(allocator, nodes, len);
                self.matrix.init(allocator, null, 0);
                for (0..len) |_| {
                    const row: Row = undefined;
                    const arr = [_]usize{USIZE_MAX} * len;
                    row.init(allocator, arr, len);
                    self.matrix.append(row);
                }
            }

            fn free(self: *Self) void {
                for (0..self.matrix.len) |i| {
                    self.matrix.getAt(i).free();
                }
                self.matrix.free();
                self.nodes.free();
            }

            fn copyEmpty(self: *Self, out: *Self) !void {
                try out.init(self.allocator, self.nodes.data, self.numNodes());
            }

            fn nodeIndex(self: *Self, node: T) usize {
                return self.nodes.find(node);
            }

            fn numNodes(self: *Self) usize {
                return self.nodes.len;
            }

            fn numEdges(self: *Self) usize {
                var res: usize = 0;
                var diag: usize = 0;
                for (0..self.numNodes()) |i| {
                    for (0..self.numNodes()) |j| {
                        if (self.matrix.getAt(i).getAt(j) < USIZE_MAX) {
                            if (i == j) {
                                diag += 1;
                            } else {
                                res += 1;
                            }
                        }
                    }
                }
                if (directed == 0) {
                    res >>= 1;
                }
                res += diag;
                return res;
            }

            fn edgeWeight(self: *Self, from: T, to: T) usize {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    return USIZE_MAX;
                }
                return self.matrix.getAt(from_idx).getAt(to_idx);
            }

            fn addEdge(self: *Self, from: T, to: T, weight: usize) void {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    return;
                }
                if (self.matrix.getAt(from_idx).getAt(to_idx) > weight) {
                    self.matrix.getAt(from_idx).setAt(to_idx, weight);
                }
                if (directed == 0) {
                    if (self.matrix.getAt(to_idx).getAt(from_idx) > weight) {
                        self.matrix.getAt(to_idx).setAt(from_idx, weight);
                    }
                }
            }

            fn removeEdge(self: *Self, from: T, to: T) void {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    return;
                }
                self.matrix.getAt(from_idx).setAt(to_idx, USIZE_MAX);
                if (directed == 0) {
                    self.matrix.getAt(to_idx).setAt(from_idx, USIZE_MAX);
                }
            }

            fn addNode(self: *Self, node: T) !void {
                if (self.numNodes() != self.nodeIndex(node)) {
                    return;
                }
                self.nodes.append(node);
                for (0..self.numNodes()) |i| {
                    self.matrix.getAt(i).append(USIZE_MAX);
                }
                const row: Row = undefined;
                const arr = [self.matrix.len + 1]usize{USIZE_MAX};
                row.init(self.allocator, arr, self.matrix.len + 1);
                self.matrix.append(row);
            }

            fn removeNode(self: *Self, node: T) !void {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return;
                }
                self.matrix.getAt(idx).free();
                self.matrix.swapRemove(idx);
                self.nodes.swapRemove(idx);
                for (0..self.numNodes()) |i| {
                    self.matrix.getAt(i).swapRemove(idx);
                }
            }

            fn outDegree(self: *Self, node: T) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                const res: usize = 0;
                for (0..self.matrix.len) |i| {
                    if (self.matrix.getAt(idx).getAt(i) < USIZE_MAX) {
                        res += 1;
                    }
                }
                return res;
            }

            fn inDegree(self: *Self, node: T) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                const res: usize = 0;
                for (0..self.matrix.len) |i| {
                    if (self.matrix.getAt(i).getAt(idx) < USIZE_MAX) {
                        res += 1;
                    }
                }
                return res;
            }

            fn degree(self: *Self, node: T) usize {
                return self.outDegree(node) + (if (directed == 0) 0 else self.inDegree(node));
            }

            fn neighbor(self: *Self, node: T, i: usize) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return self.numNodes();
                }
                var k: usize = 0;
                for (0..self.numNodes()) |j| {
                    if (self.matrix.getAt(idx).getAt(j) < USIZE_MAX) {
                        if (k == i) {
                            return j;
                        }
                        k += 1;
                    }
                }
                return self.numNodes();
            }

            fn print(self: *Self) void {
                std.debug.print("Matrix:\n", .{});
                std.debug.print("x ", .{});
                for (0..self.numNodes()) |i| {
                    std.debug.print("{} ", .{i + 1});
                }
                std.debug.print("\n", .{});
                for (0..self.len) |i| {
                    std.debug.print("{} ", .{i + 1});
                    for (0..self.len) |j| {
                        std.debug.print("{any} ", .{self.matrix.getAt(i).getAt(j)});
                    }
                    std.debug.print("\n", .{});
                }
            }
        },
        .List => struct {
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

            const smt = Vector(u64, 1.5, null);
            const Edges = Vector(*GraphListEdge, 2, null);
            const List = Vector(Edges, 2, null);
            const Deg = Vector(usize, 2, null);
            const Nodes = Vector(T, 2, _compare);

            allocator: std.mem.Allocator,
            list: List,
            out_deg: Deg,
            in_deg: Deg,
            nodes: Nodes,

            fn _compare(self: *Self, a: T, b: T) i8 {
                _ = self;
                if (cmp_func) |f| {
                    return f(a, b);
                } else {
                    return (a > b) - (a < b);
                }
            }

            fn init(self: *Self, allocator: std.mem.Allocator, nodes: ?[]T, len: usize) !void {
                self.allocator = allocator;
                self.list.init(allocator, null, 0);
                self.out_deg.init(allocator, [len]usize{0}, len);
                self.in_deg.init(allocator, [len]usize{0}, len);
                self.nodes.init(allocator, nodes, len);
                for (0..len) |_| {
                    const edges: Edges = undefined;
                    edges.init(allocator, null, 0);
                    self.list.append(edges);
                }
            }

            fn free(self: *Self) void {
                for (0..self.list.len) |i| {
                    while (self.list.getAt(i).pop(null)) |to_free| {
                        self.allocator.destroy(to_free);
                    } else |_| {}
                    self.list.getAt(i).free();
                }
                self.out_deg.free();
                self.in_deg.free();
                self.nodes.free();
                self.allocator.free(self.list);
            }

            fn copyEmpty(self: *Self, out: *Self) !void {
                try out.init(self.allocator, self.nodes.data, self.numNodes());
            }

            fn nodeIndex(self: *Self, node: T) usize {
                return self.nodes.find(node);
            }

            fn numNodes(self: *Self) usize {
                return self.nodes.len;
            }

            fn numEdges(self: *Self) usize {
                var res: usize = 0;
                var diag: usize = 0;
                for (0..self.numNodes()) |i| {
                    for (0..self.list.getAt(i).len) |j| {
                        const edge = self.list.getAt(i).getAt(j);
                        if (self._compare(self.nodes.getAt(i), edge.dest) == 0) {
                            diag += 1;
                        } else {
                            res += 1;
                        }
                    }
                }
                if (directed == 0) {
                    res >>= 1;
                }
                res += diag;
                return res;
            }

            fn edgeWeight(self: *Self, from: T, to: T) usize {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    return USIZE_MAX;
                }
                for (0..self.list.getAt(from_idx).len) |i| {
                    if (self._compare(to, self.list.getAt(from_idx).getAt(i).dest) == 0) {
                        return self.list.getAt(from_idx).getAt(i).weight;
                    }
                }
                return USIZE_MAX;
            }

            fn addEdge(self: *Self, from: T, to: T, weight: usize) !void {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    return;
                }
                for (self.list.getAt(from_idx).data) |edge| {
                    if (self._compare(to, edge.dest) == 0) {
                        if (edge.weight < weight) {
                            edge.weight = weight;
                        }
                        break;
                    }
                } else {
                    const edge = try GraphListEdge.init(self.allocator, to, weight);
                    self.list.getAt(from_idx).append(edge);
                    if (from_idx != to_idx) {
                        self.in_deg.setAt(to_idx, self.in_deg.getAt(to_idx) + 1);
                    }
                    self.out_deg.setAt(from_idx, self.out_deg.getAt(from_idx) + 1);
                }
                if (directed == 0) {
                    for (self.list.getAt(to_idx).data) |edge| {
                        if (self._compare(from, edge.dest) == 0) {
                            if (edge.weight < weight) {
                                edge.weight = weight;
                            }
                            break;
                        }
                    } else {
                        const edge = try GraphListEdge.init(self.allocator, from, weight);
                        self.list.getAt(to_idx).append(edge);
                        if (from_idx != to_idx) {
                            self.in_deg.setAt(from_idx, self.in_deg.getAt(from_idx) + 1);
                            self.out_deg.setAt(to_idx, self.out_deg.getAt(to_idx) + 1);
                        }
                    }
                }
            }

            fn removeEdge(self: *Self, from: T, to: T) void {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    return;
                }

                for (self.list.getAt(from_idx).data, 0..) |edge, i| {
                    if (self._compare(to, edge.dest) == 0) {
                        self.list.getAt(from_idx).pop(i);
                        self.allocator.destroy(edge);
                        if (from_idx != to_idx) {
                            self.in_deg.setAt(to_idx, self.in_deg.getAt(to_idx) - 1);
                        }
                        self.out_deg.setAt(from_idx, self.out_deg.getAt(from_idx) - 1);
                        break;
                    }
                }
                if (directed == 0) {
                    for (self.list.getAt(to_idx).data, 0..) |edge, i| {
                        if (self._compare(from, edge.dest) == 0) {
                            self.list.getAt(to_idx).pop(i);
                            self.allocator.destroy(edge);
                            if (from_idx != to_idx) {
                                self.in_deg.setAt(from_idx, self.in_deg.getAt(from_idx) - 1);
                                self.out_deg.setAt(to_idx, self.out_deg.getAt(to_idx) - 1);
                            }
                            break;
                        }
                    }
                }
            }

            fn addNode(self: *Self, node: T) !void {
                if (self.numNodes() != self.nodeIndex(node)) {
                    return;
                }
                const edges: Edges = undefined;
                edges.init(self.allocator, null, 0);
                self.list.append(edges);
                self.out_deg.append(0);
                self.in_deg.append(0);
                self.nodes.append(node);
            }

            fn removeNode(self: *Self, node: T) !void {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return;
                }
                for (0..self.numNodes()) |i| {
                    self.removeEdge(node, self.nodes.getAt(i));
                    self.removeEdge(self.nodes.getAt(i), node);
                }
                self.list.getAt(idx).free();
                self.list.swapRemove(idx);
                self.out_deg.swapRemove(idx);
                self.in_deg.swapRemove(idx);
                self.nodes.swapRemove(idx);
            }

            fn outDegree(self: *Self, node: T) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                return self.out_deg.getAt(idx);
            }

            fn inDegree(self: *Self, node: T) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                return self.in_deg.getAt(idx);
            }

            fn degree(self: *Self, node: T) usize {
                return self.outDegree(node) + (if (directed == 0) 0 else self.inDegree(node));
            }

            fn neighbor(self: *Self, node: T, i: usize) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes() or i >= self.list.getAt(idx).len) {
                    return self.numNodes();
                }
                return self.nodeIndex(self.list.getAt(idx).getAt(i).dest);
            }

            fn print(self: *Self) void {
                std.debug.print("Edges:\n", .{});
                for (0..self.numNodes()) |i| {
                    for (0..self.list.getAt(i).len) |j| {
                        const edge = self.list.getAt(i).getAt(j);
                        std.debug.print("From: {}, To:{}, Weight:{}.\n", .{ i, self.nodeIndex(edge.dest), edge.weight });
                    }
                }
            }
        },
    };
}

// Functions
