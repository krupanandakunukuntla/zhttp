const std = @import("std");
const tcpServer = @import("server.zig");

pub fn main() !void {
    var server = tcpServer.Server{};
    try server.init();

    defer server.deinit();
}
