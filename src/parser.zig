const std = @import("std");
const Protocol = enum { HTTP_ONE_POINT_ZERO, HTTP_ONE_POINT_ONE, UNKNOWN };

const Method = enum { GET, PUT, POST, PATCH, DELETE, OPTIONS, UNKNOWN };

pub const HTTPParser = struct {
    headers: ?[]u8 = null,
    body: ?[]u8 = null,
    protocol: Protocol = .UNKNOWN,
    method: Method = .UNKNOWN,

    pub fn parse(client: *const std.net.Server.Connection) !HTTPParser {
        var parser = HTTPParser{};
        var buffer: [8192]u8 = undefined;
        var net_reader = client.stream.reader(&buffer);
        const reader = net_reader.interface();
        var header_size: usize = 0;
        var body_len_pointer: usize = 0;

        var state: u8 = 0;
        while (true) {
            try reader.fill(1);
            if (parser.headers == null) {
                const chunk = reader.buffered();
                if (chunk.len == 0) return error.ConnectionClosed;

                for (chunk, 0..) |b, i| {
                    switch (state) {
                        0 => state = if (b == '\r') 1 else 0,
                        1 => state = if (b == '\n') 2 else 0,
                        2 => state = if (b == '\r') 3 else 0,
                        3 => {
                            if (b == '\n') {
                                header_size = i + 1;
                                parser.headers = try reader.peek(header_size);
                                parser.parseHeaders();
                            } else {
                                state = 0;
                            }
                        },
                        else => {},
                    }
                }
            }
            if (parser.headers != null) {
                const len = (reader.buffer[reader.seek..reader.end]).len;
                if (body_len_pointer == len) {
                    parser.body = try reader.peek(body_len_pointer);
                    return parser;
                }
                body_len_pointer = len;
            }
        }
        return parser;
    }

    fn parseHeaders(self: *HTTPParser) void {
        const http_headers = self.headers;
        var line_size: usize = 0;
        var state: u8 = 0;

        if (http_headers) |headers| {
            // determine headers and protocol
            for (headers, 0..) |c, i| {
                if (c == '\n') {
                    line_size = i;
                    break;
                }
            }
            const line = headers[0..line_size];
            for (line, 0..) |b, i| {
                if (b == ' ') {
                    switch (state) {
                        0 => {
                            self.method = fetchMethod(line[0..i]);
                            state = 1;
                        },

                        1 => {
                            self.protocol = fetchProtocol(line[(i + 1)..(line.len - 1)]);
                            break;
                        },
                        else => {},
                    }
                }
            }
        }
    }

    fn fetchProtocol(protocol: []u8) Protocol {
        std.debug.print("line {s}\n", .{protocol});
        if (std.mem.eql(u8, protocol, "HTTP/1.1")) return .HTTP_ONE_POINT_ONE;
        if (std.mem.eql(u8, protocol, "HTTP/1.0")) return .HTTP_ONE_POINT_ZERO;

        return .UNKNOWN;
    }

    fn fetchMethod(method: []u8) Method {
        if (std.mem.eql(u8, method, "GET")) return Method.GET;
        if (std.mem.eql(u8, method, "POST")) return Method.POST;
        if (std.mem.eql(u8, method, "PUT")) return Method.PUT;
        if (std.mem.eql(u8, method, "DELETE")) return Method.DELETE;
        if (std.mem.eql(u8, method, "OPTIONS")) return Method.OPTIONS;

        return Method.UNKNOWN;
    }
};

// File.Reader -> interface ->  IO.Reader ->  fill, seek, toss
