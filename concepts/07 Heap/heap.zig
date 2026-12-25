//! Min Max Heap

const std = @import("std");
const USIZE_MAX = ~@as(usize, 0);

// Utilities

/// Log level: 0 = off, 1 = FATAL, 2 = ERROR, 3 = WARN, 4 = INFO, 5 = DEBUG, 6 = TRACE.
/// Set to 6 for detailed logging. Adjust as needed.
const LOG_LEVEL = 0;

const log = struct {
    const CLR_RESET = "\x1b[0m";
    const CLR_RED = "\x1b[31m";
    const CLR_GREEN = "\x1b[32m";
    const CLR_YELLOW = "\x1b[33m";
    const CLR_BLUE = "\x1b[34m";
    const CLR_MAGENTA = "\x1b[35m";
    const CLR_CYAN = "\x1b[36m";

    fn fatal(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 1) std.debug.print("[" ++ CLR_MAGENTA ++ "FATAL" ++ CLR_RESET ++ "] " ++ CLR_MAGENTA ++ fmt ++ CLR_RESET ++ "\n", args);
    }

    fn err(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 2) std.debug.print("[" ++ CLR_RED ++ "ERROR" ++ CLR_RESET ++ "] " ++ CLR_RED ++ fmt ++ CLR_RESET ++ "\n", args);
    }

    fn warn(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 3) std.debug.print("[" ++ CLR_YELLOW ++ "WARN" ++ CLR_RESET ++ "] " ++ CLR_YELLOW ++ fmt ++ CLR_RESET ++ "\n", args);
    }

    fn info(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 4) std.debug.print("[" ++ CLR_GREEN ++ "INFO" ++ CLR_RESET ++ "] " ++ CLR_GREEN ++ fmt ++ CLR_RESET ++ "\n", args);
    }

    fn debug(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 5) std.debug.print("[" ++ CLR_BLUE ++ "DEBUG" ++ CLR_RESET ++ "] " ++ CLR_BLUE ++ fmt ++ CLR_RESET ++ "\n", args);
    }

    fn trace(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 6) std.debug.print("[" ++ CLR_CYAN ++ "TRACE" ++ CLR_RESET ++ "] " ++ CLR_CYAN ++ fmt ++ CLR_RESET ++ "\n", args);
    }
};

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
pub fn Vector(T: type, g_fac: ?f16, cmp_func: ?fn (a: T, b: T) i8) type {
    const VectorDefaultGrowthFactor: f64 = 2.0;
    const VectorDefaultOccupancy: f64 = 0.8;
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

        fn _compare(a: T, b: T) i8 {
            if (cmp_func) |f| {
                return f(a, b);
            } else {
                return @as(i8, @intFromBool(a > b)) - @as(i8, @intFromBool(a < b));
            }
        }

        fn _nextSize(self: *Self, len: usize, size: usize) usize {
            _ = self;

            const growth: f64 = g;
            const occupancy: f64 = VectorDefaultOccupancy;
            const empty: f64 = @floatFromInt(VectorDefaultEmpty);
            const max_size: f64 = @floatFromInt(USIZE_MAX);
            const len_f: f64 = @floatFromInt(len);

            var s = @max(size, 8);

            // Grow until at least one slot is free.
            while (len_f + occupancy >= @as(f64, @floatFromInt(s))) {
                const next_size = @as(f64, @floatFromInt(s)) * growth;
                if (next_size >= max_size) {
                    std.debug.print(
                        "Vector size capped at USIZE_MAX (len={})\n",
                        .{len},
                    );
                    return USIZE_MAX;
                }
                const n: usize = @intFromFloat(next_size);
                s = if (n > s) n else s + 1;
            }

            // Shrink while occupancy remains within the configured limit.
            while ((len_f / occupancy) * growth + empty <=
                @as(f64, @floatFromInt(s)))
            {
                const n: usize = @intFromFloat(
                    @as(f64, @floatFromInt(s)) / growth,
                );
                if (n < 8 or n >= s) break;
                if (n <= len or n - len <= VectorDefaultEmpty) break;
                s = n;
            }
            return s;
        }

        fn _adjust(self: *Self) !void {
            const new_size = self._nextSize(self.len, self.size);
            if (new_size != self.size) {
                const new_data = try self.allocator.realloc(self.data, new_size);
                self.data = new_data;
                self.size = new_size;
            }
        }

        pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
            if (comptime g_fac != null and !(g_fac.? >= 1.2)) {
                log.warn("Vector: growth factor {} invalid, using {}", .{ g_fac.?, VectorDefaultGrowthFactor });
            }
            if (arr) |a| {
                if (size > a.len) {
                    log.err("Vector: initial length {} exceeds input slice length {}", .{ size, a.len });
                    return error.OutOfBound;
                }
            }

            self.allocator = allocator;
            self.len = if (arr != null and size > 0) size else 0;
            self.size = self._nextSize(self.len, 0);
            self.data = allocator.alloc(T, self.size) catch |e| {
                log.err("Vector: allocation failed for buffer of {} elements", .{self.size});
                return e;
            };
            if (arr) |a| {
                for (0..self.len) |i| {
                    self.data[i] = a[i];
                }
            }
            log.debug("Vector: created len={} capacity={}", .{ self.len, self.size });
        }

        pub fn free(self: *Self) void {
            log.debug("Vector: freed len={} capacity={}", .{ self.len, self.size });
            self.allocator.free(self.data);
        }

        fn _merge(self: *Self, data: []T, buf: []T, lo: usize, mid: usize, hi: usize) void {
            _ = self;
            for (lo..(hi + 1)) |i| {
                buf[i] = data[i];
            }
            var i = lo;
            var j = mid + 1;
            var k = lo;
            while (i <= mid and j <= hi) {
                if (_compare(buf[i], buf[j]) <= 0) {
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

        /// lst[i] — indexed read.
        pub fn get(self: *Self, i: usize) !T {
            if (i >= self.len) {
                log.err("Vector: index out of bound (len={} index={})", .{ self.len, i });
                return error.OutOfBound;
            }
            return self.data[i];
        }

        /// lst[i] = val — indexed write.
        pub fn set(self: *Self, i: usize, value: T) !void {
            if (i >= self.len) {
                log.err("Vector: index out of bound (len={} index={})", .{ self.len, i });
                return error.OutOfBound;
            }
            self.data[i] = value;
            log.trace("Vector: set index={}", .{i});
        }

        /// lst[i] — unchecked O(1) read. Caller guarantees 0 <= i < len.
        /// Use Vector_get for bounds-checked access.
        pub fn getAt(self: *Self, i: usize) T {
            return self.data[i];
        }

        /// lst[i] = val — unchecked O(1) write. Caller guarantees in bounds.
        /// Use Vector_set for bounds-checked access.
        pub fn setAt(self: *Self, i: usize, value: T) void {
            self.data[i] = value;
        }

        pub fn getPtr(self: *Self, i: usize) *T {
            return &self.data[i];
        }

        /// lst.swap_remove(i) — O(1) removal by swapping with last.
        /// Does NOT preserve order.
        pub fn swapRemove(self: *Self, i: usize) !T {
            if (i >= self.len) {
                log.err("Vector: index out of bound (len={} index={})", .{ self.len, i });
                return error.OutOfBound;
            }
            const res = self.data[i];
            self.len -= 1;
            self.data[i] = self.data[self.len];
            self._adjust() catch {};
            log.trace("Vector: removed {}, len={}, last element moved={s}", .{ i, self.len, if (i != self.len) "yes" else "no" });
            return res;
        }

        /// lst.swap(i, j) — swap two elements in place. O(1).
        pub fn swap(self: *Self, i: usize, j: usize) !void {
            if (i >= self.len or j >= self.len) {
                log.err("Vector: index out of bound (len={} i={} j={})", .{ self.len, i, j });
                return error.OutOfBound;
            }
            if (i != j) {
                const temp = self.data[i];
                self.data[i] = self.data[j];
                self.data[j] = temp;
            }
        }

        /// lst.append(x) — add to end. O(1) amortized.
        pub fn append(self: *Self, value: T) !void {
            if (self.len == self.size) {
                try self._adjust();
            }
            self.data[self.len] = value;
            self.len += 1;
            log.trace("Vector: len={} size={}", .{ self.len, self.size });
        }

        /// lst.insert(i, x) — insert at index, shift right. O(n).
        pub fn insert(self: *Self, i: usize, value: T) !void {
            if (i > self.len) {
                log.err("Vector: index out of bound (len={} index={})", .{ self.len, i });
                return error.OutOfBound;
            }
            if (self.len == self.size) {
                try self._adjust();
            }
            var j = self.len;
            while (j > i) : (j -= 1) {
                self.data[j] = self.data[j - 1];
            }
            self.data[i] = value;
            self.len += 1;
            log.trace("Vector: inserted at {}, len={}", .{ i, self.len });
        }

        /// lst.pop(i) — remove at index, shift left. O(n).
        /// Pass len-1 for Python's default pop() behaviour.
        pub fn pop(self: *Self, i: ?usize) !T {
            if (self.len == 0) {
                log.err("Vector: index out of bound (len=0)", .{});
                return error.OutOfBound;
            }
            var k: usize = self.len - 1;
            if (i) |idx| {
                k = idx;
            }
            if (k >= self.len) {
                log.err("Vector: index out of bound (len={} index={})", .{ self.len, k });
                return error.OutOfBound;
            }
            const res = self.data[k];
            self.len -= 1;
            for (k..self.len) |j| {
                self.data[j] = self.data[j + 1];
            }
            self._adjust() catch {};
            log.trace("Vector: popped at {}, len={}", .{ k, self.len });
            return res;
        }

        /// lst.index(x) — first index where compare(item,x)==0, or len when absent.
        pub fn find(self: *Self, value: T) usize {
            for (0..self.len) |i| {
                if (_compare(self.data[i], value) == 0) {
                    log.trace("Vector: found at {}", .{i});
                    return i;
                }
            }
            log.trace("Vector: not found (len={})", .{self.len});
            return self.len;
        }

        ///  x in lst
        pub fn contains(self: *Self, value: T) bool {
            return self.find(value) != self.len;
        }

        /// lst.count(x)
        pub fn count(self: *Self, value: T) usize {
            var res: usize = 0;
            for (0..self.len) |i| {
                if (_compare(self.data[i], value) == 0) {
                    res += 1;
                }
            }
            return res;
        }

        /// lst.remove(x) — remove first match. O(n).
        pub fn removeVal(self: *Self, value: T) !T {
            const i = self.find(value);
            if (i == self.len) {
                log.err("Vector: value not found (len={})", .{self.len});
                return error.OutOfBound;
            }
            return self.pop(i);
        }

        /// lst.reverse() — in place. O(n).
        pub fn reverse(self: *Self) void {
            log.info("Vector: reverse len={}", .{self.len});
            if (self.len == 0) return;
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

        /// lst.extend(other) — append all items from other. O(n).
        pub fn extend(self: *Self, other: *Self) !void {
            for (0..other.len) |i| {
                try self.append(other.data[i]);
            }
            log.info("Vector: appended {} elements, len={}", .{ other.len, self.len });
        }

        /// lst.copy() — shallow copy.
        pub fn copy(self: *Self, other: *Self) !void {
            try other.init(self.allocator, self.data, self.len);
            log.info("Vector: copied len={}", .{self.len});
        }

        /// lst.clear() — reset length, keep allocation.
        pub fn clear(self: *Self) void {
            log.info("Vector: dropped {} elements", .{self.len});
            self.len = 0;
            self._adjust() catch {};
        }

        /// lst.sort() — stable merge sort using CMP_FUNC. O(n log n).
        pub fn sort(self: *Self) !void {
            if (self.len <= 1) return;
            log.info("Vector: sorting len={}", .{self.len});
            const buf = self.allocator.alloc(T, self.len) catch |e| {
                log.err("Vector: allocation failed", .{});
                return e;
            };
            self._mergeSort(self.data, buf, 0, self.len - 1);
            self.allocator.free(buf);
        }
    };
}

pub fn LL(T: type, imp: enum { S, D, SC, DC }) type {
    return switch (imp) {
        // Singly Linked List.
        .S => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                next: ?*Node,

                pub fn init(allocator: std.mem.Allocator, value: T) !*Node {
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

            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
                if (arr == null and size > 0) {
                    log.err("SLL: invalid argument (arr=null size={})", .{size});
                    return error.InvalidArgument;
                }
                if (arr) |values| {
                    if (size > values.len) {
                        log.err("SLL: initial length {} exceeds input slice length {}", .{ size, values.len });
                        return error.OutOfBound;
                    }
                }
                self.allocator = allocator;
                var head: ?*Node = null;
                var temp: ?*Node = null;
                var s = size;
                errdefer {
                    log.err("SLL: node allocation failed, freeing built nodes", .{});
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
                    s = 0;
                }
                self.head = head;
                self.tail = temp;
                self.len = s;
                log.trace("SLL: created size={}", .{s});
            }

            pub fn insert(self: *Self, index: usize, value: T) !void {
                if (index > self.len) {
                    log.err("SLL: index out of bound (len={} index={})", .{ self.len, index });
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
                log.trace("SLL: inserted at index={}, len={}", .{ index, self.len });
            }

            pub fn insertHead(self: *Self, value: T) !void {
                try self.insert(0, value);
            }

            pub fn insertTail(self: *Self, value: T) !void {
                try self.insert(self.len, value);
            }

            pub fn delete(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    log.err("SLL: index out of bound (len={} index={})", .{ self.len, index });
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
                    temp.?.next = node_to_free.next;
                    if (index == self.len - 1) {
                        self.tail = temp;
                    }
                }
                const res = node_to_free.value;
                self.allocator.destroy(node_to_free);
                self.len -= 1;
                if (self.len == 0) {
                    self.head = null;
                    self.tail = null;
                }
                log.trace("SLL: deleted index={}, len={}", .{ index, self.len });
                return res;
            }

            pub fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            pub fn deleteTail(self: *Self) !T {
                if (self.len == 0) {
                    log.err("SLL: cannot delete tail of an empty list", .{});
                    return error.OutOfBound;
                }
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
                log.trace("SLL: reversed len={}", .{self.len});
            }

            pub fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    log.err("SLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            pub fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    log.err("SLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// TODO: Check if this method is working and safe to use.
            pub fn forEach(self: *Self, callback: anytype, context: anytype) void {
                var curr = self.head;
                for (0..self.len) |i| {
                    const node = curr.?;
                    log.trace("SLL: visiting index {}", .{i});
                    if (!callback(node.value, i, context)) {
                        log.debug("SLL: callback stopped iteration at index {}", .{i});
                        break;
                    }
                    curr = node.next;
                }
            }

            pub fn free(self: *Self) void {
                log.trace("SLL: freed len={}", .{self.len});
                var temp = self.head;
                while (temp) |t| {
                    const to_free = t;
                    temp = t.next;
                    self.allocator.destroy(to_free);
                }
            }
        },
        // Doubly Linked List.
        .D => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                prev: ?*Node,
                next: ?*Node,

                pub fn init(allocator: std.mem.Allocator, value: T) !*Node {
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

            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
                if (arr == null and size > 0) {
                    log.err("DLL: invalid argument (arr=null size={})", .{size});
                    return error.InvalidArgument;
                }
                if (arr) |values| {
                    if (size > values.len) {
                        log.err("DLL: initial length {} exceeds input slice length {}", .{ size, values.len });
                        return error.OutOfBound;
                    }
                }
                self.allocator = allocator;
                var head: ?*Node = null;
                var temp: ?*Node = null;
                var s = size;
                errdefer {
                    log.err("DLL: node allocation failed, freeing built nodes", .{});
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
                    s = 0;
                }
                self.head = head;
                self.tail = temp;
                self.len = s;
                log.trace("DLL: created size={}", .{s});
            }

            pub fn insert(self: *Self, index: usize, value: T) !void {
                if (index > self.len) {
                    log.err("DLL: index out of bound (len={} index={})", .{ self.len, index });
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
                        log.trace("DLL: walking from head", .{});
                        var temp = self.head;
                        for (0..(index - 1)) |_| {
                            temp = temp.?.next;
                        }
                        new_node.prev = temp;
                        new_node.next = temp.?.next;
                        temp.?.next.?.prev = new_node;
                        temp.?.next = new_node;
                    } else {
                        log.trace("DLL: walking from tail", .{});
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
                log.trace("DLL: inserted at index={}, len={}", .{ index, self.len });
            }

            pub fn insertHead(self: *Self, value: T) !void {
                try self.insert(0, value);
            }

            pub fn insertTail(self: *Self, value: T) !void {
                try self.insert(self.len, value);
            }

            pub fn delete(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    log.err("DLL: index out of bound (len={} index={})", .{ self.len, index });
                    return error.OutOfBound;
                }
                var temp = self.head;
                var node_to_free = temp.?;
                if (index == 0) {
                    self.head = node_to_free.next;
                    if (self.head) |h| {
                        h.prev = null;
                    } else {
                        self.tail = null;
                    }
                } else if (index == self.len - 1) {
                    node_to_free = self.tail.?;
                    self.tail = node_to_free.prev;
                    self.tail.?.next = null;
                } else {
                    if (index <= self.len - index - 1) {
                        log.trace("DLL: walking from head", .{});
                        for (0..(index - 1)) |_| {
                            temp = temp.?.next;
                        }
                        node_to_free = temp.?.next.?;
                        temp.?.next = node_to_free.next;
                        temp.?.next.?.prev = temp;
                    } else {
                        log.trace("DLL: walking from tail", .{});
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
                const res = node_to_free.value;
                self.allocator.destroy(node_to_free);
                log.trace("DLL: deleted index={}, len={}", .{ index, self.len });
                return res;
            }

            pub fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            pub fn deleteTail(self: *Self) !T {
                if (self.len == 0) {
                    log.err("DLL: cannot delete tail of an empty list", .{});
                    return error.OutOfBound;
                }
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
                log.trace("DLL: reversed len={}", .{self.len});
            }

            pub fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    log.err("DLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            pub fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    log.err("DLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// callback(value, index, context) returns false to stop the iteration.
            pub fn forEach(self: *Self, callback: anytype, context: anytype) void {
                var curr = self.head;
                for (0..self.len) |i| {
                    const node = curr.?;
                    log.trace("DLL: visiting index {}", .{i});
                    if (!callback(node.value, i, context)) {
                        log.debug("DLL: callback stopped iteration at index {}", .{i});
                        break;
                    }
                    curr = node.next;
                }
            }

            pub fn free(self: *Self) void {
                log.trace("DLL: freed len={}", .{self.len});
                var temp = self.head;
                while (temp) |t| {
                    const to_free = t;
                    temp = t.next;
                    self.allocator.destroy(to_free);
                }
            }
        },
        // Singly Circular Linked List.
        .SC => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                next: ?*Node,

                pub fn init(allocator: std.mem.Allocator, value: T) !*Node {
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

            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
                if (arr == null and size > 0) {
                    log.err("SCLL: invalid argument (arr=null size={})", .{size});
                    return error.InvalidArgument;
                }
                if (arr) |values| {
                    if (size > values.len) {
                        log.err("SCLL: initial length {} exceeds input slice length {}", .{ size, values.len });
                        return error.OutOfBound;
                    }
                }
                self.allocator = allocator;
                var head: ?*Node = null;
                var temp: ?*Node = null;
                var s = size;
                errdefer {
                    log.err("SCLL: node allocation failed, freeing built nodes", .{});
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
                    s = 0;
                }
                self.head = head;
                self.tail = temp;
                self.len = s;
                if (self.tail) |t| {
                    t.next = self.head;
                    log.trace("SCLL: tail relinked to head", .{});
                }
                log.trace("SCLL: created size={}", .{s});
            }

            pub fn insert(self: *Self, index: usize, value: T) !void {
                if (index > self.len) {
                    log.err("SCLL: index out of bound (len={} index={})", .{ self.len, index });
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
                    log.trace("SCLL: tail relinked to head", .{});
                } else if (index == self.len) {
                    if (self.tail) |t| {
                        new_node.next = self.head;
                        t.next = new_node;
                        self.tail = new_node;
                        log.trace("SCLL: tail relinked to head", .{});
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
                log.trace("SCLL: inserted at index={}, len={}", .{ index, self.len });
            }

            pub fn insertHead(self: *Self, value: T) !void {
                try self.insert(0, value);
            }

            pub fn insertTail(self: *Self, value: T) !void {
                try self.insert(self.len, value);
            }

            pub fn delete(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    log.err("SCLL: index out of bound (len={} index={})", .{ self.len, index });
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
                    log.trace("SCLL: tail relinked to head", .{});
                } else {
                    for (0..(index - 1)) |_| {
                        temp = temp.?.next;
                    }
                    node_to_free = temp.?.next.?;
                    temp.?.next = node_to_free.next;
                    if (index == self.len - 1) {
                        self.tail = temp;
                    }
                    self.tail.?.next = self.head;
                    log.trace("SCLL: tail relinked to head", .{});
                }
                self.len -= 1;
                const res = node_to_free.value;
                self.allocator.destroy(node_to_free);
                log.trace("SCLL: deleted index={}, len={}", .{ index, self.len });
                return res;
            }

            pub fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            pub fn deleteTail(self: *Self) !T {
                if (self.len == 0) {
                    log.err("SCLL: cannot delete tail of an empty list", .{});
                    return error.OutOfBound;
                }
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
                log.trace("SCLL: reversed len={}", .{self.len});
            }

            pub fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    log.err("SCLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            pub fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    log.err("SCLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// callback(value, index, context) returns false to stop the iteration.
            pub fn forEach(self: *Self, callback: anytype, context: anytype) void {
                var curr = self.head;
                for (0..self.len) |i| {
                    const node = curr.?;
                    log.trace("SCLL: visiting index {}", .{i});
                    if (!callback(node.value, i, context)) {
                        log.debug("SCLL: callback stopped iteration at index {}", .{i});
                        break;
                    }
                    curr = node.next;
                }
            }

            pub fn free(self: *Self) void {
                log.trace("SCLL: freed len={}", .{self.len});
                var temp = self.head;
                for (0..self.len) |_| {
                    const to_free = temp.?;
                    temp = temp.?.next;
                    self.allocator.destroy(to_free);
                }
            }
        },
        // Doubly Circular Linked List.
        .DC => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                prev: ?*Node,
                next: ?*Node,

                pub fn init(allocator: std.mem.Allocator, value: T) !*Node {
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

            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
                if (arr == null and size > 0) {
                    log.err("DCLL: invalid argument (arr=null size={})", .{size});
                    return error.InvalidArgument;
                }
                if (arr) |values| {
                    if (size > values.len) {
                        log.err("DCLL: initial length {} exceeds input slice length {}", .{ size, values.len });
                        return error.OutOfBound;
                    }
                }
                self.allocator = allocator;
                var head: ?*Node = null;
                var temp: ?*Node = null;
                var s = size;
                errdefer {
                    log.err("DCLL: node allocation failed, freeing built nodes", .{});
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
                    s = 0;
                }
                self.head = head;
                self.tail = temp;
                self.len = s;
                if (self.head) |h| {
                    h.prev = self.tail;
                    self.tail.?.next = self.head;
                    log.trace("DCLL: tail relinked to head", .{});
                }
                log.trace("DCLL: created size={}", .{s});
            }

            pub fn insert(self: *Self, index: usize, value: T) !void {
                if (index > self.len) {
                    log.err("DCLL: index out of bound (len={} index={})", .{ self.len, index });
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
                    log.trace("DCLL: tail relinked to head", .{});
                } else if (index == self.len) {
                    new_node.prev = self.tail;
                    new_node.next = self.head;
                    self.head.?.prev = new_node;
                    self.tail.?.next = new_node;
                    self.tail = new_node;
                    log.trace("DCLL: tail relinked to head", .{});
                } else {
                    if (index - 1 <= self.len - index) {
                        log.trace("DCLL: walking from head", .{});
                        var temp = self.head;
                        for (0..(index - 1)) |_| {
                            temp = temp.?.next;
                        }
                        new_node.prev = temp;
                        new_node.next = temp.?.next;
                        temp.?.next.?.prev = new_node;
                        temp.?.next = new_node;
                    } else {
                        log.trace("DCLL: walking from tail", .{});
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
                log.trace("DCLL: inserted at index={}, len={}", .{ index, self.len });
            }

            pub fn insertHead(self: *Self, value: T) !void {
                try self.insert(0, value);
            }

            pub fn insertTail(self: *Self, value: T) !void {
                try self.insert(self.len, value);
            }

            pub fn delete(self: *Self, index: usize) !T {
                if (index >= self.len) {
                    log.err("DCLL: index out of bound (len={} index={})", .{ self.len, index });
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
                    log.trace("DCLL: tail relinked to head", .{});
                } else if (index == self.len - 1) {
                    node_to_free = self.tail.?;
                    self.tail = node_to_free.prev;
                    self.tail.?.next = self.head;
                    self.head.?.prev = self.tail;
                    log.trace("DCLL: tail relinked to head", .{});
                } else {
                    if (index <= self.len - index - 1) {
                        log.trace("DCLL: walking from head", .{});
                        for (0..(index - 1)) |_| {
                            temp = temp.?.next;
                        }
                        node_to_free = temp.?.next.?;
                        temp.?.next = node_to_free.next;
                        temp.?.next.?.prev = temp;
                    } else {
                        log.trace("DCLL: walking from tail", .{});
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
                const res = node_to_free.value;
                self.allocator.destroy(node_to_free);
                log.trace("DCLL: deleted index={}, len={}", .{ index, self.len });
                return res;
            }

            pub fn deleteHead(self: *Self) !T {
                return self.delete(0);
            }

            pub fn deleteTail(self: *Self) !T {
                if (self.len == 0) {
                    log.err("DCLL: cannot delete tail of an empty list", .{});
                    return error.OutOfBound;
                }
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
                log.trace("DCLL: reversed len={}", .{self.len});
            }

            pub fn peekHead(self: *Self) !T {
                if (self.len != 0) {
                    return self.head.?.value;
                } else {
                    log.err("DCLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            pub fn peekTail(self: *Self) !T {
                if (self.len != 0) {
                    return self.tail.?.value;
                } else {
                    log.err("DCLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// callback(value, index, context) returns false to stop the iteration.
            pub fn forEach(self: *Self, callback: anytype, context: anytype) void {
                var curr = self.head;
                for (0..self.len) |i| {
                    const node = curr.?;
                    log.trace("DCLL: visiting index {}", .{i});
                    if (!callback(node.value, i, context)) {
                        log.debug("DCLL: callback stopped iteration at index {}", .{i});
                        break;
                    }
                    curr = node.next;
                }
            }

            pub fn free(self: *Self) void {
                log.trace("DCLL: freed len={}", .{self.len});
                var temp = self.head;
                for (0..self.len) |_| {
                    const to_free = temp.?;
                    temp = temp.?.next;
                    self.allocator.destroy(to_free);
                }
            }
        },
    };
}

pub fn Stack(T: type, imp: enum { Array, LL }, n: usize) type {
    return switch (imp) {
        // Stack using array of size n.
        .Array => struct {
            const Self = @This();

            comptime {
                if (n == 0) @compileError("StackArray capacity n must be positive");
            }

            list: [n]T,
            len: usize,

            pub fn init(self: *Self) void {
                self.len = 0;
            }

            pub fn push(self: *Self, value: T) !void {
                if (self.len == n) {
                    log.err("StackArray: overflow, capacity={} full, value rejected", .{n});
                    return error.Overflow;
                }
                self.list[self.len] = value;
                self.len += 1;
                log.trace("StackArray: len={}/{}", .{ self.len, n });
            }

            pub fn pop(self: *Self) !T {
                if (self.len == 0) {
                    log.err("StackArray: underflow, container is empty", .{});
                    return error.Underflow;
                }
                self.len -= 1;
                log.trace("StackArray: len={}/{}", .{ self.len, n });
                return self.list[self.len];
            }

            pub fn peek(self: *Self) !T {
                if (self.len == 0) {
                    log.err("StackArray: empty, nothing to peek", .{});
                    return error.Empty;
                }
                return self.list[self.len - 1];
            }

            pub fn free(self: *Self) void {
                self.len = 0;
            }
        },
        // Stack using Singly Linked List.
        .LL => struct {
            const Self = @This();

            list: LL(T, .S),

            pub fn init(self: *Self, allocator: std.mem.Allocator) !void {
                try self.list.init(allocator, null, 0);
            }

            pub fn push(self: *Self, value: T) !void {
                log.trace("StackLL: delegating, len={}", .{self.list.len});
                try self.list.insertHead(value);
            }

            pub fn pop(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("StackLL: underflow, container is empty", .{});
                    return error.Underflow;
                }
                log.trace("StackLL: delegating, len={}", .{self.list.len});
                return self.list.deleteHead();
            }

            pub fn peek(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("StackLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
                log.trace("StackLL: delegating, len={}", .{self.list.len});
                return self.list.peekHead();
            }

            pub fn free(self: *Self) void {
                self.list.free();
            }
        },
    };
}

pub fn Queue(T: type, imp: enum { Array, LL, DE }, n: usize) type {
    return switch (imp) {
        // Queue using array of size n.
        .Array => struct {
            const Self = @This();

            comptime {
                if (n == 0) @compileError("QueueArray capacity n must be positive");
            }

            list: [n]T,
            front: usize,
            len: usize,

            /// physical index of logical position `off`, requires 0 <= off < 2N - front
            fn _at(self: *Self, off: usize) usize {
                const i = self.front + off;
                return if (i >= n) i - n else i;
            }

            pub fn init(self: *Self) void {
                self.front = 0;
                self.len = 0;
            }

            pub fn enqueueFront(self: *Self, value: T) !void {
                if (self.len == n) {
                    log.err("QueueArray: overflow, capacity={} full, value rejected", .{n});
                    return error.Overflow;
                }
                self.front = if (self.front == 0) n - 1 else self.front - 1;
                if (self.front == n - 1) log.debug("QueueArray: front wrapped to {}", .{self.front});
                self.list[self.front] = value;
                self.len += 1;
                log.trace("QueueArray: len={}/{}", .{ self.len, n });
            }

            pub fn enqueueRear(self: *Self, value: T) !void {
                if (self.len == n) {
                    log.err("QueueArray: overflow, capacity={} full, value rejected", .{n});
                    return error.Overflow;
                }
                self.list[self._at(self.len)] = value;
                self.len += 1;
                log.trace("QueueArray: len={}/{}", .{ self.len, n });
            }

            pub fn enqueue(self: *Self, value: T) !void {
                try self.enqueueRear(value);
            }

            pub fn dequeueFront(self: *Self) !T {
                if (self.len == 0) {
                    log.err("QueueArray: underflow, container is empty", .{});
                    return error.Underflow;
                }
                const res = self.list[self.front];
                self.front = if (self.front + 1 == (n)) 0 else self.front + 1;
                if (self.front == 0) log.debug("QueueArray: front wrapped to 0", .{});
                self.len -= 1;
                log.trace("QueueArray: len={}/{}", .{ self.len, n });
                return res;
            }

            pub fn dequeueRear(self: *Self) !T {
                if (self.len == 0) {
                    log.err("QueueArray: underflow, container is empty", .{});
                    return error.Underflow;
                }
                const res = self.list[self._at(self.len - 1)];
                self.len -= 1;
                log.trace("QueueArray: len={}/{}", .{ self.len, n });
                return res;
            }

            pub fn dequeue(self: *Self) !T {
                return self.dequeueFront();
            }

            pub fn peekFront(self: *Self) !T {
                if (self.len == 0) {
                    log.err("QueueArray: empty, nothing to peek", .{});
                    return error.Empty;
                }
                return self.list[self.front];
            }

            pub fn peekRear(self: *Self) !T {
                if (self.len == 0) {
                    log.err("QueueArray: empty, nothing to peek", .{});
                    return error.Empty;
                }
                return self.list[self._at(self.len - 1)];
            }

            pub fn peek(self: *Self) !T {
                return self.peekFront();
            }

            pub fn free(self: *Self) void {
                self.front = 0;
                self.len = 0;
            }
        },
        // Queue using Singly Linked List.
        .LL => struct {
            const Self = @This();

            list: LL(T, .S),

            pub fn init(self: *Self, allocator: std.mem.Allocator) !void {
                try self.list.init(allocator, null, 0);
            }

            /// Insert at head. O(1). Not the natural queue direction, but cheap on a singly list.
            pub fn enqueueFront(self: *Self, value: T) !void {
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                try self.list.insertHead(value);
            }

            pub fn enqueueRear(self: *Self, value: T) !void {
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                try self.list.insertTail(value);
            }

            pub fn enqueue(self: *Self, value: T) !void {
                try self.enqueueRear(value);
            }

            pub fn dequeueFront(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueLL: underflow, container is empty", .{});
                    return error.Underflow;
                }
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                return self.list.deleteHead();
            }

            /// NOT OPTIMAL: O(n) on a singly linked list. Use QueueDE if this is needed often.
            pub fn dequeueRear(self: *Self) !T {
                log.warn("QueueLL: dequeueRear is O(n) on a singly linked list, use QueueDE instead", .{});
                if (self.list.len == 0) {
                    log.err("QueueLL: underflow, container is empty", .{});
                    return error.Underflow;
                }
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                return self.list.deleteTail();
            }

            pub fn dequeue(self: *Self) !T {
                return self.dequeueFront();
            }

            pub fn peekFront(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                return self.list.peekHead();
            }

            pub fn peekRear(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                return self.list.peekTail();
            }

            pub fn peek(self: *Self) !T {
                return self.peekFront();
            }

            pub fn free(self: *Self) void {
                self.list.free();
            }
        },
        // Double-Ended queue using Doubly Linked List.
        .DE => struct {
            const Self = @This();

            list: LL(T, .D),

            pub fn init(self: *Self, allocator: std.mem.Allocator) !void {
                try self.list.init(allocator, null, 0);
            }

            pub fn enqueueFront(self: *Self, value: T) !void {
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                try self.list.insertHead(value);
            }

            pub fn enqueueRear(self: *Self, value: T) !void {
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                try self.list.insertTail(value);
            }

            pub fn enqueue(self: *Self, value: T) !void {
                try self.enqueueRear(value);
            }

            pub fn dequeueFront(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueDE: underflow, container is empty", .{});
                    return error.Underflow;
                }
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                return self.list.deleteHead();
            }

            pub fn dequeueRear(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueDE: underflow, container is empty", .{});
                    return error.Underflow;
                }
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                return self.list.deleteTail();
            }

            pub fn dequeue(self: *Self) !T {
                return self.dequeueFront();
            }

            pub fn peekFront(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueDE: empty, nothing to peek", .{});
                    return error.Empty;
                }
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                return self.list.peekHead();
            }

            pub fn peekRear(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueDE: empty, nothing to peek", .{});
                    return error.Empty;
                }
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                return self.list.peekTail();
            }

            pub fn peek(self: *Self) !T {
                return self.peekFront();
            }

            pub fn free(self: *Self) void {
                self.list.free();
            }
        },
    };
}

pub fn Heap(T: type, imp: u1, cmp_func: ?fn (a: T, b: T) i8) type {
    return struct {
        const Self = @This();

        allocator: std.mem.Allocator,
        arr: Vector(T, 2, cmp_func),

        fn _compare(a: T, b: T) i8 {
            if (cmp_func) |f| {
                return f(a, b);
            } else {
                return @as(i8, @intFromBool(a > b)) - @as(i8, @intFromBool(a < b));
            }
        }

        fn _higherPriority(a: T, b: T) bool {
            return if (imp == 1) _compare(a, b) > 0 else _compare(a, b) < 0;
        }

        fn _shiftUp(self: *Self, idx: usize) void {
            var i = idx;
            while (i > 0) {
                const parent = (i - 1) >> 1;
                if (_higherPriority(self.arr.getAt(i), self.arr.getAt(parent))) {
                    self.arr.swap(i, parent);
                    i = parent;
                } else {
                    break;
                }
            }
        }

        fn _shiftDown(self: *Self, idx: usize) void {
            var i = idx;
            const n = self.arr.len;
            while (true) {
                const left = (i << 1) + 1;
                const right = (i << 1) + 2;
                var best = i;

                if (left < n and _higherPriority(self.arr.getAt(left), self.arr.getAt(best))) {
                    best = left;
                }
                if (right < n and _higherPriority(self.arr.getAt(right), self.arr.getAt(best))) {
                    best = right;
                }
                if (best == i) {
                    break;
                }
                self.arr.swap(i, best);
                i = best;
            }
        }

        pub fn heapify(self: *Self) void {
            var i = (self.arr.len >> 1) - 1;
            while (i >= 0) : (i -= 1) {
                self._shiftDown(i);
            }
        }

        pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]T, size: usize) !void {
            try self.arr.init(allocator, arr, size);
            self.heapify();
        }

        pub fn free(self: *Self) void {
            self.arr.free();
        }

        pub fn clear(self: *Self) void {
            self.arr.clear();
        }

        pub fn push(self: *Self, value: T) !void {
            try self.arr.append(value);
            self._shiftUp(self.arr.len - 1);
        }

        pub fn pop(self: *Self) !T {
            if (self.arr.len == 0) {
                log.err("Heap: underflow, container is empty", .{});
                return error.Underflow;
            }
            const res = self.arr.getAt(0);
            self.arr.swapRemove(0);
            self._shiftDown(0);
            return res;
        }

        pub fn peek(self: *Self) !T {
            if (self.arr.len == 0) {
                log.err("Heap: empty, nothing to peek", .{});
                return error.Empty;
            }
            return self.arr.getAt(0);
        }

        pub fn replace(self: *Self, value: T) !T {
            if (self.arr.len == 0) {
                log.err("Heap: underflow, container is empty", .{});
                return error.OutOfBound;
            }
            const res = self.arr.getAt(0);
            self.arr.setAt(0, value);
            self._shiftDown(0);
            return res;
        }

        pub fn merge(self: *Self, other: *Self) !void {
            try self.arr.extend(other.arr);
            self.heapify();
        }

        pub fn find(self: *Self, value: T) usize {
            return self.arr.find(value);
        }

        pub fn get(self: *Self, idx: usize) !T {
            return self.arr.get(idx);
        }

        pub fn set(self: *Self, idx: usize, value: T) !void {
            try self.arr.set(idx, value);
            self._shiftUp(idx);
            self._shiftDown(idx);
        }

        pub fn removeAt(self: *Self, idx: usize) !T {
            const res = self.arr.swapRemove(idx);
            self._shiftUp(idx);
            self._shiftDown(idx);
            return res;
        }

        pub fn height(self: *Self) usize {
            var h: usize = 0;
            var n = self.arr.len;
            while (n > 0) {
                n >>= 1;
                h += 1;
            }
            return h;
        }

        pub fn toArray(self: *Self, arr: []T, size: *usize) void {
            size.* = self.arr.len;
            for (0..self.arr.len) |i| {
                arr[i] = self.arr.getAt(i);
            }
        }

        pub fn sort(arr: []T, size: usize) !void {
            const heap: *Self = undefined;
            try heap.init(arr, size);
            for (0..size) |i| {
                arr[i] = try heap.pop();
            }
            heap.free();
        }
    };
}

// Graph implementations share the same public contract; representation-specific
// traversal and storage invariants are tested separately below.
pub fn Graph(T: type, directed: u1, imp: enum { Matrix, List }, cmp_func: ?fn (a: T, b: T) i8) type {
    return switch (imp) {
        // Graph with adjacency matrix representation.
        // Storage:
        //     nodes  : Vector<T>
        //     matrix : Vector<Vector<usize>>
        // Cell value USIZE_MAX = no edge. addEdge keeps minimum weight.
        .Matrix => struct {
            const Self = @This();

            const Row = Vector(usize, 2, null);
            const Matrix = Vector(Row, 2, null);
            const Nodes = Vector(T, 2, _compare);

            allocator: std.mem.Allocator,
            matrix: Matrix,
            nodes: Nodes,

            pub fn isDirected(self: *Self) bool {
                _ = self;
                return directed == 1;
            }

            fn _compare(a: T, b: T) i8 {
                if (cmp_func) |f| {
                    return f(a, b);
                } else {
                    return @as(i8, @intFromBool(a > b)) - @as(i8, @intFromBool(a < b));
                }
            }

            pub fn init(self: *Self, allocator: std.mem.Allocator, nodes: ?[]T, len: usize) !void {
                if (nodes == null and len > 0) {
                    log.err("GraphMatrix: invalid argument (nodes=null len={})", .{len});
                    return error.InvalidArgument;
                }
                if (nodes) |a| {
                    if (len > a.len) {
                        log.err("GraphMatrix: requested node count {} exceeds input slice length {}", .{ len, a.len });
                        return error.OutOfBound;
                    }
                }
                if (nodes) |a| {
                    for (0..len) |i| {
                        for (0..i) |j| {
                            if (_compare(a[i], a[j]) == 0) {
                                log.err("GraphMatrix: duplicate node at positions {} and {}", .{ j, i });
                                return error.InvalidArgument;
                            }
                        }
                    }
                }
                self.allocator = allocator;
                try self.nodes.init(allocator, nodes, len);
                errdefer self.nodes.free();
                try self.matrix.init(allocator, null, 0);
                errdefer {
                    log.debug("GraphMatrix: rolled back after {} rows", .{self.matrix.len});
                    for (0..self.matrix.len) |i| {
                        self.matrix.getPtr(i).free();
                    }
                    self.matrix.free();
                }
                // const arr: [len]usize = @splat(USIZE_MAX);
                const arr = try allocator.alloc(usize, len);
                defer allocator.free(arr);
                @memset(arr, USIZE_MAX);
                for (0..len) |_| {
                    var row: Row = undefined;
                    try row.init(allocator, arr, len);
                    errdefer row.free();
                    try self.matrix.append(row);
                }
                log.trace("GraphMatrix: created nodes={}", .{len});
            }

            pub fn free(self: *Self) void {
                log.trace("GraphMatrix: freed nodes={}", .{self.matrix.len});
                for (0..self.matrix.len) |i| {
                    self.matrix.getPtr(i).free();
                }
                self.matrix.free();
                self.nodes.free();
            }

            /// Deep-copy node set into a fresh graph with no edges.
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
                        if (self.matrix.getPtr(i).getAt(j) < USIZE_MAX) {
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
                const w = self.matrix.getPtr(from_idx).getAt(to_idx);
                log.trace("GraphMatrix: {}->{} weight={}", .{ from_idx, to_idx, w });
                return w;
            }

            pub fn addEdge(self: *Self, from: T, to: T, weight: usize) !void {
                if (weight == USIZE_MAX) {
                    log.err("GraphMatrix: weight USIZE_MAX is reserved for 'no edge'", .{});
                    return error.InvalidArgument;
                }
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    log.err("GraphMatrix: node not in graph (from_idx={} to_idx={})", .{ from_idx, to_idx });
                    return error.InvalidArgument;
                }
                var old = self.matrix.getPtr(from_idx).getAt(to_idx);
                if (old > weight) {
                    self.matrix.getPtr(from_idx).setAt(to_idx, weight);
                }
                log.debug("GraphMatrix: {}->{} {s}, weight={}", .{
                    from_idx,
                    to_idx,
                    if (old == USIZE_MAX) "added" else if (weight < old) "lowered" else "kept",
                    weight,
                });
                if (directed == 0) {
                    old = self.matrix.getPtr(to_idx).getAt(from_idx);
                    if (old > weight) {
                        self.matrix.getPtr(to_idx).setAt(from_idx, weight);
                    }
                    log.debug("GraphMatrix: {}->{} {s}, weight={}", .{
                        to_idx,
                        from_idx,
                        if (old == USIZE_MAX) "added" else if (weight < old) "lowered" else "kept",
                        weight,
                    });
                }
            }

            pub fn removeEdge(self: *Self, from: T, to: T) !void {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    log.err("GraphMatrix: node not in graph (from_idx={} to_idx={})", .{ from_idx, to_idx });
                    return error.InvalidArgument;
                }
                if (self.matrix.getPtr(from_idx).getAt(to_idx) == USIZE_MAX) {
                    log.warn("GraphMatrix: edge {}->{} not present, nothing removed", .{ from_idx, to_idx });
                    return;
                }
                self.matrix.getPtr(from_idx).setAt(to_idx, USIZE_MAX);
                log.debug("GraphMatrix: removed {}->{}", .{ from_idx, to_idx });
                if (directed == 0 and from_idx != to_idx) {
                    self.matrix.getPtr(to_idx).setAt(from_idx, USIZE_MAX);
                    log.debug("GraphMatrix: removed {}->{}", .{ to_idx, from_idx });
                }
            }

            pub fn addNode(self: *Self, node: T) !void {
                if (self.nodeIndex(node) != self.numNodes()) {
                    log.warn("GraphMatrix: node already present, nothing added", .{});
                    return;
                }
                const n = self.numNodes();
                var columns_added: usize = 0;
                try self.nodes.append(node);
                errdefer {
                    log.debug("GraphMatrix: rolled back node", .{});
                    _ = self.nodes.pop(null) catch unreachable;
                }
                errdefer {
                    log.debug("GraphMatrix: rolled back {} columns", .{columns_added});
                    for (0..columns_added) |i| {
                        _ = self.matrix.getPtr(i).pop(null) catch unreachable;
                    }
                }
                for (0..n) |i| {
                    try self.matrix.getPtr(i).append(USIZE_MAX);
                    columns_added += 1;
                }
                var new_row: Row = undefined;
                try new_row.init(self.allocator, null, 0);
                errdefer new_row.free();
                for (0..n + 1) |_| {
                    try new_row.append(USIZE_MAX);
                }
                try self.matrix.append(new_row);
                log.debug("GraphMatrix: added index={}, nodes={}", .{ n, n + 1 });
            }

            pub fn removeNode(self: *Self, node: T) !void {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    log.warn("GraphMatrix: node not present, nothing removed", .{});
                    return;
                }
                var removed_row = try self.matrix.swapRemove(idx);
                defer removed_row.free();
                _ = try self.nodes.swapRemove(idx);
                for (0..self.numNodes()) |i| {
                    _ = try self.matrix.getPtr(i).swapRemove(idx);
                }
                log.debug("GraphMatrix: removed index={}, nodes={}", .{ idx, self.numNodes() });
            }

            pub fn outDegree(self: *Self, node: T) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                var res: usize = 0;
                for (0..self.matrix.len) |i| {
                    if (self.matrix.getPtr(idx).getAt(i) < USIZE_MAX) {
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
                    if (self.matrix.getPtr(i).getAt(idx) < USIZE_MAX) {
                        res += 1;
                    }
                }
                return res;
            }

            pub fn degree(self: *Self, node: T) usize {
                return self.outDegree(node) + (if (directed == 0) 0 else self.inDegree(node));
            }

            pub fn neighbor(self: *Self, node: T, i: usize) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return self.numNodes();
                }
                var k: usize = 0;
                for (0..self.numNodes()) |j| {
                    if (self.matrix.getPtr(idx).getAt(j) < USIZE_MAX) {
                        if (k == i) {
                            return j;
                        }
                        k += 1;
                    }
                }
                log.trace("GraphMatrix: no neighbor at position {}", .{i});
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
                        std.debug.print("{any} ", .{self.matrix.getPtr(i).getAt(j)});
                    }
                    std.debug.print("\n", .{});
                }
            }
        },
        // Graph with adjacency list representation.
        // Storage:
        //     nodes   : Vector<T>
        //     list    : Vector<Vector<*GraphListEdge>>
        //     out_deg : Vector<usize>
        //     in_deg  : Vector<usize>
        // Single edge per (from, to); addEdge keeps minimum weight.
        .List => struct {
            const Self = @This();

            const GraphListEdge = struct {
                dest: T,
                weight: usize,

                pub fn init(allocator: std.mem.Allocator, dest: T, weight: usize) !*GraphListEdge {
                    const edge = try allocator.create(GraphListEdge);
                    edge.dest = dest;
                    edge.weight = weight;
                    return edge;
                }
            };

            const Edges = Vector(*GraphListEdge, 2, null);
            const List = Vector(Edges, 2, null);
            const Deg = Vector(usize, 2, null);
            const Nodes = Vector(T, 2, _compare);

            allocator: std.mem.Allocator,
            list: List,
            out_deg: Deg,
            in_deg: Deg,
            nodes: Nodes,

            pub fn isDirected(self: *Self) bool {
                _ = self;
                return directed == 1;
            }

            fn _compare(a: T, b: T) i8 {
                if (cmp_func) |f| {
                    return f(a, b);
                } else {
                    return @as(i8, @intFromBool(a > b)) - @as(i8, @intFromBool(a < b));
                }
            }

            /// Index of the edge to dest in list, or list.len if not present.
            fn _edgeIndex(self: *Self, list: *Edges, dest: T) usize {
                _ = self;
                for (0..list.len) |i| {
                    if (_compare(list.getAt(i).dest, dest) == 0) {
                        return i;
                    }
                }
                return list.len;
            }

            /// All internal vectors must stay the same length as nodes.
            fn _validate(self: *Self) !void {
                const n = self.nodes.len;
                if (self.list.len != n or self.out_deg.len != n or self.in_deg.len != n) {
                    log.fatal("GraphList: graph corrupted: nodes={} list={} out_deg={} in_deg={}", .{ n, self.list.len, self.out_deg.len, self.in_deg.len });
                    return error.InvalidArgument;
                }
            }

            fn _freeArcList(self: *Self, list: *Edges) void {
                for (0..list.len) |i| {
                    self.allocator.destroy(list.getAt(i));
                }
                list.free();
            }

            fn _rollbackNodeAppend(self: *Self, old_n: usize) void {
                while (self.list.len > old_n) {
                    var list = self.list.pop(null) catch break;
                    self._freeArcList(&list);
                }
                while (self.in_deg.len > old_n) {
                    _ = self.in_deg.pop(null) catch break;
                }
                while (self.out_deg.len > old_n) {
                    _ = self.out_deg.pop(null) catch break;
                }
                while (self.nodes.len > old_n) {
                    _ = self.nodes.pop(null) catch break;
                }
            }

            fn _appendArc(self: *Self, from_idx: usize, to_idx: usize, dest: T, weight: usize) !void {
                try self._validate();
                const n = self.numNodes();
                if (from_idx >= n or to_idx >= n) {
                    log.err("GraphList: arc index out of range (from={} to={} nodes={})", .{ from_idx, to_idx, n });
                    return error.InvalidArgument;
                }
                const list = self.list.getPtr(from_idx);
                const edge_idx = self._edgeIndex(list, dest);
                if (edge_idx < list.len) {
                    const existing = list.getAt(edge_idx);
                    log.debug("GraphList: {}->{} {s}, weight {} -> {}", .{
                        from_idx,
                        to_idx,
                        if (weight < existing.weight) "lowered" else "kept",
                        existing.weight,
                        weight,
                    });
                    if (weight < existing.weight) {
                        existing.weight = weight;
                    }
                    return;
                }
                const edge = try GraphListEdge.init(self.allocator, dest, weight);
                errdefer self.allocator.destroy(edge);
                try list.append(edge);
                self.out_deg.setAt(from_idx, self.out_deg.getAt(from_idx) + 1);
                self.in_deg.setAt(to_idx, self.in_deg.getAt(to_idx) + 1);
                log.debug("GraphList: added {}->{} weight={} out_deg={} in_deg={}", .{
                    from_idx,
                    to_idx,
                    weight,
                    self.out_deg.getAt(from_idx),
                    self.in_deg.getAt(to_idx),
                });
            }

            fn _removeArc(self: *Self, from_idx: usize, to_idx: usize) !void {
                try self._validate();
                const n = self.numNodes();
                if (from_idx >= n or to_idx >= n) {
                    log.err("GraphList: arc index out of range (from={} to={} nodes={})", .{ from_idx, to_idx, n });
                    return error.InvalidArgument;
                }
                const list = self.list.getPtr(from_idx);
                const edge_idx = self._edgeIndex(list, self.nodes.getAt(to_idx));
                if (edge_idx == list.len) {
                    log.trace("GraphList: arc {}->{} not present", .{ from_idx, to_idx });
                    return;
                }
                const out_degree = self.out_deg.getAt(from_idx);
                const in_degree = self.in_deg.getAt(to_idx);
                if (out_degree == 0 or in_degree == 0) {
                    log.fatal("GraphList: graph corrupted: arc {}->{} exists but out_deg={} in_deg={}", .{ from_idx, to_idx, out_degree, in_degree });
                    return error.InvalidArgument;
                }
                const removed = try list.pop(edge_idx);
                self.allocator.destroy(removed);
                self.out_deg.setAt(from_idx, out_degree - 1);
                self.in_deg.setAt(to_idx, in_degree - 1);
                log.debug("GraphList: removed {}->{} out_deg={} in_deg={}", .{ from_idx, to_idx, out_degree - 1, in_degree - 1 });
            }

            pub fn init(self: *Self, allocator: std.mem.Allocator, nodes: ?[]T, len: usize) !void {
                if (nodes == null and len > 0) {
                    log.err("GraphList: invalid argument (nodes=null len={})", .{len});
                    return error.InvalidArgument;
                }
                if (nodes) |a| {
                    if (len > a.len) {
                        log.err("GraphList: requested node count {} exceeds input slice length {}", .{ len, a.len });
                        return error.OutOfBound;
                    }
                }
                if (nodes) |a| {
                    for (0..len) |i| {
                        for (0..i) |j| {
                            if (_compare(a[i], a[j]) == 0) {
                                log.err("GraphList: duplicate node at positions {} and {}", .{ j, i });
                                return error.InvalidArgument;
                            }
                        }
                    }
                }
                self.allocator = allocator;
                const arr = try allocator.alloc(usize, len);
                defer allocator.free(arr);
                @memset(arr, 0);
                try self.list.init(allocator, null, 0);
                errdefer {
                    log.debug("GraphList: rolled back", .{});
                    for (0..self.list.len) |i| {
                        self._freeArcList(self.list.getPtr(i));
                    }
                    self.list.free();
                }
                try self.out_deg.init(allocator, arr, len);
                errdefer self.out_deg.free();
                try self.in_deg.init(allocator, arr, len);
                errdefer self.in_deg.free();
                try self.nodes.init(allocator, nodes, len);
                errdefer self.nodes.free();
                for (0..len) |_| {
                    var edges: Edges = undefined;
                    try edges.init(allocator, null, 0);
                    errdefer edges.free();
                    try self.list.append(edges);
                }
                log.trace("GraphList: created nodes={}", .{len});
            }

            pub fn free(self: *Self) void {
                log.trace("GraphList: freed nodes={}", .{self.list.len});
                for (0..self.list.len) |i| {
                    self._freeArcList(self.list.getPtr(i));
                }
                self.list.free();
                self.out_deg.free();
                self.in_deg.free();
                self.nodes.free();
            }

            /// Deep-copy node set into a fresh graph with no edges.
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
                    for (0..self.list.getPtr(i).len) |j| {
                        const edge = self.list.getPtr(i).getAt(j);
                        if (_compare(self.nodes.getAt(i), edge.dest) == 0) {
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
                for (0..self.list.getPtr(from_idx).len) |i| {
                    const edge = self.list.getPtr(from_idx).getAt(i);
                    if (_compare(to, edge.dest) == 0) {
                        log.trace("GraphList: {}->{} weight={}", .{ from_idx, to_idx, edge.weight });
                        return edge.weight;
                    }
                }
                return USIZE_MAX;
            }

            pub fn addEdge(self: *Self, from: T, to: T, weight: usize) !void {
                if (weight == USIZE_MAX) {
                    log.err("GraphList: weight USIZE_MAX is reserved for 'no edge'", .{});
                    return error.InvalidArgument;
                }
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    log.err("GraphList: node not in graph (from_idx={} to_idx={})", .{ from_idx, to_idx });
                    return error.InvalidArgument;
                }
                const old_weight = self.edgeWeight(from, to);
                try self._appendArc(from_idx, to_idx, to, weight);
                log.trace("GraphList: first arc {}->{} committed", .{ from_idx, to_idx });
                if (directed == 0 and from_idx != to_idx) {
                    self._appendArc(to_idx, from_idx, from, weight) catch |e| {
                        // Second arc failed: undo the first so the graph stays symmetric.
                        log.debug("GraphList: second arc failed, {s}", .{
                            if (old_weight == USIZE_MAX) "removing the new first arc" else "restoring the old first-arc weight",
                        });
                        if (old_weight == USIZE_MAX) {
                            // Arc was newly created: remove it (fixes edge, out_deg and in_deg).
                            self._removeArc(from_idx, to_idx) catch {};
                        } else {
                            // Arc already existed and only had its weight lowered: restore it.
                            const row = self.list.getPtr(from_idx);
                            const idx = self._edgeIndex(row, to);
                            if (idx < row.len) {
                                row.getAt(idx).weight = old_weight;
                            }
                        }
                        return e;
                    };
                }
            }

            pub fn removeEdge(self: *Self, from: T, to: T) !void {
                const from_idx = self.nodeIndex(from);
                const to_idx = self.nodeIndex(to);
                if (from_idx == self.numNodes() or to_idx == self.numNodes()) {
                    log.err("GraphList: node not in graph (from_idx={} to_idx={})", .{ from_idx, to_idx });
                    return error.InvalidArgument;
                }
                if (self.edgeWeight(from, to) == USIZE_MAX) {
                    log.warn("GraphList: edge {}->{} not present, nothing removed", .{ from_idx, to_idx });
                    return;
                }
                try self._removeArc(from_idx, to_idx);
                if (directed == 0 and from_idx != to_idx) {
                    try self._removeArc(to_idx, from_idx);
                }
            }

            pub fn addNode(self: *Self, node: T) !void {
                try self._validate();
                if (self.nodeIndex(node) != self.numNodes()) {
                    log.warn("GraphList: node already present, nothing added", .{});
                    return;
                }
                const n = self.numNodes();
                var edges: Edges = undefined;
                try edges.init(self.allocator, null, 0);
                errdefer edges.free();
                errdefer {
                    log.debug("GraphList: rolled back to {} nodes", .{n});
                    self._rollbackNodeAppend(n);
                }
                try self.nodes.append(node);
                try self.out_deg.append(0);
                try self.in_deg.append(0);
                try self.list.append(edges);
                log.debug("GraphList: added index={}, nodes={}", .{ n, n + 1 });
            }

            pub fn removeNode(self: *Self, node: T) !void {
                try self._validate();
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    log.warn("GraphList: node not present, nothing removed", .{});
                    return;
                }
                const n = self.numNodes();
                const outgoing = self.list.getPtr(idx);
                // Validate outgoing destinations before mutating the graph.
                for (0..outgoing.len) |i| {
                    if (self.nodeIndex(outgoing.getAt(i).dest) == n) {
                        log.fatal("GraphList: graph corrupted: arc from index {} points to a missing node", .{idx});
                        return error.InvalidArgument;
                    }
                }
                while (outgoing.len > 0) {
                    try self._removeArc(idx, self.nodeIndex(outgoing.getAt(0).dest));
                }
                // Remove incoming arcs; the outgoing pass already removed self-loops.
                for (0..n) |i| {
                    if (i == idx) {
                        continue;
                    }
                    try self._removeArc(i, idx);
                }
                // Detach the adjacency list before freeing its owned memory.
                var removed_list = try self.list.swapRemove(idx);
                defer self._freeArcList(&removed_list);
                _ = try self.out_deg.swapRemove(idx);
                _ = try self.in_deg.swapRemove(idx);
                _ = try self.nodes.swapRemove(idx);
                log.debug("GraphList: removed index={}, nodes={}", .{ idx, n - 1 });
                if (idx != n - 1) log.debug("GraphList: last node (index {}) moved into index {}", .{ n - 1, idx });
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
                return self.outDegree(node) + (if (directed == 0) 0 else self.inDegree(node));
            }

            pub fn neighbor(self: *Self, node: T, i: usize) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes() or i >= self.list.getPtr(idx).len) {
                    log.trace("GraphList: no neighbor at position {}", .{i});
                    return self.numNodes();
                }
                return self.nodeIndex(self.list.getPtr(idx).getAt(i).dest);
            }

            pub fn print(self: *Self) void {
                std.debug.print("Edges:\n", .{});
                for (0..self.numNodes()) |i| {
                    for (0..self.list.getPtr(i).len) |j| {
                        const edge = self.list.getPtr(i).getAt(j);
                        std.debug.print("From: {}, To:{}, Weight:{}.\n", .{ i, self.nodeIndex(edge.dest), edge.weight });
                    }
                }
            }
        },
    };
}

// Functions
