//! Generic Template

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

// -----------------------------------------------------------------------------
// Test support (used by the tests placed beside each generic container).
// -----------------------------------------------------------------------------

fn testNext(state: *u64) u64 {
    state.* = state.* *% 6364136223846793005 +% 1442695040888963407;
    return state.*;
}

fn testBounded(state: *u64, bound: usize) usize {
    return @intCast(testNext(state) % @as(u64, @intCast(bound)));
}

fn testRandomI32(state: *u64) i32 {
    return @as(i32, @intCast(testBounded(state, 2_000_001))) - 1_000_000;
}

fn testCmpI32(a: i32, b: i32) i8 {
    if (a < b) return -1;
    if (a > b) return 1;
    return 0;
}

fn testCmpString(a: []const u8, b: []const u8) i8 {
    return switch (std.mem.order(u8, a, b)) {
        .lt => -1,
        .eq => 0,
        .gt => 1,
    };
}

fn testExpectErrorName(comptime expected: []const u8, actual: anytype) !void {
    if (actual) |_| {
        return error.ExpectedError;
    } else |err| {
        try std.testing.expectEqualStrings(expected, @errorName(err));
    }
}

fn testInsertionSort(values: []i32) void {
    if (values.len < 2) return;
    for (1..values.len) |i| {
        const value = values[i];
        var j = i;
        while (j > 0 and values[j - 1] > value) : (j -= 1) {
            values[j] = values[j - 1];
        }
        values[j] = value;
    }
}

fn testVerifyI32Vector(actual: []const i32, expected: []const i32) !void {
    try std.testing.expectEqual(expected.len, actual.len);
    try std.testing.expectEqualSlices(i32, expected, actual);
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
    const VectorDefaultGrowthFactor: f64 = 2.0;
    const VectorDefaultOccupancy: f64 = 0.8;
    const VectorDefaultEmpty: usize = 1;

    comptime var g = VectorDefaultGrowthFactor;
    if (g_fac) |g_f| {
        if (g_f >= 1.2) {
            g = g_f;
        }
    }
    if (comptime g_fac != null and !(g_fac.? >= 1.2)) {
        log.warn("Vector: growth factor {} invalid, using {}", .{ g_fac.?, VectorDefaultGrowthFactor });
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

// -----------------------------------------------------------------------------
// Vector tests.
// -----------------------------------------------------------------------------
// Shared Vector contracts are exercised against multiple growth-factor
// configurations. This Zig API uses usize indices, so negative-index behavior
// from the C implementation cannot be expressed; invalid non-negative bounds
// and the Zig find() not-found sentinel (len) are tested instead.

test "Vector: initialization, capacity, and initial data" {
    const V = Vector(i32, null, testCmpI32);
    var vector: V = undefined;
    try vector.init(std.testing.allocator, null, 0);
    defer vector.free();

    try std.testing.expectEqual(@as(usize, 0), vector.len);
    try std.testing.expect(vector.size >= 8);

    var input = [_]i32{ 4, 8, 15, 16, 23, 42 };
    var from_slice: V = undefined;
    try from_slice.init(std.testing.allocator, input[0..input.len], input.len);
    defer from_slice.free();

    try std.testing.expectEqual(input.len, from_slice.len);
    try testVerifyI32Vector(from_slice.data[0..from_slice.len], input[0..input.len]);
}

test "Vector: insert, get, set, swap, pop, swapRemove, and removeVal" {
    const V = Vector(i32, null, testCmpI32);
    var vector: V = undefined;
    try vector.init(std.testing.allocator, null, 0);
    defer vector.free();

    try vector.append(10);
    try vector.append(30);
    try vector.insert(1, 20);
    try vector.insert(vector.len, 40);
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 10, 20, 30, 40 });

    try std.testing.expectEqual(@as(i32, 20), try vector.get(1));
    try vector.set(1, 21);
    try std.testing.expectEqual(@as(i32, 21), vector.getAt(1));

    try vector.swap(0, 3);
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 40, 21, 30, 10 });

    try std.testing.expectEqual(@as(i32, 30), try vector.pop(2));
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 40, 21, 10 });

    try std.testing.expectEqual(@as(i32, 21), try vector.removeVal(21));
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 40, 10 });

    const removed = try vector.swapRemove(0);
    try std.testing.expectEqual(@as(i32, 40), removed);
    try testVerifyI32Vector(vector.data[0..vector.len], &.{10});

    try testExpectErrorName("OutOfBound", vector.get(vector.len));
    try testExpectErrorName("OutOfBound", vector.set(vector.len, 99));
    try testExpectErrorName("OutOfBound", vector.swap(vector.len, 0));
    try testExpectErrorName("OutOfBound", vector.pop(1));
}

test "Vector: find, contains, count, extend, copy, clear, reverse, and sort" {
    const V = Vector(i32, null, testCmpI32);
    var input = [_]i32{ 5, 1, 4, 1, 3 };
    var vector: V = undefined;
    try vector.init(std.testing.allocator, input[0..input.len], input.len);
    defer vector.free();

    try std.testing.expectEqual(@as(usize, 1), vector.find(1));
    try std.testing.expectEqual(vector.len, vector.find(99));
    try std.testing.expect(vector.contains(4));
    try std.testing.expect(!vector.contains(99));
    try std.testing.expectEqual(@as(usize, 2), vector.count(1));

    try vector.sort();
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 1, 1, 3, 4, 5 });

    vector.reverse();
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 5, 4, 3, 1, 1 });

    var extra_data = [_]i32{ 8, 9 };
    var extra: V = undefined;
    try extra.init(std.testing.allocator, extra_data[0..extra_data.len], extra_data.len);
    defer extra.free();

    try vector.extend(&extra);
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 5, 4, 3, 1, 1, 8, 9 });

    var copied: V = undefined;
    try vector.copy(&copied);
    defer copied.free();
    try testVerifyI32Vector(copied.data[0..copied.len], vector.data[0..vector.len]);

    copied.setAt(0, -100);
    try std.testing.expectEqual(@as(i32, 5), vector.getAt(0));

    copied.clear();
    try std.testing.expectEqual(@as(usize, 0), copied.len);
    try std.testing.expect(copied.size >= 8);

    const Numeric = Vector(i32, null, null);
    var numeric_input = [_]i32{ 9, -2, 7, 0, 7 };
    var numeric: Numeric = undefined;
    try numeric.init(std.testing.allocator, numeric_input[0..numeric_input.len], numeric_input.len);
    defer numeric.free();
    try numeric.sort();
    try testVerifyI32Vector(numeric.data[0..numeric.len], &.{ -2, 0, 7, 7, 9 });
}

test "Vector: growth factors and capacity adjustments" {
    const V12 = Vector(i32, 1.2, testCmpI32);
    const V15 = Vector(i32, 1.5, testCmpI32);
    const VLow = Vector(i32, 1.1, testCmpI32);

    var threshold_values = [_]i32{ 0, 1, 2, 3, 4, 5, 6, 7, 8 };
    var v12: V12 = undefined;
    try v12.init(std.testing.allocator, threshold_values[0..], threshold_values.len);
    defer v12.free();
    try std.testing.expectEqual(@as(usize, 9), v12.len);
    try std.testing.expectEqual(@as(usize, 10), v12.size);

    var v15: V15 = undefined;
    try v15.init(std.testing.allocator, null, 0);
    defer v15.free();
    for (0..9) |i| try v15.append(@intCast(i));
    try std.testing.expectEqual(@as(usize, 9), v15.len);
    try std.testing.expectEqual(@as(usize, 12), v15.size);

    var vlow: VLow = undefined;
    try vlow.init(std.testing.allocator, null, 0);
    defer vlow.free();
    for (0..9) |i| try vlow.append(@intCast(i));
    try std.testing.expectEqual(@as(usize, 9), vlow.len);
    try std.testing.expectEqual(@as(usize, 16), vlow.size);

    for (0..8) |_| _ = try v15.pop(null);
    try std.testing.expect(v15.size >= 8);
}

fn testVectorRandomized(seed: u64) !void {
    const V = Vector(i32, null, testCmpI32);
    var vector: V = undefined;
    try vector.init(std.testing.allocator, null, 0);
    defer vector.free();

    var expected: [200]i32 = undefined;
    var len: usize = 0;
    var state = seed;

    for (0..10_000) |_| {
        const op = testBounded(&state, 6);
        if ((op == 0 or len == 0) and len < 150) {
            const index = testBounded(&state, len + 1);
            const value = testRandomI32(&state);
            try vector.insert(index, value);
            var j = len;
            while (j > index) : (j -= 1) expected[j] = expected[j - 1];
            expected[index] = value;
            len += 1;
        } else if (op == 1 and len > 0) {
            const index = testBounded(&state, len);
            const got = try vector.pop(index);
            try std.testing.expectEqual(expected[index], got);
            var j = index;
            while (j + 1 < len) : (j += 1) expected[j] = expected[j + 1];
            len -= 1;
        } else if (op == 2 and len > 0) {
            const index = testBounded(&state, len);
            const got = try vector.swapRemove(index);
            try std.testing.expectEqual(expected[index], got);
            len -= 1;
            if (index != len) expected[index] = expected[len];
        } else if (op == 3) {
            vector.reverse();
            var j: usize = 0;
            while (j < len / 2) : (j += 1) {
                const temp = expected[j];
                expected[j] = expected[len - 1 - j];
                expected[len - 1 - j] = temp;
            }
        } else if (op == 4) {
            try vector.sort();
            testInsertionSort(expected[0..len]);
        } else if (op == 5 and len < 150) {
            const value = testRandomI32(&state);
            try vector.append(value);
            expected[len] = value;
            len += 1;
        }
        try std.testing.expectEqual(len, vector.len);
        try testVerifyI32Vector(vector.data[0..vector.len], expected[0..len]);
    }
}

test "Vector: randomized operations match a reference array across deterministic seeds" {
    for ([_]u64{ 123, 0x1234_5678, 0xA5A5_5A5A }) |seed| {
        try testVectorRandomized(seed);
    }
}

fn testVectorBoundaryContractOne(comptime VectorType: type) !void {
    var vector: VectorType = undefined;
    try vector.init(std.testing.allocator, null, 0);
    defer vector.free();

    try std.testing.expectEqual(@as(usize, 0), vector.len);
    try testExpectErrorName("OutOfBound", vector.get(0));
    try testExpectErrorName("OutOfBound", vector.set(0, 1));
    try testExpectErrorName("OutOfBound", vector.pop(null));
    try testExpectErrorName("OutOfBound", vector.pop(0));
    try testExpectErrorName("OutOfBound", vector.swapRemove(0));
    try testExpectErrorName("OutOfBound", vector.swap(0, 0));
    try testExpectErrorName("OutOfBound", vector.removeVal(1));
    try testExpectErrorName("OutOfBound", vector.insert(1, 1));

    vector.reverse();
    try vector.sort();
    try std.testing.expectEqual(@as(usize, 0), vector.len);

    try vector.insert(0, 10);
    try vector.append(20);
    try vector.insert(1, 15);
    try vector.insert(vector.len, 30);
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 10, 15, 20, 30 });

    const before_invalid = [_]i32{ 10, 15, 20, 30 };
    try testExpectErrorName("OutOfBound", vector.insert(vector.len + 1, 99));
    try testExpectErrorName("OutOfBound", vector.get(vector.len));
    try testExpectErrorName("OutOfBound", vector.set(vector.len, 99));
    try testExpectErrorName("OutOfBound", vector.pop(vector.len));
    try testExpectErrorName("OutOfBound", vector.swapRemove(vector.len));
    try testExpectErrorName("OutOfBound", vector.swap(0, vector.len));
    try testExpectErrorName("OutOfBound", vector.removeVal(99));
    try testVerifyI32Vector(vector.data[0..vector.len], &before_invalid);

    try vector.swap(2, 2);
    try testVerifyI32Vector(vector.data[0..vector.len], &before_invalid);
    try std.testing.expectEqual(@as(usize, 2), vector.find(20));
    try std.testing.expectEqual(vector.len, vector.find(99));
    try std.testing.expect(vector.contains(15));
    try std.testing.expect(!vector.contains(99));
    try std.testing.expectEqual(@as(usize, 1), vector.count(15));

    // removeVal must remove only the first comparator-equal element.
    try vector.insert(3, 20);
    try std.testing.expectEqual(@as(usize, 2), vector.count(20));
    try std.testing.expectEqual(@as(i32, 20), try vector.removeVal(20));
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 10, 15, 20, 30 });

    try std.testing.expectEqual(@as(i32, 15), try vector.pop(1));
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 10, 20, 30 });
    try std.testing.expectEqual(@as(i32, 10), try vector.removeVal(10));
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 20, 30 });
    try std.testing.expectEqual(@as(i32, 20), try vector.swapRemove(0));
    try testVerifyI32Vector(vector.data[0..vector.len], &.{30});
    try std.testing.expectEqual(@as(i32, 30), try vector.pop(null));
    try std.testing.expectEqual(@as(usize, 0), vector.len);

    vector.clear();
    try std.testing.expectEqual(@as(usize, 0), vector.len);
    try testExpectErrorName("OutOfBound", vector.pop(null));
    vector.reverse();
    try vector.sort();
}

test "Vector: boundary conditions and non-mutating errors for every growth configuration" {
    inline for (.{
        Vector(i32, null, testCmpI32),
        Vector(i32, 1.5, testCmpI32),
        Vector(i32, 1.1, testCmpI32),
    }) |VectorType| {
        try testVectorBoundaryContractOne(VectorType);
    }
}

const TestStableItem = struct {
    key: i32,
    sequence: i32,
};

fn testCmpStableItem(a: TestStableItem, b: TestStableItem) i8 {
    return testCmpI32(a.key, b.key);
}

test "Vector: merge sort is stable when comparator considers values equal" {
    const V = Vector(TestStableItem, null, testCmpStableItem);
    var items = [_]TestStableItem{
        .{ .key = 2, .sequence = 0 },
        .{ .key = 1, .sequence = 1 },
        .{ .key = 2, .sequence = 2 },
        .{ .key = 1, .sequence = 3 },
        .{ .key = 2, .sequence = 4 },
    };
    var vector: V = undefined;
    try vector.init(std.testing.allocator, items[0..items.len], items.len);
    defer vector.free();

    try vector.sort();
    const expected = [_]TestStableItem{
        .{ .key = 1, .sequence = 1 },
        .{ .key = 1, .sequence = 3 },
        .{ .key = 2, .sequence = 0 },
        .{ .key = 2, .sequence = 2 },
        .{ .key = 2, .sequence = 4 },
    };
    for (expected, 0..) |item, i| {
        try std.testing.expectEqual(item.key, vector.getAt(i).key);
        try std.testing.expectEqual(item.sequence, vector.getAt(i).sequence);
    }
}

test "Vector: initial slices larger than minimum capacity are copied fully" {
    const V15 = Vector(i32, 1.5, testCmpI32);
    const VLow = Vector(i32, 1.1, testCmpI32);
    var input = [_]i32{ 0, 1, 2, 3, 4, 5, 6, 7, 8 };

    var v15: V15 = undefined;
    try v15.init(std.testing.allocator, input[0..input.len], input.len);
    defer v15.free();
    try std.testing.expectEqual(@as(usize, 9), v15.len);
    try std.testing.expectEqual(@as(usize, 12), v15.size);
    try testVerifyI32Vector(v15.data[0..v15.len], input[0..]);

    var vlow: VLow = undefined;
    try vlow.init(std.testing.allocator, input[0..input.len], input.len);
    defer vlow.free();
    try std.testing.expectEqual(@as(usize, 9), vlow.len);
    try std.testing.expectEqual(@as(usize, 16), vlow.size);
    try testVerifyI32Vector(vlow.data[0..vlow.len], input[0..]);
}

fn testVectorGrowthAllocationScenario(allocator: std.mem.Allocator) !void {
    const V = Vector(i32, null, testCmpI32);
    var vector: V = undefined;
    try vector.init(allocator, null, 0);
    defer vector.free();

    for (0..8) |i| try vector.append(@intCast(i));
    vector.append(8) catch |err| {
        if (err != error.OutOfMemory) return err;
        try std.testing.expectEqual(@as(usize, 8), vector.len);
        for (0..8) |i| try std.testing.expectEqual(@as(i32, @intCast(i)), vector.getAt(i));
        try vector.append(8);
        try std.testing.expectEqual(@as(usize, 9), vector.len);
        try std.testing.expectEqual(@as(i32, 8), vector.getAt(8));
        return err;
    };
    try std.testing.expectEqual(@as(usize, 9), vector.len);
    try std.testing.expectEqual(@as(i32, 8), vector.getAt(8));
}

fn testVectorSortAllocationScenario(allocator: std.mem.Allocator) !void {
    const V = Vector(i32, null, testCmpI32);
    var input = [_]i32{ 9, 1, 7, 3, 5, 2 };
    var vector: V = undefined;
    try vector.init(allocator, input[0..input.len], input.len);
    defer vector.free();
    vector.sort() catch |err| {
        if (err != error.OutOfMemory) return err;
        try testVerifyI32Vector(vector.data[0..vector.len], &.{ 9, 1, 7, 3, 5, 2 });
        try vector.sort();
        try testVerifyI32Vector(vector.data[0..vector.len], &.{ 1, 2, 3, 5, 7, 9 });
        return err;
    };
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 1, 2, 3, 5, 7, 9 });
}

test "Vector: every initialization, growth, and sort allocation failure is exercised" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testVectorGrowthAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testVectorSortAllocationScenario, .{});
}

fn testVectorCopyAllocationScenario(allocator: std.mem.Allocator) !void {
    const V = Vector(i32, null, testCmpI32);
    var source_values = [_]i32{ 7, 2, 9, 1, 5 };
    var source: V = undefined;
    try source.init(allocator, source_values[0..], source_values.len);
    defer source.free();

    var copied: V = undefined;
    source.copy(&copied) catch |err| {
        if (err != error.OutOfMemory) return err;
        try testVerifyI32Vector(source.data[0..source.len], &.{ 7, 2, 9, 1, 5 });
        try source.copy(&copied);
        defer copied.free();
        try testVerifyI32Vector(copied.data[0..copied.len], &.{ 7, 2, 9, 1, 5 });
        copied.setAt(0, -1);
        try std.testing.expectEqual(@as(i32, 7), source.getAt(0));
        return err;
    };
    defer copied.free();
    try testVerifyI32Vector(copied.data[0..copied.len], &.{ 7, 2, 9, 1, 5 });
}

test "Vector: copy allocation failure leaves source unchanged and retryable" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testVectorCopyAllocationScenario, .{});
}

test "Vector: default numeric comparator works without a callback" {
    const V = Vector(i64, null, null);
    var values = [_]i64{ 7, -4, 12, 0, -4, 3 };
    var vector: V = undefined;
    try vector.init(std.testing.allocator, values[0..], values.len);
    defer vector.free();

    try std.testing.expectEqual(@as(usize, 2), vector.count(-4));
    try std.testing.expectEqual(@as(usize, 5), vector.find(3));
    try std.testing.expect(vector.contains(12));
    try std.testing.expect(!vector.contains(99));

    try vector.sort();
    try std.testing.expectEqualSlices(i64, &.{ -4, -4, 0, 3, 7, 12 }, vector.data[0..vector.len]);
}

test "Vector: initialization validates the requested input length" {
    const V = Vector(i32, null, testCmpI32);
    var input = [_]i32{ 1, 2 };
    var vector: V = undefined;

    try testExpectErrorName("OutOfBound", vector.init(std.testing.allocator, input[0..], 3));
    try vector.init(std.testing.allocator, null, 4);
    defer vector.free();
    try std.testing.expectEqual(@as(usize, 0), vector.len);
}

test "Vector: capacity grows and shrinks at the configured occupancy boundaries" {
    const V = Vector(i32, 2.0, testCmpI32);
    var vector: V = undefined;
    try vector.init(std.testing.allocator, null, 0);
    defer vector.free();

    try std.testing.expectEqual(@as(usize, 8), vector.size);
    for (0..9) |i| try vector.append(@intCast(i));
    try std.testing.expectEqual(@as(usize, 9), vector.len);
    try std.testing.expectEqual(@as(usize, 16), vector.size);

    while (vector.len > 5) _ = try vector.pop(null);
    try std.testing.expectEqual(@as(usize, 5), vector.len);
    try std.testing.expectEqual(@as(usize, 8), vector.size);

    vector.clear();
    try std.testing.expectEqual(@as(usize, 0), vector.len);
    try std.testing.expectEqual(@as(usize, 8), vector.size);
    try vector.append(99);
    try std.testing.expectEqual(@as(usize, 1), vector.len);
    try std.testing.expectEqual(@as(i32, 99), vector.getAt(0));
}

fn testVectorExtendAllocationScenario(allocator: std.mem.Allocator) !void {
    const V = Vector(i32, null, testCmpI32);
    var left: V = undefined;
    try left.init(allocator, null, 0);
    defer left.free();

    var right_values = [_]i32{ 7, 8 };
    var right: V = undefined;
    try right.init(allocator, right_values[0..], right_values.len);
    defer right.free();

    for (0..7) |i| try left.append(@intCast(i));

    left.extend(&right) catch |err| {
        if (err != error.OutOfMemory) return err;
        // C's extend appends in order and is not transactional: the first
        // element fits, while growth for the second element can fail.
        try std.testing.expectEqual(@as(usize, 8), left.len);
        try std.testing.expectEqual(@as(i32, 7), left.getAt(7));
        try left.append(8);
        try std.testing.expectEqual(@as(usize, 9), left.len);
        try std.testing.expectEqual(@as(i32, 8), left.getAt(8));
        return err;
    };

    try std.testing.expectEqual(@as(usize, 9), left.len);
    try std.testing.expectEqual(@as(i32, 7), left.getAt(7));
    try std.testing.expectEqual(@as(i32, 8), left.getAt(8));
}

test "Vector: extend allocation failure preserves the completed prefix and can continue" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testVectorExtendAllocationScenario, .{});
}

test "Vector: extending a vector with itself duplicates the original prefix once" {
    const V = Vector(i32, null, testCmpI32);
    var values = [_]i32{ 1, 2, 3, 4, 5 };
    var vector: V = undefined;
    try vector.init(std.testing.allocator, values[0..], values.len);
    defer vector.free();

    try vector.extend(&vector);
    try testVerifyI32Vector(vector.data[0..vector.len], &.{ 1, 2, 3, 4, 5, 1, 2, 3, 4, 5 });
}

pub fn LL(comptime T: type, comptime imp: enum { S, D, SC, DC }) type {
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

// -----------------------------------------------------------------------------
// Linked-list tests.
// -----------------------------------------------------------------------------

fn testRunListModel(
    comptime ListType: type,
    comptime circular: bool,
    comptime doubly: bool,
    seed: u64,
    steps: usize,
) !void {
    var list: ListType = undefined;
    try list.init(std.testing.allocator, null, 0);
    defer list.free();

    var expected: [128]i32 = undefined;
    var len: usize = 0;
    var state = seed;

    for (0..steps) |_| {
        const op = testBounded(&state, 4);
        if ((op == 0 or len == 0) and len < 120) {
            const index = testBounded(&state, len + 1);
            const value = testRandomI32(&state);
            try list.insert(index, value);
            var i = len;
            while (i > index) : (i -= 1) expected[i] = expected[i - 1];
            expected[index] = value;
            len += 1;
        } else if (op == 1 and len > 0) {
            const index = testBounded(&state, len);
            const got = try list.delete(index);
            try std.testing.expectEqual(expected[index], got);
            var i = index;
            while (i + 1 < len) : (i += 1) expected[i] = expected[i + 1];
            len -= 1;
        } else if (op == 2) {
            list.reverse();
            var i: usize = 0;
            while (i < len / 2) : (i += 1) {
                const temp = expected[i];
                expected[i] = expected[len - 1 - i];
                expected[len - 1 - i] = temp;
            }
        } else if (op == 3 and len > 0) {
            const index = testBounded(&state, len);
            const got = if (index == 0)
                try list.deleteHead()
            else if (index == len - 1)
                try list.deleteTail()
            else
                try list.delete(index);
            try std.testing.expectEqual(expected[index], got);
            var i = index;
            while (i + 1 < len) : (i += 1) expected[i] = expected[i + 1];
            len -= 1;
        }

        try std.testing.expectEqual(len, list.len);
        var current = list.head;
        if (comptime doubly) {
            var previous = if (circular) list.tail else @as(@TypeOf(list.head), null);
            for (0..len) |i| {
                const node = current orelse return error.TestUnexpectedResult;
                try std.testing.expectEqual(expected[i], node.value);
                try std.testing.expectEqual(previous, node.prev);
                previous = current;
                current = node.next;
            }
        } else {
            for (0..len) |i| {
                const node = current orelse return error.TestUnexpectedResult;
                try std.testing.expectEqual(expected[i], node.value);
                current = node.next;
            }
        }

        if (len == 0) {
            try std.testing.expect(list.head == null);
            try std.testing.expect(list.tail == null);
            try testExpectErrorName("Empty", list.peekHead());
            try testExpectErrorName("Empty", list.peekTail());
        } else {
            try std.testing.expectEqual(expected[0], try list.peekHead());
            try std.testing.expectEqual(expected[len - 1], try list.peekTail());
            try std.testing.expectEqual(expected[len - 1], list.tail.?.value);
            if (circular) {
                try std.testing.expectEqual(list.head, current);
                try std.testing.expectEqual(list.head, list.tail.?.next);
                if (comptime doubly) try std.testing.expectEqual(list.tail, list.head.?.prev);
            } else {
                try std.testing.expect(current == null);
                try std.testing.expect(list.tail.?.next == null);
            }
        }

        if (comptime doubly) {
            var backward = list.tail;
            var index = len;
            for (0..len) |_| {
                const node = backward orelse return error.TestUnexpectedResult;
                index -= 1;
                try std.testing.expectEqual(expected[index], node.value);
                backward = node.prev;
            }
            try std.testing.expectEqual(@as(usize, 0), index);
            if (circular) {
                try std.testing.expectEqual(list.tail, backward);
            } else {
                try std.testing.expect(backward == null);
            }
        }
    }
}

test "LL: all implementations match the randomized reference sequence" {
    const cases = .{
        .{ .ListType = LL(i32, .S), .circular = false, .doubly = false },
        .{ .ListType = LL(i32, .D), .circular = false, .doubly = true },
        .{ .ListType = LL(i32, .SC), .circular = true, .doubly = false },
        .{ .ListType = LL(i32, .DC), .circular = true, .doubly = true },
    };
    const seeds = [_]u64{ 1234, 0x1357_9BDF, 0xFACE_CAFE };
    inline for (cases) |case| {
        for (seeds) |seed| {
            try testRunListModel(case.ListType, case.circular, case.doubly, seed, 20_000);
        }
    }
}

test "LL: deleting a middle SLL node unlinks it before free" {
    const L = LL(i32, .S);
    var values = [_]i32{ 10, 20, 30 };
    var list: L = undefined;
    try list.init(std.testing.allocator, values[0..values.len], values.len);
    defer list.free();

    const removed = try list.delete(1);
    try std.testing.expectEqual(@as(i32, 20), removed);
    try std.testing.expectEqual(@as(usize, 2), list.len);
    try std.testing.expectEqual(@as(i32, 10), list.head.?.value);
    try std.testing.expectEqual(@as(i32, 30), list.tail.?.value);
    try std.testing.expectEqual(list.tail, list.head.?.next);
    try std.testing.expect(list.tail.?.next == null);
}

test "LL: doubly linked variants preserve backward links under random mutation" {
    const cases = .{
        .{ .ListType = LL(i32, .D), .circular = false },
        .{ .ListType = LL(i32, .DC), .circular = true },
    };
    const seeds = [_]u64{ 9876, 0xBADC_0FFE, 0xC001_D00D };
    inline for (cases) |case| {
        for (seeds) |seed| {
            try testRunListModel(case.ListType, case.circular, true, seed, 25_000);
        }
    }
}

const TestListCollection = struct {
    values: [16]i32 = undefined,
    indices: [16]usize = undefined,
    len: usize = 0,
    stop_after: usize = 16,
};

fn testCollectListValue(value: i32, index: usize, context: *TestListCollection) bool {
    context.values[context.len] = value;
    context.indices[context.len] = index;
    context.len += 1;
    return context.len < context.stop_after;
}

fn testForEachOne(comptime ListType: type) !void {
    var values = [_]i32{ 4, 1, 9, 2 };
    var list: ListType = undefined;
    try list.init(std.testing.allocator, values[0..values.len], values.len);
    defer list.free();

    var collected = TestListCollection{};
    collected.stop_after = 2;
    list.forEach(testCollectListValue, &collected);
    try std.testing.expectEqual(@as(usize, 2), collected.len);
    try std.testing.expectEqual(@as(i32, 4), collected.values[0]);
    try std.testing.expectEqual(@as(i32, 1), collected.values[1]);
    try std.testing.expectEqual(@as(usize, 0), collected.indices[0]);
    try std.testing.expectEqual(@as(usize, 1), collected.indices[1]);
}

test "LL: forEach exposes value, index, context, and early stop for every variant" {
    inline for (.{
        LL(i32, .S),
        LL(i32, .D),
        LL(i32, .SC),
        LL(i32, .DC),
    }) |ListType| {
        try testForEachOne(ListType);
    }
}

fn testListSharedBoundaryOne(comptime ListType: type) !void {
    var values = [_]i32{ 10, 20, 30 };
    var list: ListType = undefined;
    try list.init(std.testing.allocator, values[0..values.len], values.len);
    defer list.free();

    try std.testing.expectEqual(@as(usize, 3), list.len);
    try std.testing.expectEqual(@as(i32, 10), try list.peekHead());
    try std.testing.expectEqual(@as(i32, 30), try list.peekTail());
    try testExpectErrorName("OutOfBound", list.insert(list.len + 1, 99));
    try testExpectErrorName("OutOfBound", list.delete(list.len));

    try std.testing.expectEqual(@as(i32, 10), try list.deleteHead());
    try std.testing.expectEqual(@as(i32, 30), try list.deleteTail());
    try std.testing.expectEqual(@as(usize, 1), list.len);
    try std.testing.expectEqual(@as(i32, 20), try list.peekHead());
    try std.testing.expectEqual(@as(i32, 20), try list.peekTail());

    try list.insertHead(5);
    try list.insertTail(25);
    try list.insert(1, 10);
    try std.testing.expectEqual(@as(usize, 4), list.len);
    try std.testing.expectEqual(@as(i32, 5), try list.peekHead());
    try std.testing.expectEqual(@as(i32, 25), try list.peekTail());

    list.reverse();
    try std.testing.expectEqual(@as(i32, 25), try list.peekHead());
    try std.testing.expectEqual(@as(i32, 5), try list.peekTail());
    list.reverse();
    try std.testing.expectEqual(@as(i32, 5), try list.peekHead());
    try std.testing.expectEqual(@as(i32, 25), try list.peekTail());

    _ = try list.delete(1);
    _ = try list.deleteHead();
    _ = try list.deleteTail();
    try std.testing.expectEqual(@as(usize, 1), list.len);
    _ = try list.delete(0);
    try std.testing.expectEqual(@as(usize, 0), list.len);
    try std.testing.expect(list.head == null);
    try std.testing.expect(list.tail == null);
    try testExpectErrorName("Empty", list.peekHead());
    try testExpectErrorName("Empty", list.peekTail());
    try testExpectErrorName("OutOfBound", list.delete(0));
    try testExpectErrorName("OutOfBound", list.deleteHead());
    // deleteTail on an empty list must report OutOfBound rather than underflowing len - 1.
    try testExpectErrorName("OutOfBound", list.deleteTail());
    list.reverse();
}

test "LL: common insert, delete, peek, reverse, and empty contracts for all variants" {
    inline for (.{
        LL(i32, .S),
        LL(i32, .D),
        LL(i32, .SC),
        LL(i32, .DC),
    }) |ListType| {
        try testListSharedBoundaryOne(ListType);
    }
}

fn testForEachFullAndEmptyOne(comptime ListType: type) !void {
    var list: ListType = undefined;
    try list.init(std.testing.allocator, null, 0);
    defer list.free();

    var collected = TestListCollection{};
    list.forEach(testCollectListValue, &collected);
    try std.testing.expectEqual(@as(usize, 0), collected.len);

    var values = [_]i32{ 8, 6, 7, 5, 3, 0, 9 };
    var populated: ListType = undefined;
    try populated.init(std.testing.allocator, values[0..values.len], values.len);
    defer populated.free();
    collected = .{};
    populated.forEach(testCollectListValue, &collected);
    try std.testing.expectEqual(values.len, collected.len);
    try std.testing.expectEqualSlices(i32, values[0..], collected.values[0..collected.len]);
    for (0..values.len) |i| try std.testing.expectEqual(i, collected.indices[i]);
}

test "LL: forEach visits all values and safely handles empty lists across implementations" {
    inline for (.{
        LL(i32, .S),
        LL(i32, .D),
        LL(i32, .SC),
        LL(i32, .DC),
    }) |ListType| {
        try testForEachFullAndEmptyOne(ListType);
    }
}

fn testListDeleteEveryPositionOne(
    comptime ListType: type,
    comptime circular: bool,
    comptime doubly: bool,
) !void {
    for (1..9) |initial_len| {
        for (0..initial_len) |delete_index| {
            var input: [8]i32 = undefined;
            for (0..initial_len) |i| input[i] = @intCast(i * 11 + 3);

            var list: ListType = undefined;
            try list.init(std.testing.allocator, input[0..initial_len], initial_len);
            defer list.free();

            const removed = try list.delete(delete_index);
            try std.testing.expectEqual(input[delete_index], removed);

            var expected: [8]i32 = undefined;
            var expected_len: usize = 0;
            for (0..initial_len) |i| {
                if (i == delete_index) continue;
                expected[expected_len] = input[i];
                expected_len += 1;
            }

            try std.testing.expectEqual(expected_len, list.len);
            var collected = TestListCollection{};
            list.forEach(testCollectListValue, &collected);
            try std.testing.expectEqual(expected_len, collected.len);
            try std.testing.expectEqualSlices(i32, expected[0..expected_len], collected.values[0..collected.len]);

            if (expected_len == 0) {
                try std.testing.expect(list.head == null);
                try std.testing.expect(list.tail == null);
                continue;
            }

            var current = list.head;
            var previous: @TypeOf(list.head) = if (circular) list.tail else null;
            for (0..expected_len) |i| {
                const node = current orelse return error.TestUnexpectedResult;
                try std.testing.expectEqual(expected[i], node.value);
                if (comptime doubly) try std.testing.expectEqual(previous, node.prev);
                previous = current;
                current = node.next;
            }

            if (comptime circular) {
                try std.testing.expectEqual(list.head, current);
                try std.testing.expectEqual(list.tail, previous);
                try std.testing.expectEqual(list.head, list.tail.?.next);
                if (comptime doubly) try std.testing.expectEqual(list.tail, list.head.?.prev);
            } else {
                try std.testing.expect(current == null);
                try std.testing.expectEqual(list.tail, previous);
                try std.testing.expect(list.tail.?.next == null);
                if (comptime doubly) {
                    try std.testing.expect(list.head.?.prev == null);
                    try std.testing.expect(list.tail.?.next == null);
                }
            }
        }
    }
}

test "LL: deletion at every position preserves values and structural invariants" {
    const cases = .{
        .{ .ListType = LL(i32, .S), .circular = false, .doubly = false },
        .{ .ListType = LL(i32, .D), .circular = false, .doubly = true },
        .{ .ListType = LL(i32, .SC), .circular = true, .doubly = false },
        .{ .ListType = LL(i32, .DC), .circular = true, .doubly = true },
    };
    inline for (cases) |case| {
        try testListDeleteEveryPositionOne(case.ListType, case.circular, case.doubly);
    }
}

fn testListInitAllocationScenario(comptime ListType: type, allocator: std.mem.Allocator) !void {
    var values = [_]i32{ 10, 20, 30, 40, 50, 60 };
    var list: ListType = undefined;
    list.init(allocator, values[0..values.len], values.len) catch |err| {
        if (err != error.OutOfMemory) return err;
        // A failed partial initialization must release every node; retry must work.
        try list.init(allocator, values[0..values.len], values.len);
        try std.testing.expectEqual(values.len, list.len);
        list.free();
        return err;
    };
    defer list.free();
    try std.testing.expectEqual(values.len, list.len);
    try std.testing.expectEqual(values[0], try list.peekHead());
    try std.testing.expectEqual(values[values.len - 1], try list.peekTail());
}

fn testSLLInitAllocationScenario(allocator: std.mem.Allocator) !void {
    try testListInitAllocationScenario(LL(i32, .S), allocator);
}
fn testDLLInitAllocationScenario(allocator: std.mem.Allocator) !void {
    try testListInitAllocationScenario(LL(i32, .D), allocator);
}
fn testSCLLInitAllocationScenario(allocator: std.mem.Allocator) !void {
    try testListInitAllocationScenario(LL(i32, .SC), allocator);
}
fn testDCLLInitAllocationScenario(allocator: std.mem.Allocator) !void {
    try testListInitAllocationScenario(LL(i32, .DC), allocator);
}

test "LL: all node allocations during initialization are failure-injected for every variant" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testSLLInitAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testDLLInitAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testSCLLInitAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testDCLLInitAllocationScenario, .{});
}

fn testListInitInputValidationOne(comptime ListType: type) !void {
    var input = [_]i32{ 1, 2 };
    var list: ListType = undefined;
    try testExpectErrorName("InvalidArgument", list.init(std.testing.allocator, null, 1));
    try testExpectErrorName("OutOfBound", list.init(std.testing.allocator, input[0..], input.len + 1));

    try list.init(std.testing.allocator, input[0..], input.len);
    defer list.free();
    try std.testing.expectEqual(input.len, list.len);
    try std.testing.expectEqual(@as(i32, 1), try list.peekHead());
    try std.testing.expectEqual(@as(i32, 2), try list.peekTail());
}

test "LL: all variants validate null and undersized initialization inputs" {
    inline for (.{
        LL(i32, .S),
        LL(i32, .D),
        LL(i32, .SC),
        LL(i32, .DC),
    }) |ListType| try testListInitInputValidationOne(ListType);
}

fn testListInsertAllocationScenario(comptime ListType: type, allocator: std.mem.Allocator) !void {
    var list: ListType = undefined;
    try list.init(allocator, null, 0);
    defer list.free();

    try list.insertTail(10);
    try list.insertTail(30);
    list.insert(1, 20) catch |err| {
        if (err != error.OutOfMemory) return err;
        try std.testing.expectEqual(@as(usize, 2), list.len);
        try std.testing.expectEqual(@as(i32, 10), try list.peekHead());
        try std.testing.expectEqual(@as(i32, 30), try list.peekTail());
        try list.insert(1, 20);
        try std.testing.expectEqual(@as(usize, 3), list.len);
        try std.testing.expectEqual(@as(i32, 20), try list.delete(1));
        return err;
    };
    try std.testing.expectEqual(@as(usize, 3), list.len);
    try std.testing.expectEqual(@as(i32, 20), try list.delete(1));
}

fn testSLLInsertAllocationScenario(allocator: std.mem.Allocator) !void {
    try testListInsertAllocationScenario(LL(i32, .S), allocator);
}
fn testDLLInsertAllocationScenario(allocator: std.mem.Allocator) !void {
    try testListInsertAllocationScenario(LL(i32, .D), allocator);
}
fn testSCLLInsertAllocationScenario(allocator: std.mem.Allocator) !void {
    try testListInsertAllocationScenario(LL(i32, .SC), allocator);
}
fn testDCLLInsertAllocationScenario(allocator: std.mem.Allocator) !void {
    try testListInsertAllocationScenario(LL(i32, .DC), allocator);
}

test "LL: failed insertion leaves every implementation unchanged and retryable" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testSLLInsertAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testDLLInsertAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testSCLLInsertAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testDCLLInsertAllocationScenario, .{});
}

pub fn Stack(comptime T: type, comptime imp: enum { Array, LL }, comptime n: usize) type {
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

// -----------------------------------------------------------------------------
// Stack tests.
// -----------------------------------------------------------------------------

fn testRunStack(comptime StackType: type, comptime fixed: bool, seed: u64) !void {
    var stack: StackType = undefined;
    if (comptime fixed) {
        stack.init();
    } else {
        try stack.init(std.testing.allocator);
    }
    defer stack.free();

    var expected: [10_000]i32 = undefined;
    var len: usize = 0;
    var state = seed;

    for (0..10_000) |_| {
        if (testBounded(&state, 2) == 0) {
            const value = testRandomI32(&state);
            const at_capacity = if (comptime fixed) len == 8 else false;
            if (at_capacity) {
                try testExpectErrorName("Overflow", stack.push(value));
            } else {
                try stack.push(value);
                expected[len] = value;
                len += 1;
            }
        } else if (len == 0) {
            try testExpectErrorName("Underflow", stack.pop());
        } else {
            const got = try stack.pop();
            len -= 1;
            try std.testing.expectEqual(expected[len], got);
        }

        if (len > 0) {
            try std.testing.expectEqual(expected[len - 1], try stack.peek());
        } else {
            try testExpectErrorName("Empty", stack.peek());
        }
    }
}

test "Stack: all implementations match a reference stack" {
    const cases = .{
        .{ .StackType = Stack(i32, .Array, 8), .fixed = true },
        .{ .StackType = Stack(i32, .LL, 0), .fixed = false },
    };
    const seeds = [_]u64{ 77, 0x7777_1234, 0xDEAD_BEEF };
    inline for (cases) |case| {
        for (seeds) |seed| {
            try testRunStack(case.StackType, case.fixed, seed);
        }
    }
}

fn testStackBoundaryOne(comptime StackType: type, comptime fixed: bool) !void {
    var stack: StackType = undefined;
    if (comptime fixed) {
        stack.init();
    } else {
        try stack.init(std.testing.allocator);
    }
    defer stack.free();

    try testExpectErrorName("Empty", stack.peek());
    try testExpectErrorName("Underflow", stack.pop());
    try stack.push(11);
    try stack.push(22);
    try stack.push(33);
    try std.testing.expectEqual(@as(i32, 33), try stack.peek());
    try std.testing.expectEqual(@as(i32, 33), try stack.pop());
    try std.testing.expectEqual(@as(i32, 22), try stack.pop());
    try stack.push(44);
    try std.testing.expectEqual(@as(i32, 44), try stack.peek());
    try std.testing.expectEqual(@as(i32, 44), try stack.pop());
    try std.testing.expectEqual(@as(i32, 11), try stack.pop());
    try testExpectErrorName("Underflow", stack.pop());
    try testExpectErrorName("Empty", stack.peek());
}

test "Stack: common LIFO and empty contracts for every implementation" {
    const cases = .{
        .{ .StackType = Stack(i32, .Array, 3), .fixed = true },
        .{ .StackType = Stack(i32, .LL, 0), .fixed = false },
    };
    inline for (cases) |case| try testStackBoundaryOne(case.StackType, case.fixed);
}

test "StackArray: overflow does not alter existing elements" {
    const S = Stack(i32, .Array, 3);
    var stack: S = undefined;
    stack.init();
    defer stack.free();
    try stack.push(1);
    try stack.push(2);
    try stack.push(3);
    try testExpectErrorName("Overflow", stack.push(4));
    try std.testing.expectEqual(@as(usize, 3), stack.len);
    try std.testing.expectEqual(@as(i32, 3), try stack.peek());
    try std.testing.expectEqual(@as(i32, 3), try stack.pop());
    try std.testing.expectEqual(@as(i32, 2), try stack.pop());
    try std.testing.expectEqual(@as(i32, 1), try stack.pop());
}

fn testStackLLAllocationScenario(allocator: std.mem.Allocator) !void {
    const S = Stack(i32, .LL, 0);
    var stack: S = undefined;
    try stack.init(allocator);
    defer stack.free();
    try stack.push(1);
    try stack.push(2);
    stack.push(3) catch |err| {
        if (err != error.OutOfMemory) return err;
        try std.testing.expectEqual(@as(usize, 2), stack.list.len);
        try std.testing.expectEqual(@as(i32, 2), try stack.peek());
        try stack.push(3);
        try std.testing.expectEqual(@as(i32, 3), try stack.peek());
        return err;
    };
    try std.testing.expectEqual(@as(i32, 3), try stack.peek());
}

test "StackLL: allocation failures during push are cleaned up" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testStackLLAllocationScenario, .{});
}

pub fn Queue(comptime T: type, comptime imp: enum { Array, LL, DE }, comptime n: usize) type {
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

// -----------------------------------------------------------------------------
// Queue and deque tests.
// -----------------------------------------------------------------------------

fn testQueueLen(comptime fixed: bool, queue: anytype) usize {
    if (comptime fixed) {
        return queue.len;
    }
    return queue.list.len;
}

fn testRunDeque(comptime QueueType: type, comptime fixed: bool, seed: u64) !void {
    var queue: QueueType = undefined;
    if (comptime fixed) {
        queue.init();
    } else {
        try queue.init(std.testing.allocator);
    }
    defer queue.free();

    var expected: [20_000]i32 = undefined;
    var len: usize = 0;
    var state = seed;

    for (0..20_000) |_| {
        const op = testBounded(&state, 6);
        if (op == 0 or op == 1) {
            const value = testRandomI32(&state);
            const at_capacity = if (comptime fixed) len == 7 else false;
            if (at_capacity) {
                try testExpectErrorName("Overflow", if (op == 0) queue.enqueueFront(value) else queue.enqueueRear(value));
            } else {
                if (op == 0) {
                    try queue.enqueueFront(value);
                    var i = len;
                    while (i > 0) : (i -= 1) expected[i] = expected[i - 1];
                    expected[0] = value;
                } else {
                    try queue.enqueueRear(value);
                    expected[len] = value;
                }
                len += 1;
            }
        } else if (op == 2 or op == 3) {
            if (len == 0) {
                if (op == 2) {
                    try testExpectErrorName("Underflow", queue.dequeueFront());
                } else {
                    try testExpectErrorName("Underflow", queue.dequeueRear());
                }
            } else if (op == 2) {
                try std.testing.expectEqual(expected[0], try queue.dequeueFront());
                var i: usize = 0;
                while (i + 1 < len) : (i += 1) expected[i] = expected[i + 1];
                len -= 1;
            } else {
                len -= 1;
                try std.testing.expectEqual(expected[len], try queue.dequeueRear());
            }
        } else if (len == 0) {
            try testExpectErrorName("Empty", queue.peekFront());
            try testExpectErrorName("Empty", queue.peekRear());
        } else {
            try std.testing.expectEqual(expected[0], try queue.peekFront());
            try std.testing.expectEqual(expected[len - 1], try queue.peekRear());
        }

        try std.testing.expectEqual(len, testQueueLen(fixed, &queue));
    }
}

test "Queue: all implementations match randomized front/rear operations" {
    const cases = .{
        .{ .QueueType = Queue(i32, .Array, 7), .fixed = true },
        .{ .QueueType = Queue(i32, .LL, 0), .fixed = false },
        .{ .QueueType = Queue(i32, .DE, 0), .fixed = false },
    };
    const seeds = [_]u64{ 455, 0x4550_1234, 0xFEED_FACE };
    inline for (cases) |case| {
        for (seeds) |seed| {
            try testRunDeque(case.QueueType, case.fixed, seed);
        }
    }
}

fn testQueueFifoAliasesOne(comptime QueueType: type, comptime fixed: bool) !void {
    var queue: QueueType = undefined;
    if (comptime fixed) {
        queue.init();
    } else {
        try queue.init(std.testing.allocator);
    }
    defer queue.free();

    try testExpectErrorName("Empty", queue.peek());
    try testExpectErrorName("Empty", queue.peekFront());
    try testExpectErrorName("Empty", queue.peekRear());
    try testExpectErrorName("Underflow", queue.dequeue());
    try testExpectErrorName("Underflow", queue.dequeueFront());
    try testExpectErrorName("Underflow", queue.dequeueRear());

    try queue.enqueue(10);
    try queue.enqueue(20);
    try queue.enqueueFront(5);
    try queue.enqueueRear(30);
    try std.testing.expectEqual(@as(i32, 5), try queue.peekFront());
    try std.testing.expectEqual(@as(i32, 30), try queue.peekRear());
    try std.testing.expectEqual(@as(i32, 5), try queue.dequeueFront());
    try std.testing.expectEqual(@as(i32, 30), try queue.dequeueRear());
    try std.testing.expectEqual(@as(i32, 10), try queue.peek());
    try std.testing.expectEqual(@as(i32, 10), try queue.dequeue());
    try std.testing.expectEqual(@as(i32, 20), try queue.dequeue());
    try testExpectErrorName("Underflow", queue.dequeue());
}

test "Queue: FIFO aliases retain front/rear behaviour for every implementation" {
    const cases = .{
        .{ .QueueType = Queue(i32, .Array, 4), .fixed = true },
        .{ .QueueType = Queue(i32, .LL, 0), .fixed = false },
        .{ .QueueType = Queue(i32, .DE, 0), .fixed = false },
    };
    inline for (cases) |case| try testQueueFifoAliasesOne(case.QueueType, case.fixed);
}

test "QueueArray: uses every slot and preserves order through wrap-around" {
    const Q = Queue(i32, .Array, 4);
    var queue: Q = undefined;
    queue.init();
    defer queue.free();

    try queue.enqueueRear(1);
    try queue.enqueueRear(2);
    try queue.enqueueRear(3);
    try queue.enqueueRear(4);
    try testExpectErrorName("Overflow", queue.enqueueRear(5));
    try testExpectErrorName("Overflow", queue.enqueueFront(0));
    try std.testing.expectEqual(@as(usize, 4), queue.len);

    try std.testing.expectEqual(@as(i32, 1), try queue.dequeueFront());
    try std.testing.expectEqual(@as(i32, 4), try queue.dequeueRear());
    try queue.enqueueFront(0);
    try queue.enqueueRear(5);
    try std.testing.expectEqual(@as(i32, 0), try queue.dequeueFront());
    try std.testing.expectEqual(@as(i32, 2), try queue.dequeueFront());
    try std.testing.expectEqual(@as(i32, 3), try queue.dequeueFront());
    try std.testing.expectEqual(@as(i32, 5), try queue.dequeueFront());
    try testExpectErrorName("Underflow", queue.dequeueFront());
}

fn testQueueLinkedAllocationScenario(comptime QueueType: type, allocator: std.mem.Allocator) !void {
    var queue: QueueType = undefined;
    try queue.init(allocator);
    defer queue.free();

    try queue.enqueueRear(10);
    try queue.enqueueRear(20);
    queue.enqueueFront(5) catch |err| {
        if (err != error.OutOfMemory) return err;
        try std.testing.expectEqual(@as(i32, 10), try queue.peekFront());
        try std.testing.expectEqual(@as(i32, 20), try queue.peekRear());
        try queue.enqueueFront(5);
        try std.testing.expectEqual(@as(i32, 5), try queue.peekFront());
        try std.testing.expectEqual(@as(i32, 20), try queue.peekRear());
        return err;
    };
    try std.testing.expectEqual(@as(i32, 5), try queue.peekFront());
    try std.testing.expectEqual(@as(i32, 20), try queue.peekRear());
}

fn testQueueLLAllocationScenario(allocator: std.mem.Allocator) !void {
    try testQueueLinkedAllocationScenario(Queue(i32, .LL, 0), allocator);
}
fn testQueueDEAllocationScenario(allocator: std.mem.Allocator) !void {
    try testQueueLinkedAllocationScenario(Queue(i32, .DE, 0), allocator);
}

test "Queue: allocation failure during LL and DE insertion is retryable" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testQueueLLAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testQueueDEAllocationScenario, .{});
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

// -----------------------------------------------------------------------------
// Graph tests.
// -----------------------------------------------------------------------------
// Porting notes: the C graph API uses signed int weights and -1 sentinels for
// missing node/neighbor/degree queries. This Zig API currently uses usize
// weights and usize sentinels (numNodes for missing indices, 0 for missing
// degree queries). Negative C weights therefore cannot be represented here;
// the tests below cover the full currently exposed Zig contract and keep these
// API differences explicit rather than silently pretending they are identical.

const TestNoEdge = USIZE_MAX;

fn testExpectDuplicateGraphNodesRejected(
    comptime GraphType: type,
    allocator: std.mem.Allocator,
    nodes: anytype,
) !void {
    var graph: GraphType = undefined;
    graph.init(allocator, nodes, nodes.len) catch |err| {
        try std.testing.expectEqualStrings("InvalidArgument", @errorName(err));
        return;
    };
    graph.free();
    return error.DuplicateNodesAccepted;
}

fn testVerifyCopyEmpty(comptime MatrixGraph: type, comptime ListGraph: type, matrix: *MatrixGraph, list: *ListGraph) !void {
    var matrix_copy: MatrixGraph = undefined;
    try matrix.copyEmpty(&matrix_copy);
    defer matrix_copy.free();

    var list_copy: ListGraph = undefined;
    try list.copyEmpty(&list_copy);
    defer list_copy.free();

    try std.testing.expectEqual(matrix.numNodes(), matrix_copy.numNodes());
    try std.testing.expectEqual(list.numNodes(), list_copy.numNodes());
    try std.testing.expectEqual(@as(usize, 0), matrix_copy.numEdges());
    try std.testing.expectEqual(@as(usize, 0), list_copy.numEdges());
    for (0..8) |node| {
        const value: i32 = @intCast(node);
        try std.testing.expectEqual(matrix.nodeIndex(value), matrix_copy.nodeIndex(value));
        try std.testing.expectEqual(list.nodeIndex(value), list_copy.nodeIndex(value));
    }
    // A copy owns its own node set; mutating it must not mutate the source.
    try matrix_copy.addNode(99);
    try list_copy.addNode(99);
    try std.testing.expectEqual(matrix.numNodes() + 1, matrix_copy.numNodes());
    try std.testing.expectEqual(list.numNodes() + 1, list_copy.numNodes());
}

fn testRunGraphFuzz(comptime directed: u1, seed: u64) !void {
    const MatrixGraph = Graph(i32, directed, .Matrix, testCmpI32);
    const ListGraph = Graph(i32, directed, .List, testCmpI32);
    const NodeCount = 8;

    var matrix: MatrixGraph = undefined;
    try matrix.init(std.testing.allocator, null, 0);
    defer matrix.free();

    var list: ListGraph = undefined;
    try list.init(std.testing.allocator, null, 0);
    defer list.free();

    var alive: [NodeCount]bool = @splat(false);
    // Graph node vectors append new nodes and use swap-remove on deletion.
    // Track that order independently so nodeIndex() is checked after every mutation.
    var node_order: [NodeCount]usize = undefined;
    var node_len: usize = 0;
    var weights: [NodeCount][NodeCount]usize = undefined;
    for (0..NodeCount) |i| {
        for (0..NodeCount) |j| weights[i][j] = TestNoEdge;
    }

    var state: u64 = seed + @as(u64, directed);
    for (0..15_000) |_| {
        const op = testBounded(&state, 4);
        const a = testBounded(&state, NodeCount);
        const b = testBounded(&state, NodeCount);
        const weight = testBounded(&state, 31);

        if (op == 0) {
            try matrix.addNode(@intCast(a));
            try list.addNode(@intCast(a));
            if (!alive[a]) {
                alive[a] = true;
                node_order[node_len] = a;
                node_len += 1;
                for (0..NodeCount) |k| {
                    weights[a][k] = TestNoEdge;
                    weights[k][a] = TestNoEdge;
                }
            }
        } else if (op == 1) {
            try matrix.removeNode(@intCast(a));
            try list.removeNode(@intCast(a));
            if (alive[a]) {
                alive[a] = false;
                var removed_index: usize = 0;
                while (node_order[removed_index] != a) : (removed_index += 1) {}
                node_len -= 1;
                node_order[removed_index] = node_order[node_len];
                for (0..NodeCount) |k| {
                    weights[a][k] = TestNoEdge;
                    weights[k][a] = TestNoEdge;
                }
            }
        } else if (op == 2) {
            if (alive[a] and alive[b]) {
                try matrix.addEdge(@intCast(a), @intCast(b), weight);
                try list.addEdge(@intCast(a), @intCast(b), weight);
                if (weight < weights[a][b]) {
                    weights[a][b] = weight;
                    if (directed == 0) weights[b][a] = weight;
                }
            } else {
                try testExpectErrorName("InvalidArgument", matrix.addEdge(@intCast(a), @intCast(b), weight));
                try testExpectErrorName("InvalidArgument", list.addEdge(@intCast(a), @intCast(b), weight));
            }
        } else if (op == 3) {
            if (alive[a] and alive[b]) {
                try matrix.removeEdge(@intCast(a), @intCast(b));
                try list.removeEdge(@intCast(a), @intCast(b));
                weights[a][b] = TestNoEdge;
                if (directed == 0) weights[b][a] = TestNoEdge;
            } else {
                try testExpectErrorName("InvalidArgument", matrix.removeEdge(@intCast(a), @intCast(b)));
                try testExpectErrorName("InvalidArgument", list.removeEdge(@intCast(a), @intCast(b)));
            }
        }

        const expected_nodes = node_len;
        var expected_edges: usize = 0;
        for (0..NodeCount) |i| {
            for (0..NodeCount) |j| {
                if (weights[i][j] != TestNoEdge and (directed != 0 or i <= j)) {
                    expected_edges += 1;
                }
            }
        }

        try std.testing.expectEqual(expected_nodes, matrix.numNodes());
        try std.testing.expectEqual(expected_nodes, list.numNodes());
        try std.testing.expectEqual(expected_edges, matrix.numEdges());
        try std.testing.expectEqual(expected_edges, list.numEdges());

        // Check node order/index equivalence, including nodes moved by swap-remove.
        for (0..NodeCount) |i| {
            const expected_index = blk: {
                for (0..node_len) |index| {
                    if (node_order[index] == i) break :blk index;
                }
                break :blk node_len;
            };
            try std.testing.expectEqual(expected_index, matrix.nodeIndex(@intCast(i)));
            try std.testing.expectEqual(expected_index, list.nodeIndex(@intCast(i)));
        }

        // Check every pair, including removed source nodes, has the modeled weight.
        for (0..NodeCount) |i| {
            for (0..NodeCount) |j| {
                try std.testing.expectEqual(weights[i][j], matrix.edgeWeight(@intCast(i), @intCast(j)));
                try std.testing.expectEqual(weights[i][j], list.edgeWeight(@intCast(i), @intCast(j)));
            }
        }

        for (0..NodeCount) |i| {
            if (!alive[i]) {
                try std.testing.expectEqual(@as(usize, 0), matrix.outDegree(@intCast(i)));
                try std.testing.expectEqual(@as(usize, 0), list.outDegree(@intCast(i)));
                try std.testing.expectEqual(@as(usize, 0), matrix.inDegree(@intCast(i)));
                try std.testing.expectEqual(@as(usize, 0), list.inDegree(@intCast(i)));
                try std.testing.expectEqual(@as(usize, 0), matrix.degree(@intCast(i)));
                try std.testing.expectEqual(@as(usize, 0), list.degree(@intCast(i)));
                continue;
            }
            var out_degree: usize = 0;
            var in_degree: usize = 0;
            for (0..NodeCount) |j| {
                if (weights[i][j] != TestNoEdge) out_degree += 1;
                if (weights[j][i] != TestNoEdge) in_degree += 1;
            }
            try std.testing.expectEqual(out_degree, matrix.outDegree(@intCast(i)));
            try std.testing.expectEqual(out_degree, list.outDegree(@intCast(i)));
            try std.testing.expectEqual(in_degree, matrix.inDegree(@intCast(i)));
            try std.testing.expectEqual(in_degree, list.inDegree(@intCast(i)));
            const expected_degree = if (directed == 0) out_degree else out_degree + in_degree;
            try std.testing.expectEqual(expected_degree, matrix.degree(@intCast(i)));
            try std.testing.expectEqual(expected_degree, list.degree(@intCast(i)));
        }
    }
}

test "Graph: Matrix and List match the reference model for both directions and multiple seeds" {
    const seeds = [_]u64{ 999, 0x1234_5678, 0xA5A5_5A5A };
    inline for (.{ @as(u1, 0), @as(u1, 1) }) |directed| {
        for (seeds) |seed| {
            try testRunGraphFuzz(directed, seed);
        }
    }
}

test "Graph: direction query matches all representation/direction configurations" {
    const cases = .{
        .{ .GraphType = Graph(i32, 1, .Matrix, testCmpI32), .expected = true },
        .{ .GraphType = Graph(i32, 1, .List, testCmpI32), .expected = true },
        .{ .GraphType = Graph(i32, 0, .Matrix, testCmpI32), .expected = false },
        .{ .GraphType = Graph(i32, 0, .List, testCmpI32), .expected = false },
    };
    var nodes = [_]i32{1};
    inline for (cases) |case| {
        const GraphType = case.GraphType;
        var graph: GraphType = undefined;
        try graph.init(std.testing.allocator, nodes[0..], nodes.len);
        defer graph.free();
        try std.testing.expectEqual(case.expected, graph.isDirected());
    }
}

test "Graph: duplicate string keys are rejected by every representation and direction" {
    var duplicates = [_][]const u8{ "same", "same" };
    inline for (.{
        Graph([]const u8, 1, .Matrix, testCmpString),
        Graph([]const u8, 1, .List, testCmpString),
        Graph([]const u8, 0, .Matrix, testCmpString),
        Graph([]const u8, 0, .List, testCmpString),
    }) |GraphType| {
        try testExpectDuplicateGraphNodesRejected(GraphType, std.testing.allocator, duplicates[0..]);
    }
}

fn testStringGraphContentOne(comptime GraphType: type, comptime directed: bool) !void {
    var nodes = [_][]const u8{ "alpha", "beta", "gamma" };
    // Use a distinct buffer to prove that lookup is by contents, not pointer identity.
    const alpha_buffer = [_]u8{ 'a', 'l', 'p', 'h', 'a' };
    const alpha_alias: []const u8 = alpha_buffer[0..];

    var graph: GraphType = undefined;
    try graph.init(std.testing.allocator, nodes[0..], nodes.len);
    defer graph.free();

    try graph.addEdge(alpha_alias, "beta", 7);
    try graph.addEdge("alpha", "beta", 4);
    try graph.addEdge(alpha_alias, "gamma", 2);
    try graph.addNode(alpha_alias);

    try std.testing.expectEqual(@as(usize, 3), graph.numNodes());
    try std.testing.expectEqual(@as(usize, 4), graph.edgeWeight(alpha_alias, "beta"));
    try std.testing.expectEqual(@as(usize, 2), graph.edgeWeight("alpha", "gamma"));
    try std.testing.expectEqual(@as(usize, 2), graph.numEdges());
    if (directed) {
        try std.testing.expectEqual(TestNoEdge, graph.edgeWeight("beta", alpha_alias));
    } else {
        try std.testing.expectEqual(@as(usize, 4), graph.edgeWeight("beta", alpha_alias));
    }
    try std.testing.expectEqual(@as(usize, 0), graph.nodeIndex(alpha_alias));
    try std.testing.expectEqual(@as(usize, 1), graph.neighbor(alpha_alias, 0));
    try std.testing.expectEqual(@as(usize, 2), graph.neighbor("alpha", 1));

    try graph.removeNode(alpha_alias);
    try std.testing.expectEqual(@as(usize, 2), graph.numNodes());
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight("alpha", "beta"));
    try std.testing.expectEqual(@as(usize, 0), graph.nodeIndex("gamma"));
}

test "Graph: string content comparison works for every representation and direction" {
    const cases = .{
        .{ .GraphType = Graph([]const u8, 1, .Matrix, testCmpString), .directed = true },
        .{ .GraphType = Graph([]const u8, 1, .List, testCmpString), .directed = true },
        .{ .GraphType = Graph([]const u8, 0, .Matrix, testCmpString), .directed = false },
        .{ .GraphType = Graph([]const u8, 0, .List, testCmpString), .directed = false },
    };
    inline for (cases) |case| try testStringGraphContentOne(case.GraphType, case.directed);
}

fn testGraphInvalidEndpointsOne(comptime GraphType: type) !void {
    var nodes = [_]i32{ 1, 2 };
    var graph: GraphType = undefined;
    try graph.init(std.testing.allocator, nodes[0..], nodes.len);
    defer graph.free();

    try testExpectErrorName("InvalidArgument", graph.addEdge(1, 99, 4));
    try testExpectErrorName("InvalidArgument", graph.addEdge(99, 1, 4));
    try testExpectErrorName("InvalidArgument", graph.addEdge(99, 100, 4));
    try testExpectErrorName("InvalidArgument", graph.removeEdge(1, 99));
    try testExpectErrorName("InvalidArgument", graph.removeEdge(99, 1));
    try testExpectErrorName("InvalidArgument", graph.addEdge(1, 2, TestNoEdge));
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());

    try graph.addEdge(1, 2, 4);
    try testExpectErrorName("InvalidArgument", graph.addEdge(1, 99, 3));
    try testExpectErrorName("InvalidArgument", graph.removeEdge(2, 99));
    try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 4), graph.edgeWeight(1, 2));
}

test "Graph: invalid endpoints and reserved weights return InvalidArgument for all variants" {
    inline for (.{
        Graph(i32, 1, .Matrix, testCmpI32),
        Graph(i32, 1, .List, testCmpI32),
        Graph(i32, 0, .Matrix, testCmpI32),
        Graph(i32, 0, .List, testCmpI32),
    }) |GraphType| {
        try testGraphInvalidEndpointsOne(GraphType);
    }
}

fn testGraphCopyEmptyPair(comptime directed: u1) !void {
    const MatrixGraph = Graph(i32, directed, .Matrix, testCmpI32);
    const ListGraph = Graph(i32, directed, .List, testCmpI32);
    var nodes = [_]i32{ 0, 1, 2, 3, 4, 5, 6, 7 };

    var matrix: MatrixGraph = undefined;
    try matrix.init(std.testing.allocator, nodes[0..], nodes.len);
    defer matrix.free();
    var list: ListGraph = undefined;
    try list.init(std.testing.allocator, nodes[0..], nodes.len);
    defer list.free();

    try matrix.addEdge(0, 1, 4);
    try matrix.addEdge(2, 3, 7);
    try list.addEdge(0, 1, 4);
    try list.addEdge(2, 3, 7);

    try testVerifyCopyEmpty(MatrixGraph, ListGraph, &matrix, &list);
    try std.testing.expectEqual(@as(usize, 2), matrix.numEdges());
    try std.testing.expectEqual(@as(usize, 2), list.numEdges());
}

test "Graph: copyEmpty copies every node but no edges for both representations and directions" {
    inline for (.{ @as(u1, 0), @as(u1, 1) }) |directed| {
        try testGraphCopyEmptyPair(directed);
    }
}

fn testGraphSharedContractOne(comptime GraphType: type, comptime directed: bool) !void {
    var nodes = [_]i32{ 10, 20, 30, 40 };
    var graph: GraphType = undefined;
    try graph.init(std.testing.allocator, nodes[0..nodes.len], nodes.len);
    defer graph.free();

    try std.testing.expectEqual(@as(usize, 4), graph.numNodes());
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 0), graph.outDegree(10));
    try std.testing.expectEqual(@as(usize, 0), graph.inDegree(10));
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(10, 20));

    // Duplicate nodes are a no-op; removing an absent node is also a no-op.
    try graph.addNode(10);
    try graph.removeNode(999);
    try std.testing.expectEqual(@as(usize, 4), graph.numNodes());

    // Duplicate edges retain the minimum weight, including equal/larger re-additions.
    try graph.addEdge(10, 20, 9);
    try graph.addEdge(10, 20, 3);
    try graph.addEdge(10, 20, 7);
    try graph.addEdge(10, 30, 2);
    try graph.addEdge(20, 20, 1);
    try std.testing.expectEqual(@as(usize, 3), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 3), graph.edgeWeight(10, 20));
    try std.testing.expectEqual(@as(usize, 2), graph.edgeWeight(10, 30));
    try std.testing.expectEqual(@as(usize, 1), graph.edgeWeight(20, 20));

    if (directed) {
        try std.testing.expectEqual(@as(usize, 2), graph.outDegree(10));
        try std.testing.expectEqual(@as(usize, 1), graph.outDegree(20));
        try std.testing.expectEqual(@as(usize, 0), graph.outDegree(30));
        try std.testing.expectEqual(@as(usize, 0), graph.inDegree(10));
        try std.testing.expectEqual(@as(usize, 2), graph.inDegree(20));
        try std.testing.expectEqual(@as(usize, 1), graph.inDegree(30));
        try std.testing.expectEqual(@as(usize, 3), graph.degree(20));
    } else {
        try std.testing.expectEqual(@as(usize, 2), graph.outDegree(10));
        try std.testing.expectEqual(@as(usize, 2), graph.outDegree(20));
        try std.testing.expectEqual(@as(usize, 1), graph.outDegree(30));
        try std.testing.expectEqual(@as(usize, 2), graph.inDegree(10));
        try std.testing.expectEqual(@as(usize, 2), graph.inDegree(20));
        try std.testing.expectEqual(@as(usize, 1), graph.inDegree(30));
        try std.testing.expectEqual(@as(usize, 2), graph.degree(20));
    }

    // Removing a missing edge is idempotent.
    try graph.removeEdge(10, 40);
    try std.testing.expectEqual(@as(usize, 3), graph.numEdges());

    try graph.removeEdge(10, 20);
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(10, 20));
    if (!directed) try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(20, 10));
    try std.testing.expectEqual(@as(usize, 2), graph.numEdges());

    // Removing a node removes every incident edge, but preserves an unrelated self-loop.
    try graph.removeNode(10);
    try std.testing.expectEqual(@as(usize, 3), graph.numNodes());
    try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 1), graph.edgeWeight(20, 20));
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(10, 20));

    // Re-adding a removed node creates a fresh isolated node.
    try graph.addNode(10);
    try std.testing.expectEqual(@as(usize, 4), graph.numNodes());
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(10, 20));
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(10, 10));
    try std.testing.expectEqual(@as(usize, 0), graph.outDegree(10));

    // This Zig API uses usize sentinels for absent-node degrees/neighbors.
    // The original C API used -1; this is a documented API-level difference.
    try std.testing.expectEqual(@as(usize, 0), graph.outDegree(999));
    try std.testing.expectEqual(@as(usize, 0), graph.inDegree(999));
    try std.testing.expectEqual(@as(usize, 0), graph.degree(999));
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(999, 10));
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(10, 999));
    try std.testing.expectEqual(graph.numNodes(), graph.neighbor(999, 0));
    try std.testing.expectEqual(graph.numNodes(), graph.neighbor(10, 0));
}

test "Graph: shared graph contract across Matrix/List and directed/undirected variants" {
    const cases = .{
        .{ .GraphType = Graph(i32, 1, .Matrix, testCmpI32), .directed = true },
        .{ .GraphType = Graph(i32, 1, .List, testCmpI32), .directed = true },
        .{ .GraphType = Graph(i32, 0, .Matrix, testCmpI32), .directed = false },
        .{ .GraphType = Graph(i32, 0, .List, testCmpI32), .directed = false },
    };
    inline for (cases) |case| try testGraphSharedContractOne(case.GraphType, case.directed);
}

fn testGraphEmptyTransitionsOne(comptime GraphType: type) !void {
    var graph: GraphType = undefined;
    try graph.init(std.testing.allocator, null, 0);
    defer graph.free();

    try std.testing.expectEqual(@as(usize, 0), graph.numNodes());
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());
    try testExpectErrorName("InvalidArgument", graph.addEdge(7, 7, 1));

    try graph.addNode(7);
    try std.testing.expectEqual(@as(usize, 1), graph.numNodes());
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());
    try graph.addEdge(7, 7, 5);
    try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 5), graph.edgeWeight(7, 7));
    try std.testing.expectEqual(@as(usize, 1), graph.outDegree(7));
    try std.testing.expectEqual(@as(usize, 1), graph.inDegree(7));
    try std.testing.expectEqual(@as(usize, if (graph.isDirected()) 2 else 1), graph.degree(7));

    try graph.removeEdge(7, 7);
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 0), graph.outDegree(7));
    try std.testing.expectEqual(@as(usize, 0), graph.inDegree(7));
    try graph.removeNode(7);
    try std.testing.expectEqual(@as(usize, 0), graph.numNodes());
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());

    try graph.addNode(9);
    try std.testing.expectEqual(@as(usize, 1), graph.numNodes());
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(9, 9));
    try std.testing.expectEqual(graph.numNodes(), graph.neighbor(9, 0));
}

test "Graph: empty initialization and repeated single-node lifecycles across all variants" {
    inline for (.{
        Graph(i32, 1, .Matrix, testCmpI32),
        Graph(i32, 1, .List, testCmpI32),
        Graph(i32, 0, .Matrix, testCmpI32),
        Graph(i32, 0, .List, testCmpI32),
    }) |GraphType| try testGraphEmptyTransitionsOne(GraphType);
}

fn testGraphZeroWeightOne(comptime GraphType: type, comptime directed: bool) !void {
    var nodes = [_]i32{ 1, 2 };
    var graph: GraphType = undefined;
    try graph.init(std.testing.allocator, nodes[0..], nodes.len);
    defer graph.free();

    try graph.addEdge(1, 2, 0);
    try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 0), graph.edgeWeight(1, 2));
    if (!directed) try std.testing.expectEqual(@as(usize, 0), graph.edgeWeight(2, 1));
    try std.testing.expectEqual(@as(usize, 1), graph.outDegree(1));
    try std.testing.expectEqual(@as(usize, 1), graph.inDegree(2));

    try graph.addEdge(1, 2, 0);
    try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
    try graph.removeEdge(1, 2);
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(1, 2));
    if (!directed) try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(2, 1));
}

test "Graph: zero is a valid edge weight for every representation and direction" {
    const cases = .{
        .{ .GraphType = Graph(i32, 1, .Matrix, testCmpI32), .directed = true },
        .{ .GraphType = Graph(i32, 1, .List, testCmpI32), .directed = true },
        .{ .GraphType = Graph(i32, 0, .Matrix, testCmpI32), .directed = false },
        .{ .GraphType = Graph(i32, 0, .List, testCmpI32), .directed = false },
    };
    inline for (cases) |case| try testGraphZeroWeightOne(case.GraphType, case.directed);
}

fn testGraphMaximumWeightOne(comptime GraphType: type, comptime directed: bool) !void {
    var nodes = [_]i32{ 1, 2 };
    var graph: GraphType = undefined;
    try graph.init(std.testing.allocator, nodes[0..], nodes.len);
    defer graph.free();

    const maximum_valid = USIZE_MAX - 1;
    try graph.addEdge(1, 2, maximum_valid);
    try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
    try std.testing.expectEqual(maximum_valid, graph.edgeWeight(1, 2));
    if (!directed) try std.testing.expectEqual(maximum_valid, graph.edgeWeight(2, 1));

    try testExpectErrorName("InvalidArgument", graph.addEdge(1, 2, USIZE_MAX));
    try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
    try std.testing.expectEqual(maximum_valid, graph.edgeWeight(1, 2));
}

test "Graph: maximum representable edge weight is valid and no-edge sentinel is rejected" {
    const cases = .{
        .{ .GraphType = Graph(i32, 1, .Matrix, testCmpI32), .directed = true },
        .{ .GraphType = Graph(i32, 1, .List, testCmpI32), .directed = true },
        .{ .GraphType = Graph(i32, 0, .Matrix, testCmpI32), .directed = false },
        .{ .GraphType = Graph(i32, 0, .List, testCmpI32), .directed = false },
    };
    inline for (cases) |case| try testGraphMaximumWeightOne(case.GraphType, case.directed);
}

fn testGraphDefaultComparatorOne(comptime GraphType: type, comptime directed: bool) !void {
    var nodes = [_]i64{ 30, -10, 5 };
    var graph: GraphType = undefined;
    try graph.init(std.testing.allocator, nodes[0..], nodes.len);
    defer graph.free();

    try graph.addEdge(-10, 30, 6);
    try std.testing.expectEqual(@as(usize, 0), graph.nodeIndex(30));
    try std.testing.expectEqual(@as(usize, 1), graph.nodeIndex(-10));
    try std.testing.expectEqual(@as(usize, 6), graph.edgeWeight(-10, 30));
    if (!directed) try std.testing.expectEqual(@as(usize, 6), graph.edgeWeight(30, -10));
    try graph.addNode(-10);
    try std.testing.expectEqual(@as(usize, 3), graph.numNodes());
    try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
}

test "Graph: default numeric comparator supports integer node keys in every variant" {
    const cases = .{
        .{ .GraphType = Graph(i64, 1, .Matrix, null), .directed = true },
        .{ .GraphType = Graph(i64, 1, .List, null), .directed = true },
        .{ .GraphType = Graph(i64, 0, .Matrix, null), .directed = false },
        .{ .GraphType = Graph(i64, 0, .List, null), .directed = false },
    };
    inline for (cases) |case| try testGraphDefaultComparatorOne(case.GraphType, case.directed);
}

fn testGraphInitInputValidationOne(comptime GraphType: type) !void {
    var nodes = [_]i32{ 1, 2 };
    var graph: GraphType = undefined;
    try testExpectErrorName("InvalidArgument", graph.init(std.testing.allocator, null, 1));
    try testExpectErrorName("OutOfBound", graph.init(std.testing.allocator, nodes[0..], nodes.len + 1));

    try graph.init(std.testing.allocator, nodes[0..], nodes.len);
    defer graph.free();
    try std.testing.expectEqual(nodes.len, graph.numNodes());
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());
}

test "Graph: all variants validate null and undersized node arrays" {
    inline for (.{
        Graph(i32, 1, .Matrix, testCmpI32),
        Graph(i32, 1, .List, testCmpI32),
        Graph(i32, 0, .Matrix, testCmpI32),
        Graph(i32, 0, .List, testCmpI32),
    }) |GraphType| try testGraphInitInputValidationOne(GraphType);
}

fn testGraphCapacityGrowthOne(comptime GraphType: type) !void {
    var graph: GraphType = undefined;
    try graph.init(std.testing.allocator, null, 0);
    defer graph.free();

    for (0..40) |i| try graph.addNode(@intCast(i * 3 + 1));
    try std.testing.expectEqual(@as(usize, 40), graph.numNodes());
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());
    for (0..40) |i| {
        const value: i32 = @intCast(i * 3 + 1);
        try std.testing.expectEqual(i, graph.nodeIndex(value));
    }

    try graph.addEdge(1, 118, 77);
    try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 77), graph.edgeWeight(1, 118));

    // Removing a middle node uses swap-remove; the last node moves into its index.
    try graph.removeNode(31);
    try std.testing.expectEqual(@as(usize, 39), graph.numNodes());
    try std.testing.expectEqual(@as(usize, 77), graph.edgeWeight(1, 118));
    try std.testing.expectEqual(@as(usize, 10), graph.nodeIndex(118));
}

test "Graph: Matrix/List node and row capacity growth beyond the initial capacity" {
    inline for (.{
        Graph(i32, 1, .Matrix, testCmpI32),
        Graph(i32, 1, .List, testCmpI32),
        Graph(i32, 0, .Matrix, testCmpI32),
        Graph(i32, 0, .List, testCmpI32),
    }) |GraphType| try testGraphCapacityGrowthOne(GraphType);
}

fn testGraphLargeInitialNodeSetOne(comptime GraphType: type) !void {
    var nodes = [_]i32{ 91, 12, 74, 35, 56, 27, 18, 89, 40, 61, 32, 83, 24 };
    var graph: GraphType = undefined;
    try graph.init(std.testing.allocator, nodes[0..], nodes.len);
    defer graph.free();

    try std.testing.expectEqual(nodes.len, graph.numNodes());
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());
    for (nodes, 0..) |node, index| {
        try std.testing.expectEqual(index, graph.nodeIndex(node));
    }
    for (nodes) |node| {
        try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(node, node));
        try std.testing.expectEqual(@as(usize, 0), graph.outDegree(node));
        try std.testing.expectEqual(@as(usize, 0), graph.inDegree(node));
    }
}

test "Graph: initial node slices larger than Vector minimum capacity are copied completely" {
    inline for (.{
        Graph(i32, 1, .Matrix, testCmpI32),
        Graph(i32, 1, .List, testCmpI32),
        Graph(i32, 0, .Matrix, testCmpI32),
        Graph(i32, 0, .List, testCmpI32),
    }) |GraphType| try testGraphLargeInitialNodeSetOne(GraphType);
}

test "GraphMatrix: neighbors are enumerated by node index" {
    const G = Graph(i32, 1, .Matrix, testCmpI32);
    var nodes = [_]i32{ 10, 20, 30, 40 };
    var graph: G = undefined;
    try graph.init(std.testing.allocator, nodes[0..], nodes.len);
    defer graph.free();

    try graph.addEdge(10, 30, 1);
    try graph.addEdge(10, 20, 1);
    try std.testing.expectEqual(@as(usize, 1), graph.neighbor(10, 0));
    try std.testing.expectEqual(@as(usize, 2), graph.neighbor(10, 1));
}

test "GraphList: neighbors preserve edge insertion order" {
    const G = Graph(i32, 1, .List, testCmpI32);
    var nodes = [_]i32{ 10, 20, 30, 40 };
    var graph: G = undefined;
    try graph.init(std.testing.allocator, nodes[0..], nodes.len);
    defer graph.free();

    try graph.addEdge(10, 30, 1);
    try graph.addEdge(10, 20, 1);
    try std.testing.expectEqual(@as(usize, 2), graph.neighbor(10, 0));
    try std.testing.expectEqual(@as(usize, 1), graph.neighbor(10, 1));
}

fn testGraphInitAllocationScenario(comptime GraphType: type, allocator: std.mem.Allocator) !void {
    var nodes = [_]i32{ 0, 1, 2, 3, 4, 5, 6, 7 };
    var graph: GraphType = undefined;
    graph.init(allocator, nodes[0..nodes.len], nodes.len) catch |err| {
        if (err != error.OutOfMemory) return err;
        var retry: GraphType = undefined;
        try retry.init(allocator, nodes[0..nodes.len], nodes.len);
        defer retry.free();
        try std.testing.expectEqual(nodes.len, retry.numNodes());
        try std.testing.expectEqual(@as(usize, 0), retry.numEdges());
        return err;
    };
    defer graph.free();
    try std.testing.expectEqual(nodes.len, graph.numNodes());
    try std.testing.expectEqual(@as(usize, 0), graph.numEdges());
}

fn testDirectedMatrixInitAllocationScenario(allocator: std.mem.Allocator) !void {
    try testGraphInitAllocationScenario(Graph(i32, 1, .Matrix, testCmpI32), allocator);
}
fn testDirectedListInitAllocationScenario(allocator: std.mem.Allocator) !void {
    try testGraphInitAllocationScenario(Graph(i32, 1, .List, testCmpI32), allocator);
}
fn testUndirectedMatrixInitAllocationScenario(allocator: std.mem.Allocator) !void {
    try testGraphInitAllocationScenario(Graph(i32, 0, .Matrix, testCmpI32), allocator);
}
fn testUndirectedListInitAllocationScenario(allocator: std.mem.Allocator) !void {
    try testGraphInitAllocationScenario(Graph(i32, 0, .List, testCmpI32), allocator);
}

test "Graph: every Matrix/List initialization allocation failure is exercised in both directions" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testDirectedMatrixInitAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testDirectedListInitAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testUndirectedMatrixInitAllocationScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testUndirectedListInitAllocationScenario, .{});
}

fn testGraphAddNodeRollbackScenario(comptime GraphType: type, comptime directed: bool, allocator: std.mem.Allocator) !void {
    var nodes = [_]i32{ 0, 1, 2, 3, 4, 5, 6, 7 };
    var graph: GraphType = undefined;
    try graph.init(allocator, nodes[0..nodes.len], nodes.len);
    defer graph.free();
    try graph.addEdge(0, 1, 7);
    if (!directed) try std.testing.expectEqual(@as(usize, 7), graph.edgeWeight(1, 0));

    graph.addNode(8) catch |err| {
        if (err != error.OutOfMemory) return err;
        try std.testing.expectEqual(@as(usize, 8), graph.numNodes());
        try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
        try std.testing.expectEqual(@as(usize, 7), graph.edgeWeight(0, 1));
        if (!directed) try std.testing.expectEqual(@as(usize, 7), graph.edgeWeight(1, 0));
        try graph.addNode(8);
        try std.testing.expectEqual(@as(usize, 9), graph.numNodes());
        try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
        return err;
    };

    try std.testing.expectEqual(@as(usize, 9), graph.numNodes());
    try std.testing.expectEqual(@as(usize, 1), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 7), graph.edgeWeight(0, 1));
    if (!directed) try std.testing.expectEqual(@as(usize, 7), graph.edgeWeight(1, 0));
    try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(8, 8));
}

fn testDirectedMatrixAddNodeRollbackScenario(allocator: std.mem.Allocator) !void {
    try testGraphAddNodeRollbackScenario(Graph(i32, 1, .Matrix, testCmpI32), true, allocator);
}
fn testDirectedListAddNodeRollbackScenario(allocator: std.mem.Allocator) !void {
    try testGraphAddNodeRollbackScenario(Graph(i32, 1, .List, testCmpI32), true, allocator);
}
fn testUndirectedMatrixAddNodeRollbackScenario(allocator: std.mem.Allocator) !void {
    try testGraphAddNodeRollbackScenario(Graph(i32, 0, .Matrix, testCmpI32), false, allocator);
}
fn testUndirectedListAddNodeRollbackScenario(allocator: std.mem.Allocator) !void {
    try testGraphAddNodeRollbackScenario(Graph(i32, 0, .List, testCmpI32), false, allocator);
}

test "Graph: Matrix/List addNode allocation failures preserve the old graph in both directions" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testDirectedMatrixAddNodeRollbackScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testDirectedListAddNodeRollbackScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testUndirectedMatrixAddNodeRollbackScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testUndirectedListAddNodeRollbackScenario, .{});
}

fn testDirectedListEdgeRollbackScenario(allocator: std.mem.Allocator) !void {
    const G = Graph(i32, 1, .List, testCmpI32);
    var nodes = [_]i32{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 };
    var graph: G = undefined;
    try graph.init(allocator, nodes[0..nodes.len], nodes.len);
    defer graph.free();

    const destinations = [_]i32{ 0, 2, 3, 4, 5, 6, 7, 8 };
    for (destinations) |dest| try graph.addEdge(1, dest, 1);

    graph.addEdge(1, 9, 6) catch |err| {
        if (err != error.OutOfMemory) return err;
        try std.testing.expectEqual(@as(usize, 8), graph.numEdges());
        try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(1, 9));
        try std.testing.expectEqual(@as(usize, 8), graph.outDegree(1));
        try std.testing.expectEqual(@as(usize, 0), graph.inDegree(9));
        try graph.addEdge(1, 9, 6);
        try std.testing.expectEqual(@as(usize, 9), graph.numEdges());
        try std.testing.expectEqual(@as(usize, 6), graph.edgeWeight(1, 9));
        return err;
    };

    try std.testing.expectEqual(@as(usize, 9), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 6), graph.edgeWeight(1, 9));
}

fn testUndirectedListEdgeRollbackScenario(allocator: std.mem.Allocator) !void {
    const G = Graph(i32, 0, .List, testCmpI32);
    var nodes = [_]i32{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 };
    var graph: G = undefined;
    try graph.init(allocator, nodes[0..nodes.len], nodes.len);
    defer graph.free();

    const destinations = [_]i32{ 0, 2, 3, 4, 5, 6, 7, 8 };
    for (destinations) |dest| try graph.addEdge(1, dest, 1);

    graph.addEdge(9, 1, 6) catch |err| {
        if (err != error.OutOfMemory) return err;
        try std.testing.expectEqual(@as(usize, 8), graph.numEdges());
        try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(9, 1));
        try std.testing.expectEqual(TestNoEdge, graph.edgeWeight(1, 9));
        try std.testing.expectEqual(@as(usize, 0), graph.outDegree(9));
        try std.testing.expectEqual(@as(usize, 0), graph.inDegree(9));
        try std.testing.expectEqual(@as(usize, 8), graph.outDegree(1));
        try graph.addEdge(9, 1, 6);
        try std.testing.expectEqual(@as(usize, 9), graph.numEdges());
        try std.testing.expectEqual(@as(usize, 6), graph.edgeWeight(9, 1));
        try std.testing.expectEqual(@as(usize, 6), graph.edgeWeight(1, 9));
        return err;
    };

    try std.testing.expectEqual(@as(usize, 9), graph.numEdges());
    try std.testing.expectEqual(@as(usize, 6), graph.edgeWeight(9, 1));
    try std.testing.expectEqual(@as(usize, 6), graph.edgeWeight(1, 9));
}

test "GraphList: directed and undirected edge allocation failures roll back partial arcs" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testDirectedListEdgeRollbackScenario, .{});
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testUndirectedListEdgeRollbackScenario, .{});
}

// Functions
