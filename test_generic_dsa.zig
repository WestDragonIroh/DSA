//! Tests

const std = @import("std");
const USIZE_MAX = ~@as(usize, 0);

// Utilities

/// Log level: 0 = off, 1 = FATAL, 2 = ERROR, 3 = WARN, 4 = INFO, 5 = DEBUG, 6 = TRACE.
/// Set to 6 for detailed logging. Adjust as needed.
const LOG_LEVEL = 0;

const log = @import("generic_dsa.zig").log;
const Vector = @import("generic_dsa.zig").Vector;
const LL = @import("generic_dsa.zig").LL;
const Stack = @import("generic_dsa.zig").Stack;
const Queue = @import("generic_dsa.zig").Queue;
const Heap = @import("generic_dsa.zig").Heap;
const Graph = @import("generic_dsa.zig").Graph;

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

// -----------------------------------------------------------------------------
// Heap tests.
// -----------------------------------------------------------------------------
// Heap indices refer to the internal level-order array, not sorted positions.
// Both min-heap and max-heap variants are checked against their respective
// parent/child priority rules.

fn testVerifyHeap(comptime HeapType: type, comptime is_max: bool, heap: *HeapType) !void {
    if (heap.arr.len < 2) return;
    for (1..heap.arr.len) |i| {
        const parent = (i - 1) >> 1;
        const parent_value = try heap.get(parent);
        const child_value = try heap.get(i);

        if (is_max) {
            try std.testing.expect(parent_value >= child_value);
        } else {
            try std.testing.expect(parent_value <= child_value);
        }
    }
}

fn testRunHeapRandomized(comptime HeapType: type, comptime is_max: bool, seed: u64) !void {
    var heap: HeapType = undefined;
    try heap.init(std.testing.allocator, null, 0);
    defer heap.free();

    var expected: [512]i32 = undefined;
    var len: usize = 0;
    var state = seed;

    for (0..10_000) |_| {
        const should_push = len == 0 or (len < expected.len and testBounded(&state, 100) < 58);

        if (should_push) {
            const value = testRandomI32(&state);
            try heap.push(value);
            expected[len] = value;
            len += 1;
        } else {
            var best_index: usize = 0;
            for (1..len) |i| {
                if (is_max) {
                    if (expected[i] > expected[best_index]) best_index = i;
                } else {
                    if (expected[i] < expected[best_index]) best_index = i;
                }
            }

            const expected_value = expected[best_index];
            try std.testing.expectEqual(expected_value, try heap.peek());
            try std.testing.expectEqual(expected_value, try heap.pop());

            len -= 1;
            if (best_index != len) expected[best_index] = expected[len];
        }

        try std.testing.expectEqual(len, heap.arr.len);
        try testVerifyHeap(HeapType, is_max, &heap);
        if (len > 0) {
            var best_index: usize = 0;
            for (1..len) |i| {
                if (is_max) {
                    if (expected[i] > expected[best_index]) best_index = i;
                } else {
                    if (expected[i] < expected[best_index]) best_index = i;
                }
            }
            try std.testing.expectEqual(expected[best_index], try heap.peek());
        } else {
            try testExpectErrorName("Empty", heap.peek());
        }
    }

    while (len > 0) {
        var best_index: usize = 0;
        for (1..len) |i| {
            if (is_max) {
                if (expected[i] > expected[best_index]) best_index = i;
            } else {
                if (expected[i] < expected[best_index]) best_index = i;
            }
        }
        try std.testing.expectEqual(expected[best_index], try heap.pop());
        len -= 1;
        if (best_index != len) expected[best_index] = expected[len];
        try testVerifyHeap(HeapType, is_max, &heap);
    }
}

test "Heap: empty initialization, boundary errors, clear, and height" {
    const H = Heap(i32, 0, testCmpI32);
    var heap: H = undefined;
    try heap.init(std.testing.allocator, null, 0);
    defer heap.free();

    try std.testing.expectEqual(@as(usize, 0), heap.arr.len);
    try std.testing.expectEqual(@as(usize, 0), heap.height());
    try testExpectErrorName("Empty", heap.peek());
    try testExpectErrorName("Underflow", heap.pop());
    try testExpectErrorName("Empty", heap.replace(10));
    try testExpectErrorName("OutOfBound", heap.get(0));
    try testExpectErrorName("OutOfBound", heap.set(0, 10));
    try testExpectErrorName("OutOfBound", heap.removeAt(0));
    try std.testing.expectEqual(heap.arr.len, heap.find(10));

    try heap.push(10);
    try std.testing.expectEqual(@as(usize, 1), heap.height());
    try std.testing.expectEqual(@as(i32, 10), try heap.peek());

    heap.clear();
    try std.testing.expectEqual(@as(usize, 0), heap.arr.len);
    try std.testing.expectEqual(@as(usize, 0), heap.height());
    try testExpectErrorName("Underflow", heap.pop());
}

test "Heap: initialization heapifies min and max heaps without modifying input" {
    const Min = Heap(i32, 0, testCmpI32);
    const Max = Heap(i32, 1, testCmpI32);
    var input = [_]i32{ 9, 4, 7, 1, 3, 8, 2, 6, 5 };
    const original = input;

    var min_heap: Min = undefined;
    try min_heap.init(std.testing.allocator, input[0..], input.len);
    defer min_heap.free();

    var max_heap: Max = undefined;
    try max_heap.init(std.testing.allocator, input[0..], input.len);
    defer max_heap.free();

    try std.testing.expectEqualSlices(i32, original[0..], input[0..]);
    try std.testing.expectEqual(@as(i32, 1), try min_heap.peek());
    try std.testing.expectEqual(@as(i32, 9), try max_heap.peek());
    try testVerifyHeap(Min, false, &min_heap);
    try testVerifyHeap(Max, true, &max_heap);
    try std.testing.expectEqual(@as(usize, 4), min_heap.height());
    try std.testing.expectEqual(@as(usize, 4), max_heap.height());
}

test "Heap: push and pop preserve min-heap and max-heap order" {
    const Min = Heap(i32, 0, testCmpI32);
    const Max = Heap(i32, 1, testCmpI32);

    var min_heap: Min = undefined;
    try min_heap.init(std.testing.allocator, null, 0);
    defer min_heap.free();

    var max_heap: Max = undefined;
    try max_heap.init(std.testing.allocator, null, 0);
    defer max_heap.free();

    const values = [_]i32{ 5, 1, 9, 3, 7, 2, 8, 4, 6, 0 };
    for (values) |value| {
        try min_heap.push(value);
        try max_heap.push(value);
        try testVerifyHeap(Min, false, &min_heap);
        try testVerifyHeap(Max, true, &max_heap);
    }

    for (0..values.len) |i| {
        try std.testing.expectEqual(@as(i32, @intCast(i)), try min_heap.pop());
        try std.testing.expectEqual(@as(i32, @intCast(values.len - 1 - i)), try max_heap.pop());
        try testVerifyHeap(Min, false, &min_heap);
        try testVerifyHeap(Max, true, &max_heap);
    }

    try testExpectErrorName("Underflow", min_heap.pop());
    try testExpectErrorName("Underflow", max_heap.pop());
}

test "Heap: replace root returns old root and restores heap order" {
    const Min = Heap(i32, 0, testCmpI32);
    const Max = Heap(i32, 1, testCmpI32);
    var values = [_]i32{ 2, 5, 3, 9, 7, 8, 4 };

    var min_heap: Min = undefined;
    try min_heap.init(std.testing.allocator, values[0..], values.len);
    defer min_heap.free();

    var max_heap: Max = undefined;
    try max_heap.init(std.testing.allocator, values[0..], values.len);
    defer max_heap.free();

    try std.testing.expectEqual(@as(i32, 2), try min_heap.replace(20));
    try std.testing.expectEqual(@as(i32, 9), try max_heap.replace(-20));
    try std.testing.expectEqual(@as(i32, 3), try min_heap.peek());
    try std.testing.expectEqual(@as(i32, 8), try max_heap.peek());
    try testVerifyHeap(Min, false, &min_heap);
    try testVerifyHeap(Max, true, &max_heap);

    min_heap.clear();
    max_heap.clear();
    try testExpectErrorName("Empty", min_heap.replace(1));
    try testExpectErrorName("Empty", max_heap.replace(1));
}

test "Heap: find, get, set in both priority directions" {
    const Min = Heap(i32, 0, testCmpI32);
    const Max = Heap(i32, 1, testCmpI32);
    var values = [_]i32{ 4, 8, 6, 12, 10, 14, 16 };

    var min_heap: Min = undefined;
    try min_heap.init(std.testing.allocator, values[0..], values.len);
    defer min_heap.free();

    var max_heap: Max = undefined;
    try max_heap.init(std.testing.allocator, values[0..], values.len);
    defer max_heap.free();

    const min_index = min_heap.find(12);
    try std.testing.expect(min_index < min_heap.arr.len);
    try std.testing.expectEqual(@as(i32, 12), try min_heap.get(min_index));
    try std.testing.expectEqual(min_heap.arr.len, min_heap.find(999));

    // Moving a value above its parent must sift upward.
    try min_heap.set(min_index, -5);
    try std.testing.expectEqual(@as(i32, -5), try min_heap.peek());
    try testVerifyHeap(Min, false, &min_heap);

    // Moving the root down in priority must sift downward.
    try min_heap.set(0, 100);
    try std.testing.expectEqual(@as(i32, 4), try min_heap.peek());
    try testVerifyHeap(Min, false, &min_heap);

    const max_index = max_heap.find(12);
    try std.testing.expect(max_index < max_heap.arr.len);
    try std.testing.expectEqual(@as(i32, 12), try max_heap.get(max_index));

    try max_heap.set(max_index, 99);
    try std.testing.expectEqual(@as(i32, 99), try max_heap.peek());
    try testVerifyHeap(Max, true, &max_heap);

    try max_heap.set(0, -100);
    try std.testing.expectEqual(@as(i32, 16), try max_heap.peek());
    try testVerifyHeap(Max, true, &max_heap);

    try testExpectErrorName("OutOfBound", min_heap.get(min_heap.arr.len));
    try testExpectErrorName("OutOfBound", min_heap.set(min_heap.arr.len, 1));
}

test "Heap: removeAt handles root, middle, last, and singleton removals" {
    const Min = Heap(i32, 0, testCmpI32);
    var heap: Min = undefined;
    var values = [_]i32{ 1, 4, 2, 8, 6, 3, 5, 9, 7 };
    try heap.init(std.testing.allocator, values[0..], values.len);
    defer heap.free();

    const root_value = try heap.get(0);
    try std.testing.expectEqual(root_value, try heap.removeAt(0));
    try testVerifyHeap(Min, false, &heap);

    const middle_index = heap.arr.len / 2;
    const middle_value = try heap.get(middle_index);
    try std.testing.expectEqual(middle_value, try heap.removeAt(middle_index));
    try testVerifyHeap(Min, false, &heap);

    const last_index = heap.arr.len - 1;
    const last_value = try heap.get(last_index);
    try std.testing.expectEqual(last_value, try heap.removeAt(last_index));
    try testVerifyHeap(Min, false, &heap);

    while (heap.arr.len > 1) {
        _ = try heap.removeAt(0);
        try testVerifyHeap(Min, false, &heap);
    }

    const only_value = try heap.get(0);
    try std.testing.expectEqual(only_value, try heap.removeAt(0));
    try std.testing.expectEqual(@as(usize, 0), heap.arr.len);
    try testExpectErrorName("OutOfBound", heap.removeAt(0));
}

test "Heap: merge rebuilds destination and leaves source unchanged" {
    const Min = Heap(i32, 0, testCmpI32);
    var left_values = [_]i32{ 8, 3, 10, 6 };
    var right_values = [_]i32{ 7, 1, 9, 2 };

    var left: Min = undefined;
    try left.init(std.testing.allocator, left_values[0..], left_values.len);
    defer left.free();

    var right: Min = undefined;
    try right.init(std.testing.allocator, right_values[0..], right_values.len);
    defer right.free();

    try left.merge(&right);
    try std.testing.expectEqual(@as(usize, 8), left.arr.len);
    try std.testing.expectEqual(@as(usize, 4), right.arr.len);
    try std.testing.expectEqual(@as(i32, 1), try left.peek());
    try std.testing.expectEqual(@as(i32, 1), try right.peek());
    try testVerifyHeap(Min, false, &left);
    try testVerifyHeap(Min, false, &right);

    const before_self_merge = left.arr.len;
    try left.merge(&left);
    try std.testing.expectEqual(before_self_merge, left.arr.len);
    try testVerifyHeap(Min, false, &left);
}

test "Heap: toArray copies internal heap order and reports length" {
    const Min = Heap(i32, 0, testCmpI32);
    var values = [_]i32{ 7, 2, 9, 1, 5, 3 };
    var heap: Min = undefined;
    try heap.init(std.testing.allocator, values[0..], values.len);
    defer heap.free();

    var output: [values.len]i32 = undefined;
    var output_len: usize = 999;
    heap.toArray(output[0..], &output_len);

    try std.testing.expectEqual(values.len, output_len);
    try std.testing.expectEqual(@as(i32, 1), output[0]);
    try std.testing.expectEqualSlices(i32, heap.arr.data[0..heap.arr.len], output[0..output_len]);
    try testVerifyHeap(Min, false, &heap);
}

test "Heap: heapsort handles empty, singleton, duplicates, and invalid size" {
    const H = Heap(i32, 0, testCmpI32);

    var empty: [0]i32 = .{};
    try H.sort(empty[0..], 0);

    var singleton = [_]i32{42};
    try H.sort(singleton[0..], singleton.len);
    try std.testing.expectEqualSlices(i32, &.{42}, singleton[0..]);

    var values = [_]i32{ 9, 1, 7, 3, 5, 2, 5, -1, 9 };
    try H.sort(values[0..], values.len);
    try std.testing.expectEqualSlices(i32, &.{ -1, 1, 2, 3, 5, 5, 7, 9, 9 }, values[0..]);

    var partial = [_]i32{ 8, 3, 7, 2, 99, 100 };
    try H.sort(partial[0..], 4);
    try std.testing.expectEqualSlices(i32, &.{ 2, 3, 7, 8, 99, 100 }, partial[0..]);

    try testExpectErrorName("OutOfBound", H.sort(values[0..], values.len + 1));
}

test "Heap: randomized operations match reference models for min and max heaps" {
    const Min = Heap(i32, 0, testCmpI32);
    const Max = Heap(i32, 1, testCmpI32);
    const seeds = [_]u64{ 123, 0x1234_5678, 0xA5A5_5A5A };

    for (seeds) |seed| {
        try testRunHeapRandomized(Min, false, seed);
        try testRunHeapRandomized(Max, true, seed ^ 0xDEAD_BEEF);
    }
}

fn testCmpReverseI32(a: i32, b: i32) i8 {
    return testCmpI32(b, a);
}

test "Heap: custom comparator controls priority and heapsort order" {
    const ReverseMin = Heap(i32, 0, testCmpReverseI32);

    var heap: ReverseMin = undefined;
    var values = [_]i32{ 2, 9, 1, 7, 4 };
    try heap.init(std.testing.allocator, values[0..], values.len);
    defer heap.free();

    // Reversing the comparator makes the min-heap prioritize numerically larger values.
    try std.testing.expectEqual(@as(i32, 9), try heap.peek());
    try testVerifyHeap(ReverseMin, true, &heap);

    var sorted = [_]i32{ 2, 9, 1, 7, 4 };
    try ReverseMin.sort(sorted[0..], sorted.len);
    try std.testing.expectEqualSlices(i32, &.{ 9, 7, 4, 2, 1 }, sorted[0..]);
}

fn testHeapInitAllocationScenario(allocator: std.mem.Allocator) !void {
    const H = Heap(i32, 0, testCmpI32);
    var values = [_]i32{ 9, 4, 7, 1, 3, 8, 2, 6, 5 };
    var heap: H = undefined;

    heap.init(allocator, values[0..], values.len) catch |err| {
        if (err != error.OutOfMemory) return err;
        try heap.init(allocator, values[0..], values.len);
        try std.testing.expectEqual(@as(i32, 1), try heap.peek());
        heap.free();
        return err;
    };
    defer heap.free();

    try std.testing.expectEqual(@as(i32, 1), try heap.peek());
}

test "Heap: initialization allocation failures are retryable and leak-free" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, testHeapInitAllocationScenario, .{});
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
