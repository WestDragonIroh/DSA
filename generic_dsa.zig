//! Generic Template

const std = @import("std");
const USIZE_MAX = ~@as(usize, 0);

// Utilities

/// Log level: 0 = off, 1 = FATAL, 2 = ERROR, 3 = WARN, 4 = INFO, 5 = DEBUG, 6 = TRACE.
/// Set to 6 for detailed logging. Adjust as needed.
const LOG_LEVEL = 0;

/// Compile-time-levelled colored logging helpers used by the data structures.
const log = struct {
    const CLR_RESET = "\x1b[0m";
    const CLR_RED = "\x1b[31m";
    const CLR_GREEN = "\x1b[32m";
    const CLR_YELLOW = "\x1b[33m";
    const CLR_BLUE = "\x1b[34m";
    const CLR_MAGENTA = "\x1b[35m";
    const CLR_CYAN = "\x1b[36m";

    /// Logs an unrecoverable invariant or state failure when FATAL logging is enabled.
    fn fatal(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 1) std.debug.print("[" ++ CLR_MAGENTA ++ "FATAL" ++ CLR_RESET ++ "] " ++ CLR_MAGENTA ++ fmt ++ CLR_RESET ++ "\n", args);
    }

    /// Logs an operation failure when ERROR logging is enabled.
    fn err(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 2) std.debug.print("[" ++ CLR_RED ++ "ERROR" ++ CLR_RESET ++ "] " ++ CLR_RED ++ fmt ++ CLR_RESET ++ "\n", args);
    }

    /// Logs a potentially inefficient or suspicious condition when WARN logging is enabled.
    fn warn(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 3) std.debug.print("[" ++ CLR_YELLOW ++ "WARN" ++ CLR_RESET ++ "] " ++ CLR_YELLOW ++ fmt ++ CLR_RESET ++ "\n", args);
    }

    /// Logs a high-level lifecycle or operation event when INFO logging is enabled.
    fn info(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 4) std.debug.print("[" ++ CLR_GREEN ++ "INFO" ++ CLR_RESET ++ "] " ++ CLR_GREEN ++ fmt ++ CLR_RESET ++ "\n", args);
    }

    /// Logs diagnostic state useful while debugging when DEBUG logging is enabled.
    fn debug(comptime fmt: []const u8, args: anytype) void {
        if (LOG_LEVEL >= 5) std.debug.print("[" ++ CLR_BLUE ++ "DEBUG" ++ CLR_RESET ++ "] " ++ CLR_BLUE ++ fmt ++ CLR_RESET ++ "\n", args);
    }

    /// Logs detailed operation flow when TRACE logging is enabled.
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
///
/// Time: indexed access O(1); append O(1) amortized; indexed insert/remove O(n);.
/// search/count O(n); reverse O(n); sort O(n log n).
/// Space: O(1) auxiliary for in-place operations, O(n) for sorting; O(c) for the
/// backing allocation, where c is the allocated capacity.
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

        /// Applies the configured comparator, or the default numeric ordering when none is supplied.
        fn _compare(a: T, b: T) i8 {
            if (cmp_func) |f| {
                return f(a, b);
            } else {
                return @as(i8, @intFromBool(a > b)) - @as(i8, @intFromBool(a < b));
            }
        }

        /// Computes a capacity that satisfies the growth and occupancy policies for `len`.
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

        /// Reallocates the backing buffer when the current length requires a capacity change.
        fn _adjust(self: *Self) !void {
            const new_size = self._nextSize(self.len, self.size);
            if (new_size != self.size) {
                log.debug("Vector: capacity {} -> {} (len={})", .{ self.size, new_size, self.len });
                const new_data = try self.allocator.realloc(self.data, new_size);
                self.data = new_data;
                self.size = new_size;
            }
        }

        /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
        /// validation errors.
        /// Time: O(n) to copy the input.
        /// Space: O(c) for the allocated capacity c.
        pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]const T, size: usize) !void {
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

        /// Releases resources owned by this structure. Do not use the structure again until it is
        /// initialized.
        /// Time: O(1) to release the backing allocation.
        /// Space: O(1) auxiliary.
        pub fn free(self: *Self) void {
            log.debug("Vector: freed len={} capacity={}", .{ self.len, self.size });
            self.allocator.free(self.data);
        }

        /// Merges two adjacent sorted ranges `[lo, mid]` and `[mid + 1, hi]` using `buf`.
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

        /// Recursively sorts the inclusive range `[lo, hi]` using merge sort.
        fn _mergeSort(self: *Self, data: []T, buf: []T, lo: usize, hi: usize) void {
            if (lo >= hi) return;
            const mid = lo + (hi - lo) / 2;
            self._mergeSort(data, buf, lo, mid);
            self._mergeSort(data, buf, mid + 1, hi);
            self._merge(data, buf, lo, mid, hi);
        }

        /// lst[i] — indexed read.
        /// Time: O(1).
        /// Space: O(1).
        pub fn get(self: *Self, i: usize) !T {
            if (i >= self.len) {
                log.err("Vector: index out of bound (len={} index={})", .{ self.len, i });
                return error.OutOfBound;
            }
            return self.data[i];
        }

        /// lst[i] = val — indexed write.
        /// Time: O(1).
        /// Space: O(1).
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
        /// Time: O(1).
        /// Space: O(1).
        pub fn getAt(self: *Self, i: usize) T {
            log.trace("getAt: called", .{});
            return self.data[i];
        }

        /// lst[i] = val — unchecked O(1) write. Caller guarantees in bounds.
        /// Use Vector_set for bounds-checked access.
        /// Time: O(1).
        /// Space: O(1).
        pub fn setAt(self: *Self, i: usize, value: T) void {
            log.trace("setAt: called", .{});
            self.data[i] = value;
        }

        /// Returns a pointer to the element at `i`. The caller must ensure the index is valid and avoid
        /// retaining the pointer across reallocations.
        /// Time: O(1).
        /// Space: O(1).
        pub fn getPtr(self: *Self, i: usize) *T {
            log.trace("getPtr: called", .{});
            return &self.data[i];
        }

        /// lst.swap_remove(i) — O(1) removal by swapping with last.
        /// Does NOT preserve order.
        /// Time: O(1) amortized (capacity adjustment may reallocate).
        /// Space: O(1) auxiliary.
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
        /// Time: O(1).
        /// Space: O(1).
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
        /// Time: O(1) amortized, O(n) when growth reallocates.
        /// Space: O(1) amortized, O(n) during reallocation.
        pub fn append(self: *Self, value: T) !void {
            if (self.len == self.size) {
                try self._adjust();
            }
            self.data[self.len] = value;
            self.len += 1;
            log.trace("Vector: len={} size={}", .{ self.len, self.size });
        }

        /// lst.insert(i, x) — insert at index, shift right. O(n).
        /// Time: O(n) due to shifting.
        /// Space: O(1) auxiliary, excluding occasional reallocation.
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
        /// Time: O(n) due to shifting.
        /// Space: O(1) auxiliary.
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
        /// Time: O(n).
        /// Space: O(1).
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
        /// Time: O(n).
        /// Space: O(1).
        pub fn contains(self: *Self, value: T) bool {
            log.trace("contains: called", .{});
            return self.find(value) != self.len;
        }

        /// lst.count(x)
        /// Time: O(n).
        /// Space: O(1).
        pub fn count(self: *Self, value: T) usize {
            log.trace("count: called", .{});
            var res: usize = 0;
            for (0..self.len) |i| {
                if (_compare(self.data[i], value) == 0) {
                    res += 1;
                }
            }
            return res;
        }

        /// lst.remove(x) — remove first match. O(n).
        /// Time: O(n).
        /// Space: O(1) auxiliary.
        pub fn removeVal(self: *Self, value: T) !T {
            const i = self.find(value);
            if (i == self.len) {
                log.err("Vector: value not found (len={})", .{self.len});
                return error.OutOfBound;
            }
            return self.pop(i);
        }

        /// lst.reverse() — in place. O(n).
        /// Time: O(n).
        /// Space: O(1).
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
        /// Time: O(m) amortized for m appended elements.
        /// Space: O(m) additional capacity in the worst case.
        pub fn extend(self: *Self, other: *Self) !void {
            for (0..other.len) |i| {
                try self.append(other.data[i]);
            }
            log.info("Vector: appended {} elements, len={}", .{ other.len, self.len });
        }

        /// lst.copy() — shallow copy.
        /// Time: O(n).
        /// Space: O(n) for the copied vector.
        pub fn copy(self: *Self, other: *Self) !void {
            try other.init(self.allocator, self.data, self.len);
            log.info("Vector: copied len={}", .{self.len});
        }

        /// lst.clear() — reset length, keep allocation.
        /// Time: O(1) when capacity is retained; a capacity adjustment may reallocate.
        /// Space: O(1) auxiliary.
        pub fn clear(self: *Self) void {
            log.info("Vector: dropped {} elements", .{self.len});
            self.len = 0;
            self._adjust() catch {};
        }

        /// lst.sort() — stable merge sort using CMP_FUNC. O(n log n).
        /// Time: O(n log n).
        /// Space: O(n) for the merge buffer.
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

/// Linked-list family with singly, doubly, singly-circular, and doubly-circular implementations.
///
/// Time: indexed access/insert/delete O(n); head insertion/deletion and.
/// head/tail peeks O(1); tail insertion O(1); tail deletion O(n) for singly
/// linked variants and O(1) for doubly linked variants; traversal/reverse/free O(n).
/// Space: O(n) for n nodes; O(1) auxiliary for in-place operations.
pub fn LL(T: type, imp: enum { S, D, SC, DC }) type {
    return switch (imp) {
        // Singly Linked List.
        .S => struct {
            const Self = @This();

            const Node = struct {
                value: T,
                next: ?*Node,

                /// Allocates and initializes a detached list node containing `value`.
                /// Time: O(1).
                /// Space: O(1) for the allocated node.
                pub fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    log.trace("init: called", .{});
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

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(n).
            /// Space: O(n) for n allocated nodes.
            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]const T, size: usize) !void {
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

            /// Inserts `value` at `index`, shifting later elements. `index == len` appends; larger indices
            /// return `error.OutOfBound`.
            /// Time: O(n) to locate the index.
            /// Space: O(1) auxiliary (one new node).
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

            /// Inserts `value` at the head of the list.
            /// Time: O(1).
            /// Space: O(1) auxiliary (one new node).
            pub fn insertHead(self: *Self, value: T) !void {
                log.trace("insertHead: called", .{});
                try self.insert(0, value);
            }

            /// Inserts `value` at the tail of the list.
            /// Time: O(1) with the maintained tail pointer.
            /// Space: O(1) auxiliary (one new node).
            pub fn insertTail(self: *Self, value: T) !void {
                log.trace("insertTail: called", .{});
                try self.insert(self.len, value);
            }

            /// Removes and returns the element at `index`. Returns `error.OutOfBound` when the index is
            /// invalid.
            /// Time: O(n) to locate the index.
            /// Space: O(1).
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

            /// Removes and returns the head element. Returns an error when the list is empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn deleteHead(self: *Self) !T {
                log.trace("deleteHead: called", .{});
                return self.delete(0);
            }

            /// Removes and returns the tail element. Returns an error when the list is empty.
            /// Time: O(n) for singly linked variants (O(1) for doubly linked variants).
            /// Space: O(1).
            pub fn deleteTail(self: *Self) !T {
                if (self.len == 0) {
                    log.err("SLL: cannot delete tail of an empty list", .{});
                    return error.OutOfBound;
                }
                return self.delete(self.len - 1);
            }

            /// Reverses the collection in place.
            /// Time: O(n).
            /// Space: O(1).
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

            /// Returns the head element without removing it. Returns `error.Empty` when the list is empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    log.err("SLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// Returns the tail element without removing it. Returns `error.Empty` when the list is empty.
            /// Time: O(1) with the maintained tail pointer.
            /// Space: O(1).
            pub fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    log.err("SLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// TODO: Check if this method is working and safe to use.
            /// Time: O(n).
            /// Space: O(1) auxiliary.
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

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(n).
            /// Space: O(1) auxiliary.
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

                /// Allocates and initializes a detached list node containing `value`.
                /// Time: O(1).
                /// Space: O(1) for the allocated node.
                pub fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    log.trace("init: called", .{});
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

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(n).
            /// Space: O(n) for n allocated nodes.
            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]const T, size: usize) !void {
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

            /// Inserts `value` at `index`, shifting later elements. `index == len` appends; larger indices
            /// return `error.OutOfBound`.
            /// Time: O(n) to locate the index.
            /// Space: O(1) auxiliary (one new node).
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

            /// Inserts `value` at the head of the list.
            /// Time: O(1).
            /// Space: O(1) auxiliary (one new node).
            pub fn insertHead(self: *Self, value: T) !void {
                log.trace("insertHead: called", .{});
                try self.insert(0, value);
            }

            /// Inserts `value` at the tail of the list.
            /// Time: O(1) with the maintained tail pointer.
            /// Space: O(1) auxiliary (one new node).
            pub fn insertTail(self: *Self, value: T) !void {
                log.trace("insertTail: called", .{});
                try self.insert(self.len, value);
            }

            /// Removes and returns the element at `index`. Returns `error.OutOfBound` when the index is
            /// invalid.
            /// Time: O(n) to locate the index.
            /// Space: O(1).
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

            /// Removes and returns the head element. Returns an error when the list is empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn deleteHead(self: *Self) !T {
                log.trace("deleteHead: called", .{});
                return self.delete(0);
            }

            /// Removes and returns the tail element. Returns an error when the list is empty.
            /// Time: O(n) for singly linked variants (O(1) for doubly linked variants).
            /// Space: O(1).
            pub fn deleteTail(self: *Self) !T {
                if (self.len == 0) {
                    log.err("DLL: cannot delete tail of an empty list", .{});
                    return error.OutOfBound;
                }
                return self.delete(self.len - 1);
            }

            /// Reverses the collection in place.
            /// Time: O(n).
            /// Space: O(1).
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

            /// Returns the head element without removing it. Returns `error.Empty` when the list is empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    log.err("DLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// Returns the tail element without removing it. Returns `error.Empty` when the list is empty.
            /// Time: O(1) with the maintained tail pointer.
            /// Space: O(1).
            pub fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    log.err("DLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// callback(value, index, context) returns false to stop the iteration.
            /// Time: O(n).
            /// Space: O(1) auxiliary.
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

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(n).
            /// Space: O(1) auxiliary.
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

                /// Allocates and initializes a detached list node containing `value`.
                /// Time: O(1).
                /// Space: O(1) for the allocated node.
                pub fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    log.trace("init: called", .{});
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

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(n).
            /// Space: O(n) for n allocated nodes.
            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]const T, size: usize) !void {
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

            /// Inserts `value` at `index`, shifting later elements. `index == len` appends; larger indices
            /// return `error.OutOfBound`.
            /// Time: O(n) to locate the index.
            /// Space: O(1) auxiliary (one new node).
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

            /// Inserts `value` at the head of the list.
            /// Time: O(1).
            /// Space: O(1) auxiliary (one new node).
            pub fn insertHead(self: *Self, value: T) !void {
                log.trace("insertHead: called", .{});
                try self.insert(0, value);
            }

            /// Inserts `value` at the tail of the list.
            /// Time: O(1) with the maintained tail pointer.
            /// Space: O(1) auxiliary (one new node).
            pub fn insertTail(self: *Self, value: T) !void {
                log.trace("insertTail: called", .{});
                try self.insert(self.len, value);
            }

            /// Removes and returns the element at `index`. Returns `error.OutOfBound` when the index is
            /// invalid.
            /// Time: O(n) to locate the index.
            /// Space: O(1).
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

            /// Removes and returns the head element. Returns an error when the list is empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn deleteHead(self: *Self) !T {
                log.trace("deleteHead: called", .{});
                return self.delete(0);
            }

            /// Removes and returns the tail element. Returns an error when the list is empty.
            /// Time: O(n) for singly linked variants (O(1) for doubly linked variants).
            /// Space: O(1).
            pub fn deleteTail(self: *Self) !T {
                if (self.len == 0) {
                    log.err("SCLL: cannot delete tail of an empty list", .{});
                    return error.OutOfBound;
                }
                return self.delete(self.len - 1);
            }

            /// Reverses the collection in place.
            /// Time: O(n).
            /// Space: O(1).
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

            /// Returns the head element without removing it. Returns `error.Empty` when the list is empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peekHead(self: *Self) !T {
                if (self.head) |h| {
                    return h.value;
                } else {
                    log.err("SCLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// Returns the tail element without removing it. Returns `error.Empty` when the list is empty.
            /// Time: O(1) with the maintained tail pointer.
            /// Space: O(1).
            pub fn peekTail(self: *Self) !T {
                if (self.tail) |t| {
                    return t.value;
                } else {
                    log.err("SCLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// callback(value, index, context) returns false to stop the iteration.
            /// Time: O(n).
            /// Space: O(1) auxiliary.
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

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(n).
            /// Space: O(1) auxiliary.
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

                /// Allocates and initializes a detached list node containing `value`.
                /// Time: O(1).
                /// Space: O(1) for the allocated node.
                pub fn init(allocator: std.mem.Allocator, value: T) !*Node {
                    log.trace("init: called", .{});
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

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(n).
            /// Space: O(n) for n allocated nodes.
            pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]const T, size: usize) !void {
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

            /// Inserts `value` at `index`, shifting later elements. `index == len` appends; larger indices
            /// return `error.OutOfBound`.
            /// Time: O(n) to locate the index.
            /// Space: O(1) auxiliary (one new node).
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

            /// Inserts `value` at the head of the list.
            /// Time: O(1).
            /// Space: O(1) auxiliary (one new node).
            pub fn insertHead(self: *Self, value: T) !void {
                log.trace("insertHead: called", .{});
                try self.insert(0, value);
            }

            /// Inserts `value` at the tail of the list.
            /// Time: O(1) with the maintained tail pointer.
            /// Space: O(1) auxiliary (one new node).
            pub fn insertTail(self: *Self, value: T) !void {
                log.trace("insertTail: called", .{});
                try self.insert(self.len, value);
            }

            /// Removes and returns the element at `index`. Returns `error.OutOfBound` when the index is
            /// invalid.
            /// Time: O(n) to locate the index.
            /// Space: O(1).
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

            /// Removes and returns the head element. Returns an error when the list is empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn deleteHead(self: *Self) !T {
                log.trace("deleteHead: called", .{});
                return self.delete(0);
            }

            /// Removes and returns the tail element. Returns an error when the list is empty.
            /// Time: O(n) for singly linked variants (O(1) for doubly linked variants).
            /// Space: O(1).
            pub fn deleteTail(self: *Self) !T {
                if (self.len == 0) {
                    log.err("DCLL: cannot delete tail of an empty list", .{});
                    return error.OutOfBound;
                }
                return self.delete(self.len - 1);
            }

            /// Reverses the collection in place.
            /// Time: O(n).
            /// Space: O(1).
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

            /// Returns the head element without removing it. Returns `error.Empty` when the list is empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peekHead(self: *Self) !T {
                if (self.len != 0) {
                    return self.head.?.value;
                } else {
                    log.err("DCLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// Returns the tail element without removing it. Returns `error.Empty` when the list is empty.
            /// Time: O(1) with the maintained tail pointer.
            /// Space: O(1).
            pub fn peekTail(self: *Self) !T {
                if (self.len != 0) {
                    return self.tail.?.value;
                } else {
                    log.err("DCLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
            }

            /// callback(value, index, context) returns false to stop the iteration.
            /// Time: O(n).
            /// Space: O(1) auxiliary.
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

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(n).
            /// Space: O(1) auxiliary.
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

/// Generic LIFO stack. `Array` uses fixed capacity `n`; `LL` uses a singly linked list.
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

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(1) for array-backed stack; O(1) for linked stack initialization.
            /// Space: O(n) for fixed array capacity, or O(1) initially for linked storage.
            pub fn init(self: *Self) void {
                log.trace("init: called", .{});
                self.len = 0;
            }

            /// Pushes `value` onto the top of the stack. A full fixed-capacity stack returns `error.Overflow`.
            /// Time: O(1) amortized for array-backed storage (O(n) on resize); O(1) for linked storage.
            /// Space: O(1) auxiliary per push, excluding array growth.
            pub fn push(self: *Self, value: T) !void {
                if (self.len == n) {
                    log.err("StackArray: overflow, capacity={} full, value rejected", .{n});
                    return error.Overflow;
                }
                self.list[self.len] = value;
                self.len += 1;
                log.trace("StackArray: len={}/{}", .{ self.len, n });
            }

            /// Removes and returns the top element. Returns `error.Underflow` when the stack is empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn pop(self: *Self) !T {
                if (self.len == 0) {
                    log.err("StackArray: underflow, container is empty", .{});
                    return error.Underflow;
                }
                self.len -= 1;
                log.trace("StackArray: len={}/{}", .{ self.len, n });
                return self.list[self.len];
            }

            /// Returns the next element that would be removed, without modifying the structure. Returns
            /// `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peek(self: *Self) !T {
                if (self.len == 0) {
                    log.err("StackArray: empty, nothing to peek", .{});
                    return error.Empty;
                }
                return self.list[self.len - 1];
            }

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(n) for linked storage; O(1) to release array storage.
            /// Space: O(1) auxiliary.
            pub fn free(self: *Self) void {
                log.trace("free: called", .{});
                self.len = 0;
            }
        },
        // Stack using Singly Linked List.
        .LL => struct {
            const Self = @This();

            list: LL(T, .S),

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(1) for array-backed stack; O(1) for linked stack initialization.
            /// Space: O(n) for fixed array capacity, or O(1) initially for linked storage.
            pub fn init(self: *Self, allocator: std.mem.Allocator) !void {
                log.trace("init: called", .{});
                try self.list.init(allocator, null, 0);
            }

            /// Pushes `value` onto the top of the stack. A full fixed-capacity stack returns `error.Overflow`.
            /// Time: O(1) amortized for array-backed storage (O(n) on resize); O(1) for linked storage.
            /// Space: O(1) auxiliary per push, excluding array growth.
            pub fn push(self: *Self, value: T) !void {
                log.trace("StackLL: delegating, len={}", .{self.list.len});
                try self.list.insertHead(value);
            }

            /// Removes and returns the top element. Returns `error.Underflow` when the stack is empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn pop(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("StackLL: underflow, container is empty", .{});
                    return error.Underflow;
                }
                log.trace("StackLL: delegating, len={}", .{self.list.len});
                return self.list.deleteHead();
            }

            /// Returns the next element that would be removed, without modifying the structure. Returns
            /// `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peek(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("StackLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
                log.trace("StackLL: delegating, len={}", .{self.list.len});
                return self.list.peekHead();
            }

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(n) for linked storage; O(1) to release array storage.
            /// Space: O(1) auxiliary.
            pub fn free(self: *Self) void {
                log.trace("free: called", .{});
                self.list.free();
            }
        },
    };
}

/// Generic double-ended queue. `Array` uses fixed capacity `n`; `LL` and `DE` use linked lists.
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

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(1).
            /// Space: O(n) for fixed-capacity array storage, or O(1) initially for linked storage.
            pub fn init(self: *Self) void {
                log.trace("init: called", .{});
                self.front = 0;
                self.len = 0;
            }

            /// Inserts `value` at the front of the deque/queue.
            /// Time: O(1) for the supported deque representations.
            /// Space: O(1) auxiliary per insertion.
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

            /// Inserts `value` at the rear of the deque/queue. A full fixed-capacity queue returns `error.Overflow`.
            /// Time: O(1) amortized for array storage (O(n) on resize); O(1) for linked storage.
            /// Space: O(1) auxiliary, excluding resize.
            pub fn enqueueRear(self: *Self, value: T) !void {
                if (self.len == n) {
                    log.err("QueueArray: overflow, capacity={} full, value rejected", .{n});
                    return error.Overflow;
                }
                self.list[self._at(self.len)] = value;
                self.len += 1;
                log.trace("QueueArray: len={}/{}", .{ self.len, n });
            }

            /// Inserts `value` at the rear of the queue. Fixed-capacity queues return `error.Overflow` when full.
            /// Time: O(1) amortized for array storage (O(n) on resize); O(1) for linked storage.
            /// Space: O(1) auxiliary, excluding resize.
            pub fn enqueue(self: *Self, value: T) !void {
                log.trace("enqueue: called", .{});
                try self.enqueueRear(value);
            }

            /// Removes and returns the front element. Returns `error.Underflow` when empty.
            /// Time: O(1).
            /// Space: O(1).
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

            /// Removes and returns the rear element. Returns `error.Underflow` when empty.
            /// Time: O(1) for deque/doubly linked storage; O(n) for singly linked storage.
            /// Space: O(1).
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

            /// Removes and returns the front element. Returns `error.Underflow` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn dequeue(self: *Self) !T {
                log.trace("dequeue: called", .{});
                return self.dequeueFront();
            }

            /// Returns the front element without removing it. Returns `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peekFront(self: *Self) !T {
                if (self.len == 0) {
                    log.err("QueueArray: empty, nothing to peek", .{});
                    return error.Empty;
                }
                return self.list[self.front];
            }

            /// Returns the rear element without removing it. Returns `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peekRear(self: *Self) !T {
                if (self.len == 0) {
                    log.err("QueueArray: empty, nothing to peek", .{});
                    return error.Empty;
                }
                return self.list[self._at(self.len - 1)];
            }

            /// Returns the next element that would be removed, without modifying the structure. Returns
            /// `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peek(self: *Self) !T {
                log.trace("peek: called", .{});
                return self.peekFront();
            }

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(n) for linked storage; O(1) to release array storage.
            /// Space: O(1) auxiliary.
            pub fn free(self: *Self) void {
                log.trace("free: called", .{});
                self.front = 0;
                self.len = 0;
            }
        },
        // Queue using Singly Linked List.
        .LL => struct {
            const Self = @This();

            list: LL(T, .S),

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(1).
            /// Space: O(n) for fixed-capacity array storage, or O(1) initially for linked storage.
            pub fn init(self: *Self, allocator: std.mem.Allocator) !void {
                log.trace("init: called", .{});
                try self.list.init(allocator, null, 0);
            }

            /// Inserts `value` at the front. O(1) for the linked-list implementation.
            /// Time: O(1) for the supported deque representations.
            /// Space: O(1) auxiliary per insertion.
            pub fn enqueueFront(self: *Self, value: T) !void {
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                try self.list.insertHead(value);
            }

            /// Inserts `value` at the rear of the deque/queue. A full fixed-capacity queue returns `error.Overflow`.
            /// Time: O(1) amortized for array storage (O(n) on resize); O(1) for linked storage.
            /// Space: O(1) auxiliary, excluding resize.
            pub fn enqueueRear(self: *Self, value: T) !void {
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                try self.list.insertTail(value);
            }

            /// Inserts `value` at the rear of the queue. Fixed-capacity queues return `error.Overflow` when full.
            /// Time: O(1) amortized for array storage (O(n) on resize); O(1) for linked storage.
            /// Space: O(1) auxiliary, excluding resize.
            pub fn enqueue(self: *Self, value: T) !void {
                log.trace("enqueue: called", .{});
                try self.enqueueRear(value);
            }

            /// Removes and returns the front element. Returns `error.Underflow` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn dequeueFront(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueLL: underflow, container is empty", .{});
                    return error.Underflow;
                }
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                return self.list.deleteHead();
            }

            /// NOT OPTIMAL: O(n) on a singly linked list. Use QueueDE if this is needed often.
            /// Time: O(1) for deque/doubly linked storage; O(n) for singly linked storage.
            /// Space: O(1).
            pub fn dequeueRear(self: *Self) !T {
                log.warn("QueueLL: dequeueRear is O(n) on a singly linked list, use QueueDE instead", .{});
                if (self.list.len == 0) {
                    log.err("QueueLL: underflow, container is empty", .{});
                    return error.Underflow;
                }
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                return self.list.deleteTail();
            }

            /// Removes and returns the front element. Returns `error.Underflow` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn dequeue(self: *Self) !T {
                log.trace("dequeue: called", .{});
                return self.dequeueFront();
            }

            /// Returns the front element without removing it. Returns `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peekFront(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                return self.list.peekHead();
            }

            /// Returns the rear element without removing it. Returns `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peekRear(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueLL: empty, nothing to peek", .{});
                    return error.Empty;
                }
                log.trace("QueueLL: delegating, len={}", .{self.list.len});
                return self.list.peekTail();
            }

            /// Returns the next element that would be removed, without modifying the structure. Returns
            /// `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peek(self: *Self) !T {
                log.trace("peek: called", .{});
                return self.peekFront();
            }

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(n) for linked storage; O(1) to release array storage.
            /// Space: O(1) auxiliary.
            pub fn free(self: *Self) void {
                log.trace("free: called", .{});
                self.list.free();
            }
        },
        // Double-Ended queue using Doubly Linked List.
        .DE => struct {
            const Self = @This();

            list: LL(T, .D),

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(1).
            /// Space: O(n) for fixed-capacity array storage, or O(1) initially for linked storage.
            pub fn init(self: *Self, allocator: std.mem.Allocator) !void {
                log.trace("init: called", .{});
                try self.list.init(allocator, null, 0);
            }

            /// Inserts `value` at the front of the deque/queue.
            /// Time: O(1) for the supported deque representations.
            /// Space: O(1) auxiliary per insertion.
            pub fn enqueueFront(self: *Self, value: T) !void {
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                try self.list.insertHead(value);
            }

            /// Inserts `value` at the rear of the deque/queue. A full fixed-capacity queue returns `error.Overflow`.
            /// Time: O(1) amortized for array storage (O(n) on resize); O(1) for linked storage.
            /// Space: O(1) auxiliary, excluding resize.
            pub fn enqueueRear(self: *Self, value: T) !void {
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                try self.list.insertTail(value);
            }

            /// Inserts `value` at the rear of the queue. Fixed-capacity queues return `error.Overflow` when full.
            /// Time: O(1) amortized for array storage (O(n) on resize); O(1) for linked storage.
            /// Space: O(1) auxiliary, excluding resize.
            pub fn enqueue(self: *Self, value: T) !void {
                log.trace("enqueue: called", .{});
                try self.enqueueRear(value);
            }

            /// Removes and returns the front element. Returns `error.Underflow` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn dequeueFront(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueDE: underflow, container is empty", .{});
                    return error.Underflow;
                }
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                return self.list.deleteHead();
            }

            /// Removes and returns the rear element. Returns `error.Underflow` when empty.
            /// Time: O(1) for deque/doubly linked storage; O(n) for singly linked storage.
            /// Space: O(1).
            pub fn dequeueRear(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueDE: underflow, container is empty", .{});
                    return error.Underflow;
                }
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                return self.list.deleteTail();
            }

            /// Removes and returns the front element. Returns `error.Underflow` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn dequeue(self: *Self) !T {
                log.trace("dequeue: called", .{});
                return self.dequeueFront();
            }

            /// Returns the front element without removing it. Returns `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peekFront(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueDE: empty, nothing to peek", .{});
                    return error.Empty;
                }
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                return self.list.peekHead();
            }

            /// Returns the rear element without removing it. Returns `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peekRear(self: *Self) !T {
                if (self.list.len == 0) {
                    log.err("QueueDE: empty, nothing to peek", .{});
                    return error.Empty;
                }
                log.trace("QueueDE: delegating, len={}", .{self.list.len});
                return self.list.peekTail();
            }

            /// Returns the next element that would be removed, without modifying the structure. Returns
            /// `error.Empty` when empty.
            /// Time: O(1).
            /// Space: O(1).
            pub fn peek(self: *Self) !T {
                log.trace("peek: called", .{});
                return self.peekFront();
            }

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(n) for linked storage; O(1) to release array storage.
            /// Space: O(1) auxiliary.
            pub fn free(self: *Self) void {
                log.trace("free: called", .{});
                self.list.free();
            }
        },
    };
}

/// Binary heap backed by a dynamically-sized Vector.
///
/// `T`        : Element type. The default comparator requires an ordered type.
/// `imp`      : Heap kind: `0` = min-heap, `1` = max-heap.
/// `cmp_func` : Optional comparator returning a negative value when `a < b`,
///              zero when equal, and a positive value when `a > b`.
///
/// The heap is stored in level-order in a contiguous array. For an element at
/// index `i`, its parent is `(i - 1) / 2`, its left child is `2*i + 1`, and its
/// right child is `2*i + 2`. The root (`arr[0]`) always has the highest priority.
///
/// Time: init/heapify O(n); peek O(1); push/pop/replace O(log n); find O(n);.
/// merge O(n + m), including rebuilding the combined heap; height O(log n).
/// Space: O(1) auxiliary for push/pop/replace/set/removeAt/heapify/height;
/// O(n) for initialization and O(n + m) worst-case additional allocation when
/// merging heaps of sizes n and m; O(n) for the backing storage.
pub fn Heap(T: type, imp: u1, cmp_func: ?fn (a: T, b: T) i8) type {
    return struct {
        const Self = @This();

        allocator: std.mem.Allocator,
        arr: Vector(T, 2, cmp_func),

        /// Three-way comparison. A custom comparator is used when supplied;
        /// otherwise the element type must support `>` and `<`.
        fn _compare(a: T, b: T) i8 {
            if (cmp_func) |f| {
                return f(a, b);
            } else {
                return @as(i8, @intFromBool(a > b)) - @as(i8, @intFromBool(a < b));
            }
        }

        /// Returns true when `a` must appear closer to the root than `b`.
        fn _higherPriority(a: T, b: T) bool {
            return if (imp == 1) _compare(a, b) > 0 else _compare(a, b) < 0;
        }

        /// Restores heap order from `idx` toward the root. Used after insertion
        /// and when a replacement value has higher priority than its parent.
        fn _shiftUp(self: *Self, idx: usize) void {
            var i = idx;
            while (i > 0) {
                const parent = (i - 1) >> 1;
                if (_higherPriority(self.arr.getAt(i), self.arr.getAt(parent))) {
                    self.arr.swap(i, parent) catch unreachable;
                    i = parent;
                } else {
                    break;
                }
            }
        }

        /// Restores heap order from `idx` toward the leaves by repeatedly
        /// swapping with the higher-priority child.
        fn _shiftDown(self: *Self, idx: usize) void {
            var i = idx;
            const n = self.arr.len;
            while (i < n) {
                const left = (i << 1) + 1;
                const right = left + 1;
                var best = i;

                if (left < n and _higherPriority(self.arr.getAt(left), self.arr.getAt(best))) {
                    best = left;
                }
                if (right < n and _higherPriority(self.arr.getAt(right), self.arr.getAt(best))) {
                    best = right;
                }
                if (best == i) break;

                self.arr.swap(i, best) catch unreachable;
                i = best;
            }
        }

        /// Converts the current backing array into a valid heap in-place.
        /// Bottom-up construction is O(n), unlike inserting each item O(log n).
        /// Time: O(n).
        /// Space: O(1) auxiliary.
        pub fn heapify(self: *Self) void {
            // Start at the last parent. Leaves already satisfy the heap property.
            var i = self.arr.len >> 1;
            while (i > 0) {
                i -= 1;
                self._shiftDown(i);
            }
            log.debug("Heap: heapified {} elements", .{self.arr.len});
        }

        /// Initializes the heap from the first `size` elements of `arr`.
        /// When `arr` is null, `size` must be zero. The input values are copied
        /// into the heap's owned Vector before heapification.
        /// Time: O(n) including bottom-up heap construction.
        /// Space: O(n) for the backing array.
        pub fn init(self: *Self, allocator: std.mem.Allocator, arr: ?[]const T, size: usize) !void {
            self.allocator = allocator;
            try self.arr.init(allocator, arr, size);
            self.heapify();
            log.info("Heap: initialized kind={s} len={}", .{
                if (imp == 1) "max" else "min",
                self.arr.len,
            });
        }

        /// Releases the heap's backing allocation. The heap must not be used
        /// again until initialized.
        /// Time: O(1) to release the backing allocation.
        /// Space: O(1) auxiliary.
        pub fn free(self: *Self) void {
            log.debug("Heap: freeing len={}", .{self.arr.len});
            self.arr.free();
        }

        /// Removes all elements while retaining the Vector's allocation.
        /// Time: O(1) when capacity is retained.
        /// Space: O(1) auxiliary.
        pub fn clear(self: *Self) void {
            log.info("Heap: clearing {} elements", .{self.arr.len});
            self.arr.clear();
        }

        /// Inserts `value` and restores the heap property. O(log n) amortized.
        /// Time: O(log n) amortized; O(n) when backing storage reallocates.
        /// Space: O(1) auxiliary, excluding resize.
        pub fn push(self: *Self, value: T) !void {
            try self.arr.append(value);
            self._shiftUp(self.arr.len - 1);
            log.trace("Heap: pushed element, len={}", .{self.arr.len});
        }

        /// Removes and returns the root (minimum for a min-heap, maximum for a
        /// max-heap). Returns `error.Underflow` when empty. O(log n).
        /// Time: O(log n).
        /// Space: O(1).
        pub fn pop(self: *Self) !T {
            if (self.arr.len == 0) {
                log.err("Heap: underflow, container is empty", .{});
                return error.Underflow;
            }
            const res = self.arr.getAt(0);
            _ = try self.arr.swapRemove(0);
            if (self.arr.len > 0) self._shiftDown(0);
            log.trace("Heap: popped root, len={}", .{self.arr.len});
            return res;
        }

        /// Returns the root without removing it. Returns `error.Empty` when
        /// the heap contains no elements. O(1).
        /// Time: O(1).
        /// Space: O(1).
        pub fn peek(self: *Self) !T {
            if (self.arr.len == 0) {
                log.err("Heap: empty, nothing to peek", .{});
                return error.Empty;
            }
            return self.arr.getAt(0);
        }

        /// Replaces the root and returns its previous value. Returns
        /// `error.Empty` when the heap is empty. O(log n).
        /// Time: O(log n).
        /// Space: O(1).
        pub fn replace(self: *Self, value: T) !T {
            if (self.arr.len == 0) {
                log.err("Heap: cannot replace root of an empty heap", .{});
                return error.Empty;
            }
            const res = self.arr.getAt(0);
            self.arr.setAt(0, value);
            self._shiftDown(0);
            log.trace("Heap: replaced root, len={}", .{self.arr.len});
            return res;
        }

        /// Appends all elements from `other`, then rebuilds this heap.
        /// `other` remains unchanged. Self-merge is rejected as a no-op.
        /// O(n + m) for heaps of sizes n and m.
        /// Time: O(n + m) for heaps of sizes n and m.
        /// Space: O(n + m) worst-case if the receiver reallocates.
        pub fn merge(self: *Self, other: *Self) !void {
            if (self == other) {
                log.warn("Heap: cannot merge a heap with itself", .{});
                return;
            }
            try self.arr.extend(&other.arr);
            self.heapify();
            log.info("Heap: merged {} elements, len={}", .{ other.arr.len, self.arr.len });
        }

        /// Returns the first array index whose value compares equal to `value`;
        /// returns `len` when absent. Heap order is not sorted, so this is O(n).
        /// Time: O(n).
        /// Space: O(1).
        pub fn find(self: *Self, value: T) usize {
            const idx = self.arr.find(value);
            log.trace("Heap: find result index={}", .{idx});
            return idx;
        }

        /// Returns the element at a backing-array index, not its sorted rank.
        /// Returns `error.OutOfBound` for an invalid index.
        /// Time: O(1).
        /// Space: O(1).
        pub fn get(self: *Self, idx: usize) !T {
            log.trace("get: called", .{});
            return self.arr.get(idx);
        }

        /// Replaces the element at a backing-array index and restores heap order.
        /// The index is not a sorted rank. Returns `error.OutOfBound` if invalid.
        /// Time: O(log n).
        /// Space: O(1).
        pub fn set(self: *Self, idx: usize, value: T) !void {
            try self.arr.set(idx, value);
            if (idx > 0 and _higherPriority(self.arr.getAt(idx), self.arr.getAt((idx - 1) >> 1))) {
                self._shiftUp(idx);
            } else {
                self._shiftDown(idx);
            }
            log.trace("Heap: updated index={}, len={}", .{ idx, self.arr.len });
        }

        /// Removes the element at a backing-array index (swap-removal; order is
        /// not preserved), then restores heap order. Returns `error.OutOfBound`
        /// when the index is invalid. O(log n).
        /// Time: O(log n).
        /// Space: O(1).
        pub fn removeAt(self: *Self, idx: usize) !T {
            const res = try self.arr.swapRemove(idx);
            if (idx < self.arr.len) {
                if (idx > 0 and _higherPriority(self.arr.getAt(idx), self.arr.getAt((idx - 1) >> 1))) {
                    self._shiftUp(idx);
                } else {
                    self._shiftDown(idx);
                }
            }
            log.trace("Heap: removed index={}, len={}", .{ idx, self.arr.len });
            return res;
        }

        /// Returns the number of levels in the complete binary-tree shape.
        /// Empty heap = 0; one element = 1. O(log n).
        /// Time: O(log n).
        /// Space: O(1).
        pub fn height(self: *Self) usize {
            log.trace("height: called", .{});
            var h: usize = 0;
            var n = self.arr.len;
            while (n > 0) {
                n >>= 1;
                h += 1;
            }
            return h;
        }

        /// Copies the heap's internal level-order representation into `arr` and
        /// writes the number copied to `size`. Caller must provide at least
        /// `self.arr.len` slots. This is not a sorted-order export.
        /// Time: O(n).
        /// Space: O(1) auxiliary (writes into caller-provided storage).
        pub fn toArray(self: *Self, arr: []T, size: *usize) void {
            log.trace("toArray: called", .{});
            size.* = self.arr.len;
            for (0..self.arr.len) |i| {
                arr[i] = self.arr.getAt(i);
            }
        }

        /// Sorts the first `size` elements of `arr` in ascending comparator
        /// order, in-place, using heapsort. Returns `error.OutOfBound` if size
        /// exceeds the supplied slice length. O(size log size), O(1) extra space.
        /// Time: O(n log n).
        /// Space: O(1) auxiliary.
        pub fn sort(arr: []T, size: usize) !void {
            if (size > arr.len) {
                log.err("Heap: sort size {} exceeds slice length {}", .{ size, arr.len });
                return error.OutOfBound;
            }
            if (size < 2) return;

            // Heapsort uses a max-heap so each extracted maximum lands at the end.
            var start = size >> 1;
            while (start > 0) {
                start -= 1;
                _sortShiftDown(arr, start, size);
            }

            var end = size;
            while (end > 1) {
                end -= 1;
                const temp = arr[0];
                arr[0] = arr[end];
                arr[end] = temp;
                _sortShiftDown(arr, 0, end);
            }
            log.debug("Heap: sorted {} elements", .{size});
        }

        /// Sifts a value down in the temporary max-heap used by `sort`.
        fn _sortShiftDown(data: []T, start: usize, count: usize) void {
            var i = start;
            while (true) {
                const left = (i << 1) + 1;
                const right = left + 1;
                var largest = i;
                if (left < count and _compare(data[left], data[largest]) > 0) largest = left;
                if (right < count and _compare(data[right], data[largest]) > 0) largest = right;
                if (largest == i) break;
                const temp = data[i];
                data[i] = data[largest];
                data[largest] = temp;
                i = largest;
            }
        }
    };
}

// Graph implementations share the same public contract; representation-specific
// traversal and storage invariants are tested separately below.
/// Generic weighted graph with adjacency-matrix and adjacency-list representations. `directed`
/// selects directed or undirected edge semantics.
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

            /// Returns whether the graph is directed.
            /// Time: O(1).
            /// Space: O(1).
            pub fn isDirected(self: *Self) bool {
                log.trace("isDirected: called", .{});
                _ = self;
                return directed == 1;
            }

            /// Applies the graph's configured node comparator.
            /// Applies the graph's configured node comparator.
            fn _compare(a: T, b: T) i8 {
                if (cmp_func) |f| {
                    return f(a, b);
                } else {
                    return @as(i8, @intFromBool(a > b)) - @as(i8, @intFromBool(a < b));
                }
            }

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(V²) to validate nodes and initialize the adjacency matrix.
            /// Space: O(V²).
            pub fn init(self: *Self, allocator: std.mem.Allocator, nodes: ?[]const T, len: usize) !void {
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

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(V) to release each matrix row and the node vector.
            /// Space: O(1) auxiliary.
            pub fn free(self: *Self) void {
                log.trace("GraphMatrix: freed nodes={}", .{self.matrix.len});
                for (0..self.matrix.len) |i| {
                    self.matrix.getPtr(i).free();
                }
                self.matrix.free();
                self.nodes.free();
            }

            /// Deep-copy node set into a fresh graph with no edges.
            /// Time: O(V²) to allocate/copy matrix structure.
            /// Space: O(V²).
            pub fn copyEmpty(self: *Self, out: *Self) !void {
                log.trace("copyEmpty: called", .{});
                try out.init(self.allocator, self.nodes.data, self.numNodes());
            }

            /// Returns the index of `node`, or the structure's not-found sentinel when the node is absent.
            /// Time: O(V).
            /// Space: O(1).
            pub fn nodeIndex(self: *Self, node: T) usize {
                log.trace("nodeIndex: called", .{});
                return self.nodes.find(node);
            }

            /// Returns the number of vertices currently stored in the graph.
            /// Time: O(1).
            /// Space: O(1).
            pub fn numNodes(self: *Self) usize {
                log.trace("numNodes: called", .{});
                return self.nodes.len;
            }

            /// Returns the number of edges currently stored in the graph.
            /// Time: O(V²).
            /// Space: O(1).
            pub fn numEdges(self: *Self) usize {
                log.trace("numEdges: called", .{});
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

            /// Returns the weight of the edge from `from` to `to`, or the graph's no-edge sentinel when absent.
            /// Time: O(V) for the two node-index lookups.
            /// Space: O(1).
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

            /// Adds an edge between existing vertices. For an existing edge, the implementation's documented
            /// weight policy applies.
            /// Time: O(V) for node lookups, then O(1) matrix update.
            /// Space: O(1) auxiliary.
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

            /// Removes the edge between `from` and `to`. Returns an error when either endpoint or the edge is
            /// invalid.
            /// Time: O(V) for node lookups, then O(1) matrix update.
            /// Space: O(1).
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

            /// Adds `node` to the graph. Returns an error if allocation fails or the node already exists.
            /// Time: O(V²) to expand matrix rows and columns.
            /// Space: O(V²) for the expanded matrix.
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

            /// Removes `node` and its incident edges. Returns an error when the node is not present.
            /// Time: O(V²) to compact the matrix.
            /// Space: O(1) auxiliary beyond reallocations.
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

            /// Returns the number of outgoing edges from `node`.
            /// Time: O(V).
            /// Space: O(1).
            pub fn outDegree(self: *Self, node: T) usize {
                log.trace("outDegree: called", .{});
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

            /// Returns the number of incoming edges to `node`.
            /// Time: O(V).
            /// Space: O(1).
            pub fn inDegree(self: *Self, node: T) usize {
                log.trace("inDegree: called", .{});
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

            /// Returns the degree of `node` according to the graph's directed/undirected semantics.
            /// Time: O(V).
            /// Space: O(1).
            pub fn degree(self: *Self, node: T) usize {
                log.trace("degree: called", .{});
                return self.outDegree(node) + (if (directed == 0) 0 else self.inDegree(node));
            }

            /// Returns the index of the requested neighbor of `node`; the result is a node index, not the node
            /// value.
            /// Time: O(V) to scan the row.
            /// Space: O(1).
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

            /// Prints the graph's current representation to standard error for debugging.
            /// Time: O(V²).
            /// Space: O(1) auxiliary.
            pub fn print(self: *Self) void {
                log.trace("print: called", .{});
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

                /// Allocates and initializes one adjacency-list edge.
                /// Time: O(V²) for duplicate-node validation and O(V + E) for storage initialization.
                /// Space: O(V + E).
                pub fn init(allocator: std.mem.Allocator, dest: T, weight: usize) !*GraphListEdge {
                    log.trace("init: called", .{});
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

            /// Returns whether the graph is directed.
            /// Time: O(1).
            /// Space: O(1).
            pub fn isDirected(self: *Self) bool {
                log.trace("isDirected: called", .{});
                _ = self;
                return directed == 1;
            }

            /// Applies the graph's configured node comparator.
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

            /// Destroys every edge allocation in `list`, then releases the list buffer.
            fn _freeArcList(self: *Self, list: *Edges) void {
                log.trace("GraphList: freeing {} arcs", .{list.len});
                for (0..list.len) |i| {
                    self.allocator.destroy(list.getAt(i));
                }
                list.free();
            }

            /// Rolls partially appended graph arrays back to their previous node count.
            fn _rollbackNodeAppend(self: *Self, old_n: usize) void {
                log.debug("GraphList: rolling back node append to {} nodes", .{old_n});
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

            /// Adds or lowers the weight of one directed arc and updates degree counters.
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

            /// Removes one directed arc and updates its source/outgoing and destination/incoming degrees.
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

            /// Initializes the structure and allocates/copies any required storage. Propagates allocation and
            /// validation errors.
            /// Time: O(V²) for duplicate-node validation and O(V + E) for storage initialization.
            /// Space: O(V + E).
            pub fn init(self: *Self, allocator: std.mem.Allocator, nodes: ?[]const T, len: usize) !void {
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

            /// Releases resources owned by this structure. Do not use the structure again until it is
            /// initialized.
            /// Time: O(V + E) to free nodes and edges.
            /// Space: O(1) auxiliary.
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
            /// Time: O(V).
            /// Space: O(V) for copied nodes and empty adjacency metadata.
            pub fn copyEmpty(self: *Self, out: *Self) !void {
                log.trace("copyEmpty: called", .{});
                try out.init(self.allocator, self.nodes.data, self.numNodes());
            }

            /// Returns the index of `node`, or the structure's not-found sentinel when the node is absent.
            /// Time: O(V).
            /// Space: O(1).
            pub fn nodeIndex(self: *Self, node: T) usize {
                log.trace("nodeIndex: called", .{});
                return self.nodes.find(node);
            }

            /// Returns the number of vertices currently stored in the graph.
            /// Time: O(1).
            /// Space: O(1).
            pub fn numNodes(self: *Self) usize {
                log.trace("numNodes: called", .{});
                return self.nodes.len;
            }

            /// Returns the number of edges currently stored in the graph.
            /// Time: O(V) by summing adjacency-list lengths.
            /// Space: O(1).
            pub fn numEdges(self: *Self) usize {
                log.trace("numEdges: called", .{});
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

            /// Returns the weight of the edge from `from` to `to`, or the graph's no-edge sentinel when absent.
            /// Time: O(V + deg(u)) including node lookup and adjacency scan.
            /// Space: O(1).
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

            /// Adds an edge between existing vertices. For an existing edge, the implementation's documented
            /// weight policy applies.
            /// Time: O(V + deg(u)) including node lookup and duplicate-edge scan.
            /// Space: O(1) auxiliary, plus O(1) for a new edge.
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

            /// Removes the edge between `from` and `to`. Returns an error when either endpoint or the edge is
            /// invalid.
            /// Time: O(V + deg(u)) including node lookup and adjacency scan.
            /// Space: O(1).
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

            /// Adds `node` to the graph. Returns an error if allocation fails or the node already exists.
            /// Time: O(V) for duplicate-node lookup, plus amortized O(1) append.
            /// Space: O(1) amortized for the new node and adjacency metadata.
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

            /// Removes `node` and its incident edges. Returns an error when the node is not present.
            /// Time: O(V + E) to remove incident edges and update references.
            /// Space: O(1) auxiliary.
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

            /// Returns the number of outgoing edges from `node`.
            /// Time: O(V) for node lookup, then O(1) using stored degree metadata.
            /// Space: O(1).
            pub fn outDegree(self: *Self, node: T) usize {
                log.trace("outDegree: called", .{});
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                return self.out_deg.getAt(idx);
            }

            /// Returns the number of incoming edges to `node`.
            /// Time: O(V) for node lookup, then O(1) using stored degree metadata.
            /// Space: O(1).
            pub fn inDegree(self: *Self, node: T) usize {
                log.trace("inDegree: called", .{});
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes()) {
                    return 0;
                }
                return self.in_deg.getAt(idx);
            }

            /// Returns the degree of `node` according to the graph's directed/undirected semantics.
            /// Time: O(V) for node lookup, then O(1) using stored degree metadata.
            /// Space: O(1).
            pub fn degree(self: *Self, node: T) usize {
                log.trace("degree: called", .{});
                return self.outDegree(node) + (if (directed == 0) 0 else self.inDegree(node));
            }

            /// Returns the index of the requested neighbor of `node`; the result is a node index, not the node
            /// value.
            /// Time: O(V + deg(u)) including node lookup and adjacency access.
            /// Space: O(1).
            pub fn neighbor(self: *Self, node: T, i: usize) usize {
                const idx = self.nodeIndex(node);
                if (idx == self.numNodes() or i >= self.list.getPtr(idx).len) {
                    log.trace("GraphList: no neighbor at position {}", .{i});
                    return self.numNodes();
                }
                return self.nodeIndex(self.list.getPtr(idx).getAt(i).dest);
            }

            /// Prints the graph's current representation to standard error for debugging.
            /// Time: O(V + E).
            /// Space: O(1) auxiliary.
            pub fn print(self: *Self) void {
                log.trace("print: called", .{});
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
