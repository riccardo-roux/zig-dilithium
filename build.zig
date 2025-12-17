const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const files: []const []const u8 = if (target.result.cpu.arch.isWasm()) &.{
        "sign.c", "packing.c", "polyvec.c", "poly.c", "ntt.c", "reduce.c", "rounding.c", "fips202.c", "symmetric-shake.c",
    } else &.{
        "sign.c", "packing.c", "polyvec.c", "poly.c", "ntt.c", "reduce.c", "rounding.c", "randombytes.c", "fips202.c", "symmetric-shake.c",
    };

    const mod = b.addModule("zig_dilithium", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });

    const dilithium = b.dependency("dilithium", .{});

    mod.addCSourceFiles(.{ .root = dilithium.path("ref"), .files = files });

    mod.addCMacro("DILITHIUM_MODE", "5");

    mod.addIncludePath(dilithium.path("ref"));

    const mod_tests = b.addTest(.{
        .root_module = mod,
    });

    const run_mod_tests = b.addRunArtifact(mod_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_mod_tests.step);
}
