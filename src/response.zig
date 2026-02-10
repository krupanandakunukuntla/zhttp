const std = @import("std");
pub const Response = struct {
    pub fn defaultResponse(client: *const std.net.Server.Connection) !void {
        // var buffer: [1024 * 8]u8 = undefined;
        // var writer = client.stream.writer(&buffer).interface;
        const body =
            "<!DOCTYPE>" ++
            "<html>" ++
            "<body>Hello world</body>" ++
            "</html>";

        const response =
            "HTTP/1.1 200 OK\r\n" ++
            "Content-Type: text/html\r\n" ++
            "Content-Length: " ++ std.fmt.comptimePrint("{d}", .{body.len}) ++
            "\r\n" ++
            "Connection: close\r\n" ++
            "\r\n" ++
            body;
        // _ = try writer.writeAll(response);
        try client.stream.writeAll(response);

    }
};
