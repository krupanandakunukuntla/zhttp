const std = @import("std");
const http_parser = @import("parser.zig").HTTPParser;
const response = @import("response.zig").Response;

pub const Server = struct {
    mutex: std.Thread.Mutex = .{},
    address: std.net.Address = undefined,
    server: std.net.Server = undefined,

    pub fn init(self: *Server) !void {
        self.address = try std.net.Address.parseIp4("127.0.0.1", 8080);
        self.server = try self.address.listen(.{ .reuse_address = true });
        const thread = try std.Thread.spawn(.{}, Server.run, .{self});
        thread.join();
    }

    pub fn deinit(self: *Server) void {
        self.server.deinit();
    }

    pub fn run(self: *Server) void {
        while (true) {
            const client = self.server.accept() catch {
                std.debug.print("Conection failed", .{});
                continue;
            };

            const parser = http_parser.parse(&client) catch |e| {
                std.debug.print("Failed to parse the http headers {any}", .{e});
                continue;
            };

            std.debug.print("headers, {s}\n", .{parser.headers orelse "empty"});
            std.debug.print("method, {}\n", .{parser.method});
            std.debug.print("protocol, {}\n", .{parser.protocol});
            response.defaultResponse(&client) catch |e| {
                std.debug.print("Failed to generate response {any}", .{e});
            };
            client.stream.close();
        }
    }
};
