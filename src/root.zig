const std = @import("std");
const c = @cImport({
    @cInclude("api.h");
});

pub const PUBKEY_LEN = c.pqcrystals_dilithium5_ref_PUBLICKEYBYTES;
pub const SECRET_KEY_LEN = c.pqcrystals_dilithium5_ref_SECRETKEYBYTES;
pub const SIGNATURE_LEN = c.pqcrystals_dilithium5_ref_BYTES;

pub fn generate_keypair(pk: *[PUBKEY_LEN]u8, sk: *[SECRET_KEY_LEN]u8) !void {
    const res = c.pqcrystals_dilithium5_ref_keypair(pk, sk);
    if (res != 0) return error.DilithiumKeypairError;
}

pub fn sign(signature: *[SIGNATURE_LEN]u8, data: []const u8, sk: *const [SECRET_KEY_LEN]u8) !void {
    var signature_len: usize = undefined;

    const res = c.pqcrystals_dilithium5_ref_signature(signature, &signature_len, data.ptr, data.len, undefined, 0, sk);
    if (res != 0) return error.DilithiumSignError;

    if (signature.len != signature_len) return error.DilithiumSignatureLengthMismatch;
}

pub fn verify(signature: *const [SIGNATURE_LEN]u8, data: []const u8, pk: *const [PUBKEY_LEN]u8) !void {
    const res = c.pqcrystals_dilithium5_ref_verify(signature, signature.len, data.ptr, data.len, undefined, 0, pk);

    if (res != 0) return error.DilithiumVerifyError;
}

test {
    const test_utils = struct {
        pub fn nonWasmRandomBytes(buf: [*]u8, len: usize) callconv(.c) void {
            std.crypto.random.bytes(buf[0..len]);
        }
    };

    comptime {
        if (!@import("builtin").cpu.arch.isWasm()) {
            @export(&test_utils.nonWasmRandomBytes, .{ .name = "randombytes" });
        }
    }

    var pk: [PUBKEY_LEN]u8 = undefined;
    var sk: [SECRET_KEY_LEN]u8 = undefined;

    try generate_keypair(&pk, &sk);

    var challenge: [32]u8 = undefined;
    std.crypto.random.bytes(&challenge);

    var signature: [SIGNATURE_LEN]u8 = undefined;

    try sign(&signature, &challenge, &sk);

    try verify(&signature, &challenge, &pk);

    blk: {
        const i = std.crypto.random.int(usize) % signature.len;
        const old_value = signature[i];

        while (signature[i] == old_value) {
            signature[i] = std.crypto.random.int(u8);
        }

        verify(&signature, &challenge, &pk) catch break :blk;

        @panic("Fake signature passed");
    }
}
