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

    var g = VectorDefaultGrowthFactor;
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

        pub fn _compare(self: *Self, a: T, b: T) i8 {
            _ = self;
            if (cmp_func) |f| {
                return f(a, b);
            } else {
                return @intCast(@as(i16, @intFromBool(a > b)) - @as(i16, @intFromBool(a < b)));
            }
        }

        pub fn _nextSize(self: *Self, len: usize, size_in: usize) usize {
            var size = size_in;
            const occ = VectorDefaultOccupancy;
            if (size < 8) size = 8;
            while (@as(f64, @floatFromInt(len)) + @as(f64, occ) >= @as(f64, @floatFromInt(size))) {
                if (@as(f64, @floatFromInt(size)) * @as(f64, g) >= @as(f64, @floatFromInt(USIZE_MAX))) {
                    std.debug.print("Vector size capped at USIZE_MAX (len={})\n", .{len});
                    return USIZE_MAX;
                }
                size = @intFromFloat(@as(f64, @floatFromInt(size)) * @as(f64, g));
            }
            while (@as(f64, @floatFromInt(len)) / @as(f64, occ) * @as(f64, g) + @as(f64, @floatFromInt(VectorDefaultEmpty)) < @as(f64, @floatFromInt(size))) {
                const n = @as(usize, @intFromFloat(@as(f64, @floatFromInt(size)) / @as(f64, g)));
                if (n < 8 or n <= len + (VectorDefaultEmpty) or n >= size) break;
                size = n;
            }
            return size;
        }

        pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
            self.allocator = allocator;
            if (arr) |a| {
                if (size > a.len) return error.OutOfBound;
            }
            self.len = if (arr == null) 0 else size;
            self.size = 4;
            while (self.size < self.len) {
                self.size = @intFromFloat(@as(f64, @floatFromInt(self.size)) * @as(f64, g));
            }
            if (arr) |a| {
                if (size > a.len) return error.OutOfBound;
            }
            self.data = try allocator.alloc(T, self.size);
            if (arr) |a| {
                for (a[0..size], 0..) |value, i| {
                    self.data[i] = value;
                }
            }
        }

        pub fn free(self: *Self) void {
            self.allocator.free(self.data);
        }

        pub fn _merge(self: *Self, data: []T, buf: []T, lo: usize, mid: usize, hi: usize) void {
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

        pub fn _mergeSort(self: *Self, data: []T, buf: []T, lo: usize, hi: usize) void {
            if (lo >= hi) return;
            const mid = lo + (hi - lo) / 2;
            self._mergeSort(data, buf, lo, mid);
            self._mergeSort(data, buf, mid + 1, hi);
            self._merge(data, buf, lo, mid, hi);
        }

        pub fn _grow(self: *Self) !void {
            const new_size = self._nextSize(self.len + 1, self.size);
            if (new_size <= self.size) return error.OutOfMemory;
            self.data = try self.allocator.realloc(self.data, new_size);
            self.size = new_size;
        }

        pub fn get(self: *Self, i: usize) !T {
            if (i >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            return self.data[i];
        }

        pub fn set(self: *Self, i: usize, value: T) !void {
            if (i >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            self.data[i] = value;
        }

        pub fn getAt(self: *Self, i: usize) T {
            return self.data[i];
        }

        pub fn setAt(self: *Self, i: usize, value: T) void {
            self.data[i] = value;
        }

        pub fn swapRemove(self: *Self, i: usize) !T {
            if (i >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            const res = self.data[i];
            self.len -= 1;
            self.data[i] = self.data[self.len];
            return res;
        }

        pub fn swap(self: *Self, i: usize, j: usize) !void {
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

        pub fn append(self: *Self, value: T) !void {
            if (self.len == self.size) {
                try self._grow();
            }
            self.data[self.len] = value;
            self.len += 1;
        }

        pub fn insert(self: *Self, i: usize, value: T) !void {
            if (i > self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            if (self.len == self.size) {
                try self._grow();
            }
            var j = self.len;
            while (j > i) : (j -= 1) {
                self.data[j] = self.data[j - 1];
            }
            self.data[i] = value;
            self.len += 1;
        }

        pub fn pop(self: *Self, i: ?usize) !T {
            if (self.len == 0) return error.Empty;
            var k: usize = self.len - 1;
            if (i) |idx| {
                k = idx;
            }
            if (k >= self.len) {
                std.debug.print("Index out of bound\n", .{});
                return error.OutOfBound;
            }
            const res = self.data[k];
            for (k..self.len - 1) |j| {
                self.data[j] = self.data[j + 1];
            }
            self.len -= 1;
            return res;
        }

        pub fn find(self: *Self, value: T) usize {
            for (0..self.len) |i| {
                if (self._compare(self.data[i], value) == 0) {
                    return i;
                }
            }
            return self.len;
        }

        pub fn contains(self: *Self, value: T) bool {
            return self.find(value) != self.len;
        }

        pub fn count(self: *Self, value: T) usize {
            var res: usize = 0;
            for (0..self.len) |i| {
                if (self._compare(self.data[i], value) == 0) {
                    res += 1;
                }
            }
            return res;
        }

        pub fn removeVal(self: *Self, value: T) !T {
            const i = self.find(value);
            if (i == self.len) {
                std.debug.print("Value not Found\n", .{});
                return error.ValueNotFound;
            }
            return self.pop(i);
        }

        pub fn reverse(self: *Self) void {
            var lo: usize = 0;
            if (self.len < 2) return;
            var hi: usize = self.len - 1;
            while (lo < hi) {
                const temp = self.data[lo];
                self.data[lo] = self.data[hi];
                self.data[hi] = temp;
                lo += 1;
                hi -= 1;
            }
        }

        pub fn extend(self: *Self, other: *Self) !void {
            for (0..other.len) |i| {
                try self.append(other.data[i]);
            }
        }

        pub fn copy(self: *Self, other: *Self) !void {
            var replacement: Self = undefined;
            try replacement.init(other.allocator, other.data[0..other.len], other.len);
            self.allocator.free(self.data);
            self.* = replacement;
        }

        pub fn clear(self: *Self) void {
            self.len = 0;
        }

        pub fn shrinkToFit(self: *Self) !void {
            const new_size = if (self.len < 4) 4 else self.len;
            if (new_size == self.size) return;
            const new_data = try self.allocator.realloc(self.data, new_size);
            self.data = new_data;
            self.size = new_size;
        }

        pub fn sort(self: *Self) !void {
            if (self.len <= 1) return;
            const buf = try self.allocator.alloc(T, self.len);
            defer self.allocator.free(buf);
            self._mergeSort(self.data, buf, 0, self.len - 1);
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
                    const node = try allocator.create(Node);
                    node.value = value;
                    node.next = null;
                    return node;
                }
            };

            allocator: std.mem.Allocator,
            head: ?*Node,
            tail: ?*Node,
            len: usize,

            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size_in: usize) !void {
                var size = size_in;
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
                    if (size > a.len) return error.OutOfBound;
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

            pub fn insert(self: *Self, index: usize, value: T) !void {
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

            pub fn insertHead(self: *Self, value: T) !void {
                try self.insert(0, value);
            }

            pub fn insertTail(self: *Self, value: T) !void {
                try self.insert(self.len, value);
            }

            pub fn delete(self: *Self, index: usize) !T {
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
                const value = node_to_free.value;
                if (index != 0) temp.?.next = node_to_free.next;
                self.allocator.destroy(node_to_free);
                self.len -= 1;
                if (self.len == 0) {
                    self.head = null;
                    self.tail = null;
                }
                return value;
            }

            pub fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            pub fn deleteTail(self: *Self) !T {
                return self.delete(self.len - 1);
            }

            pub fn reverse(self: *Self) void {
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

            pub fn peek(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                var current = self.head;
                for (0..index) |_| current = current.?.next;
                return current.?.value;
            }

            pub fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            pub fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            /// Calls callback(context, &value) for each node in list order.
            /// The callback must not delete or otherwise invalidate the current node.
            pub fn forEach(self: *Self, callback: anytype, context: anytype) void {
                var curr = self.head;
                while (curr) |node| {
                    callback(context, &node.value);
                    curr = node.next;
                }
            }

            pub fn free(self: *Self) void {
                var temp = self.head;
                while (temp) |t| {
                    const to_free = t;
                    temp = t.next;
                    self.allocator.destroy(to_free);
                }
                self.head = null;
                self.tail = null;
                self.len = 0;
            }
        },
        .D => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                prev: ?*Node,
                next: ?*Node,

                fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    const node = try allocator.create(Node);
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

            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size_in: usize) !void {
                var size = size_in;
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
                    if (size > a.len) return error.OutOfBound;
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

            pub fn insert(self: *Self, index: usize, value: T) !void {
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

            pub fn insertHead(self: *Self, value: T) !void {
                try self.insert(0, value);
            }

            pub fn insertTail(self: *Self, value: T) !void {
                try self.insert(self.len, value);
            }

            pub fn delete(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    std.debug.print("Index out of bound\n", .{});
                    return error.OutOfBound;
                }
                var temp = self.head;
                var node_to_free = temp.?;
                if (index == 0) {
                    self.head = node_to_free.next;
                    if (self.head) |head| {
                        head.prev = null;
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
                const value = node_to_free.value;
                self.len -= 1;
                self.allocator.destroy(node_to_free);
                return value;
            }

            pub fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            pub fn deleteTail(self: *Self) !T {
                return self.delete(self.len - 1);
            }

            pub fn reverse(self: *Self) void {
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

            pub fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            pub fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            pub fn free(self: *Self) void {
                var temp = self.head;
                while (temp) |t| {
                    const to_free = t;
                    temp = t.next;
                    self.allocator.destroy(to_free);
                }
                self.head = null;
                self.tail = null;
                self.len = 0;
            }
        },
        .SC => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                next: ?*Node,

                fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    const node = try allocator.create(Node);
                    node.value = value;
                    node.next = null;
                    return node;
                }
            };

            allocator: std.mem.Allocator,
            head: ?*Node,
            tail: ?*Node,
            len: usize,

            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size_in: usize) !void {
                var size = size_in;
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
                    if (size > a.len) return error.OutOfBound;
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

            pub fn insert(self: *Self, index: usize, value: T) !void {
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
                    self.tail.?.next = new_node;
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

            pub fn insertHead(self: *Self, value: T) !void {
                try self.insert(0, value);
            }

            pub fn insertTail(self: *Self, value: T) !void {
                try self.insert(self.len, value);
            }

            pub fn delete(self: *Self, index: usize) !T {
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
                const value = node_to_free.value;
                self.len -= 1;
                self.allocator.destroy(node_to_free);
                return value;
            }

            pub fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            pub fn deleteTail(self: *Self) !T {
                return self.delete(self.len - 1);
            }

            pub fn reverse(self: *Self) void {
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

            pub fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            pub fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    std.debug.print("List is empty\n", .{});
                    return error.Empty;
                }
            }

            pub fn free(self: *Self) void {
                var temp = self.head;
                for (0..self.len) |_| {
                    const to_free = temp.?;
                    temp = temp.?.next;
                    self.allocator.destroy(to_free);
                }
                self.head = null;
                self.tail = null;
                self.len = 0;
            }
        },
        .DC => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                prev: ?*Node,
                next: ?*Node,

                fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    const node = try allocator.create(Node);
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

            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size_in: usize) !void {
                var size = size_in;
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
                    if (size > a.len) return error.OutOfBound;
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

            pub fn insert(self: *Self, index: usize, value: T) !void {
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

            pub fn insertHead(self: *Self, value: T) !void {
                try self.insert(0, value);
            }

            pub fn insertTail(self: *Self, value: T) !void {
                try self.insert(self.len, value);
            }

            pub fn delete(self: *Self, index: usize) !T {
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
                const value = node_to_free.value;
                self.len -= 1;
                self.allocator.destroy(node_to_free);
                return value;
            }

            pub fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            pub fn deleteTail(self: *Self) !T {
                return self.delete(self.len - 1);
            }

            pub fn reverse(self: *Self) void {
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

            pub fn peekHead(self: *Self) !T {
                if (self.head) |h| return h.value;
                std.debug.print("List is empty\n", .{});
                return error.Empty;
            }

            pub fn peekTail(self: *Self) !T {
                if (self.tail) |t| return t.value;
                std.debug.print("List is empty\n", .{});
                return error.Empty;
            }

            pub fn free(self: *Self) void {
                var temp = self.head;
                for (0..self.len) |_| {
                    const to_free = temp.?;
                    temp = temp.?.next;
                    self.allocator.destroy(to_free);
                }
                self.head = null;
                self.tail = null;
                self.len = 0;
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

            pub fn init(self: *Self) void {
                self.len = 0;
            }

            pub fn push(self: *Self, value: T) !void {
                if (self.len == n) {
                    std.debug.print("Stack is full\n", .{});
                    return error.Overflow;
                }
                self.list[self.len] = value;
                self.len += 1;
            }

            pub fn pop(self: *Self) !T {
                if (self.len == 0) {
                    std.debug.print("Stack is empty\n", .{});
                    return error.Underflow;
                }
                self.len -= 1;
                return self.list[self.len];
            }

            pub fn peek(self: *Self) !T {
                if (self.len == 0) {
                    std.debug.print("Stack is empty\n", .{});
                    return error.Empty;
                }
                return self.list[self.len - 1];
            }

            pub fn free(self: *Self) void {
                self.len = 0;
            }
        },
        .LL => struct {
            const Self = @This();

            list: LL(T, .S),

            pub fn init(self: *Self, allocator: std.mem.Allocator) !void {
                try self.list.init(allocator, null, 0);
            }

            pub fn push(self: *Self, value: T) !void {
                try self.list.insertHead(value);
            }

            pub fn pop(self: *Self) !T {
                return self.list.deleteHead();
            }

            pub fn peek(self: *Self) !T {
                if (self.list.len == 0) {
                    std.debug.print("Stack is empty\n", .{});
                    return error.Empty;
                }
                return self.list.peekHead();
            }

            pub fn free(self: *Self) void {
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
            len: usize,

            pub fn init(self: *Self) void {
                self.front = 0;
                self.rear = 0;
                self.len = 0;
            }

            pub fn enqueue(self: *Self, value: T) !void {
                if (self.len == n or n == 0) return error.Overflow;
                self.list[self.rear] = value;
                self.rear = (self.rear + 1) % n;
                self.len += 1;
            }

            pub fn dequeue(self: *Self) !T {
                if (self.len == 0) return error.Underflow;
                const value = self.list[self.front];
                self.front = (self.front + 1) % n;
                self.len -= 1;
                return value;
            }

            pub fn peek(self: *Self) !T {
                if (self.len == 0) return error.Empty;
                return self.list[self.front];
            }

            pub fn free(self: *Self) void {
                self.front = 0;
                self.rear = 0;
                self.len = 0;
            }
        },
        .LL => struct {
            const Self = @This();

            list: LL(T, .S),

            pub fn init(self: *Self, allocator: std.mem.Allocator) !void {
                try self.list.init(allocator, null, 0);
            }

            pub fn enqueue(self: *Self, value: T) !void {
                try self.list.insertTail(value);
            }

            pub fn dequeue(self: *Self) !T {
                return self.list.deleteHead();
            }

            pub fn peek(self: *Self) !T {
                if (self.list.len == 0) {
                    std.debug.print("Queue is empty\n", .{});
                    return error.Empty;
                }
                return self.list.peekHead();
            }

            pub fn free(self: *Self) void {
                self.list.free();
            }
        },
        .DE => struct {
            const Self = @This();

            list: LL(T, .D),

            pub fn init(self: *Self, allocator: std.mem.Allocator) !void {
                try self.list.init(allocator, null, 0);
            }

            pub fn enqueueFront(self: *Self, value: T) !void {
                try self.list.insertHead(value);
            }
            pub fn enqueueRear(self: *Self, value: T) !void {
                try self.list.insertTail(value);
            }

            pub fn dequeueFront(self: *Self) !T {
                return self.list.deleteHead();
            }
            pub fn dequeueRear(self: *Self) !T {
                return self.list.deleteTail();
            }

            pub fn peekFront(self: *Self) !T {
                if (self.list.len == 0) {
                    std.debug.print("Queue is empty\n", .{});
                    return error.Empty;
                }
                return self.list.peekHead();
            }
            pub fn peekRear(self: *Self) !T {
                if (self.list.len == 0) {
                    std.debug.print("Queue is empty\n", .{});
                    return error.Empty;
                }
                return self.list.peekTail();
            }

            pub fn free(self: *Self) void {
                self.list.free();
            }
        },
    };
}

// Graph implementations share the same degree semantics as the C library.
pub fn Graph(comptime T: type, comptime directed: u1, comptime imp: enum { Matrix, List }, comptime cmp_func: ?fn (a: T, b: T) i8) type {
    return switch (imp) {
        .Matrix => struct {
            const Self = @This();

            const Row = Vector(usize, 2, null);
            const Matrix = Vector(Row, 2, null);
            const Nodes = Vector(T, 2, _compare);

            allocator: std.mem.Allocator,
            matrix: Matrix,
            nodes: Nodes,

            pub fn _compare(self: *Self, a: T, b: T) i8 {
                _ = self;
                if (cmp_func) |f| {
                    return f(a, b);
                } else {
                    return @intCast(@as(i16, @intFromBool(a > b)) - @as(i16, @intFromBool(a < b)));
                }
            }

            pub fn init(self: *Self, allocator: std.mem.Allocator, nodes: ?[]T, len: usize) !void {
                self.allocator = allocator;
                try self.nodes.init(allocator, nodes, len);
                try self.matrix.init(allocator, null, 0);
                errdefer self.free();
                for (0..len) |_| {
                    var row: Row = undefined;
                    const arr = try allocator.alloc(usize, len);
                    defer allocator.free(arr);
                    @memset(arr, USIZE_MAX);
                    try row.init(allocator, arr, len);
                    try self.matrix.append(row);
                }
            }

            pub fn free(self: *Self) void {
                for (0..self.matrix.len) |i| {
                    self.matrix.getAt(i).free();
                }
                self.matrix.free();
                self.nodes.free();
            }

            pub fn copyEmpty(self: *Self, out: *Self) !void {
                try out.init(self.allocator, self.nodes.data, self.numNodes());
            }

            pub fn nodeIndex(self: *Self, node: T) usize {
                return self.nodes.find(node);
            }

            pub fn numNodes(self: *Self) usize {
                return self.nodes.len;
            }

            pub fn numEdges(self: *Self) usize {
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

            pub fn edgeWeight(self: *Self, from: T, to: T) usize {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    return USIZE_MAX;
                }
                return self.matrix.getAt(from_idx).getAt(to_idx);
            }

            pub fn addEdge(self: *Self, from: T, to: T, weight: usize) void {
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

            pub fn removeEdge(self: *Self, from: T, to: T) void {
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

            pub fn addNode(self: *Self, node: T) !void {
                if (self.numNodes() != self.nodeIndex(node)) {
                    return;
                }
                try self.nodes.append(node);
                for (0..self.matrix.len) |i| {
                    try self.matrix.getAt(i).append(USIZE_MAX);
                }
                var row: Row = undefined;
                const arr = try self.allocator.alloc(usize, self.matrix.len + 1);
                defer self.allocator.free(arr);
                @memset(arr, USIZE_MAX);
                try row.init(self.allocator, arr, arr.len);
                try self.matrix.append(row);
            }

            pub fn removeNode(self: *Self, node: T) !void {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return;
                }
                self.matrix.getAt(idx).free();
                _ = try self.matrix.swapRemove(idx);
                _ = try self.nodes.swapRemove(idx);
                for (0..self.numNodes()) |i| {
                    _ = try self.matrix.getAt(i).swapRemove(idx);
                }
            }

            pub fn outDegree(self: *Self, node: T) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                var res: usize = 0;
                for (0..self.matrix.len) |i| {
                    if (self.matrix.getAt(idx).getAt(i) < USIZE_MAX) {
                        res += 1;
                    }
                }
                return res;
            }

            pub fn inDegree(self: *Self, node: T) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                var res: usize = 0;
                for (0..self.matrix.len) |i| {
                    if (self.matrix.getAt(i).getAt(idx) < USIZE_MAX) {
                        res += 1;
                    }
                }
                return res;
            }

            pub fn degree(self: *Self, node: T) usize {
                return self.outDegree(node) + (if (directed == 1) self.inDegree(node) else 0);
            }

            pub fn neighbor(self: *Self, node: T, i: usize) usize {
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

            pub fn print(self: *Self) void {
                std.debug.print("Matrix:\n", .{});
                std.debug.print("x ", .{});
                for (0..self.numNodes()) |i| {
                    std.debug.print("{} ", .{i + 1});
                }
                std.debug.print("\n", .{});
                for (0..self.numNodes()) |i| {
                    std.debug.print("{} ", .{i + 1});
                    for (0..self.numNodes()) |j| {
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
                    const edge = try allocator.create(GraphListEdge);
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

            pub fn _compare(self: *Self, a: T, b: T) i8 {
                _ = self;
                if (cmp_func) |f| {
                    return f(a, b);
                } else {
                    return @intCast(@as(i16, @intFromBool(a > b)) - @as(i16, @intFromBool(a < b)));
                }
            }

            pub fn init(self: *Self, allocator: std.mem.Allocator, nodes: ?[]T, len: usize) !void {
                self.allocator = allocator;
                try self.list.init(allocator, null, 0);
                try self.out_deg.init(allocator, null, 0);
                try self.in_deg.init(allocator, null, 0);
                try self.nodes.init(allocator, nodes, len);
                errdefer self.free();
                for (0..len) |_| {
                    var edges: Edges = undefined;
                    try edges.init(allocator, null, 0);
                    errdefer edges.free();
                    try self.list.append(edges);
                    try self.out_deg.append(0);
                    try self.in_deg.append(0);
                }
            }

            pub fn free(self: *Self) void {
                for (0..self.list.len) |i| {
                    while (self.list.getAt(i).len > 0) {
                        const to_free = self.list.getAt(i).pop(null) catch unreachable;
                        self.allocator.destroy(to_free);
                    }
                    self.list.getAt(i).free();
                }
                self.out_deg.free();
                self.in_deg.free();
                self.nodes.free();
                self.list.free();
            }

            pub fn copyEmpty(self: *Self, out: *Self) !void {
                try out.init(self.allocator, self.nodes.data, self.numNodes());
            }

            pub fn nodeIndex(self: *Self, node: T) usize {
                return self.nodes.find(node);
            }

            pub fn numNodes(self: *Self) usize {
                return self.nodes.len;
            }

            pub fn numEdges(self: *Self) usize {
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

            pub fn edgeWeight(self: *Self, from: T, to: T) usize {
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

            pub fn addEdge(self: *Self, from: T, to: T, weight: usize) !void {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    return;
                }
                for (0..self.list.getAt(from_idx).len) |edge_idx| {
                    const edge = self.list.getAt(from_idx).getAt(edge_idx);
                    if (self._compare(to, edge.dest) == 0) {
                        if (edge.weight > weight) {
                            edge.weight = weight;
                        }
                        break;
                    }
                } else {
                    const edge = try GraphListEdge.init(self.allocator, to, weight);
                    try self.list.getAt(from_idx).append(edge);
                    if (from_idx != to_idx) {
                        self.in_deg.setAt(to_idx, self.in_deg.getAt(to_idx) + 1);
                    }
                    self.out_deg.setAt(from_idx, self.out_deg.getAt(from_idx) + 1);
                }
                if (directed == 0) {
                    for (0..self.list.getAt(to_idx).len) |edge_idx| {
                        const edge = self.list.getAt(to_idx).getAt(edge_idx);
                        if (self._compare(from, edge.dest) == 0) {
                            if (edge.weight > weight) {
                                edge.weight = weight;
                            }
                            break;
                        }
                    } else {
                        const edge = try GraphListEdge.init(self.allocator, from, weight);
                        try self.list.getAt(to_idx).append(edge);
                        if (from_idx != to_idx) {
                            self.in_deg.setAt(from_idx, self.in_deg.getAt(from_idx) + 1);
                            self.out_deg.setAt(to_idx, self.out_deg.getAt(to_idx) + 1);
                        }
                    }
                }
            }

            pub fn removeEdge(self: *Self, from: T, to: T) void {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    return;
                }

                for (self.list.getAt(from_idx).data[0..self.list.getAt(from_idx).len], 0..) |edge, i| {
                    if (self._compare(to, edge.dest) == 0) {
                        _ = self.list.getAt(from_idx).pop(i) catch unreachable;
                        self.allocator.destroy(edge);
                        if (from_idx != to_idx) {
                            self.in_deg.setAt(to_idx, self.in_deg.getAt(to_idx) - 1);
                        }
                        self.out_deg.setAt(from_idx, self.out_deg.getAt(from_idx) - 1);
                        break;
                    }
                }
                if (directed == 0) {
                    for (self.list.getAt(to_idx).data[0..self.list.getAt(to_idx).len], 0..) |edge, i| {
                        if (self._compare(from, edge.dest) == 0) {
                            _ = self.list.getAt(to_idx).pop(i) catch unreachable;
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

            pub fn addNode(self: *Self, node: T) !void {
                if (self.numNodes() != self.nodeIndex(node)) {
                    return;
                }
                var edges: Edges = undefined;
                try edges.init(self.allocator, null, 0);
                try self.list.append(edges);
                try self.out_deg.append(0);
                try self.in_deg.append(0);
                try self.nodes.append(node);
            }

            pub fn removeNode(self: *Self, node: T) !void {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return;
                }
                for (0..self.numNodes()) |i| {
                    self.removeEdge(node, self.nodes.getAt(i));
                    self.removeEdge(self.nodes.getAt(i), node);
                }
                self.list.getAt(idx).free();
                _ = try self.list.swapRemove(idx);
                _ = try self.out_deg.swapRemove(idx);
                _ = try self.in_deg.swapRemove(idx);
                _ = try self.nodes.swapRemove(idx);
            }

            pub fn outDegree(self: *Self, node: T) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                return self.out_deg.getAt(idx);
            }

            pub fn inDegree(self: *Self, node: T) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                return self.in_deg.getAt(idx);
            }

            pub fn degree(self: *Self, node: T) usize {
                return self.outDegree(node) + (if (directed == 1) self.inDegree(node) else 0);
            }

            pub fn neighbor(self: *Self, node: T, i: usize) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes() or i >= self.list.getAt(idx).len) {
                    return self.numNodes();
                }
                return self.nodeIndex(self.list.getAt(idx).getAt(i).dest);
            }

            pub fn print(self: *Self) void {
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
