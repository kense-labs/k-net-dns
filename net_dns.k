namespace net_dns;

import std;
import net;
import os;

fn push16(out: u8[>..]&, v: i64) { out.push((v >> 8) as u8); out.push(v as! u8); }
fn query(host: const u8[:], id: i64, v6: bool, out: u8[>..]&) -> bool {
    if host.len == 0 || host.len > 253 || id < 0 || id > 65535 || ends_with(host, ".") { return false; }
    var b: u8[>..] = []; for v in [id, 256, 1, 0, 0, 0] { push16(b, v); }
    for part in split(host, '.') {
        if part.len == 0 || part.len > 63 || contains(part, 0) { return false; }
        b.push(part.len as u8); b.append(part); }
    b.push(0); push16(b, if v6 { 28 } else { 1 }); push16(b, 1);
    push16(out, b.len); out.append(b); return true;
}
fn lookup_host(host: const u8[:], id: i64, v6: bool, reply: const u8[:], out: u8[>..]&) -> bool {
    var q: u8[>..] = []; if !query(host, id, v6, q) || reply.len < q.len + 12 { return false; }
    let p = q.len; let n = if v6 { 16 } else { 4 };
    if (reply[0] as i64) * 256 + reply[1] != reply.len - 2 || reply[2..4] != q[2..4] || (reply[4] & 250) != 128 || (reply[5] & 79) != 0 { return false; }
    if reply[6..8] != q[6..8] || reply[8] != 0 || reply[9] != 1 || reply[10..p] != q[10..p] { return false; }
    let rr = reply.len - 10 - n;
    if rr == p + 2 {
        if reply[p] != 192 || reply[p + 1] != 12 { return false; }
    } else {
        if rr != p + p - 18 || reply[p..rr] != q[14..p - 4] { return false; }
    }
    if reply[rr..rr + 4] != q[p - 4..p] || reply[rr + 8] != 0 || reply[rr + 9] != n { return false; }
    out.append(reply[rr + 10..]); return true;
}

fn dns_diagnostic(code: i64) -> const u8[:] {
    if code == 0 { return "ok"; }
    if code == 1 { return "invalid request"; }
    if code == 2 { return "connection error"; }
    if code == 3 { return "deadline exceeded"; }
    if code == 4 { return "incomplete frame"; }
    return "invalid or unsupported DNS answer";
}
fn receive(socket: i64, frame: u8[>..]&, size: i64, until: i64) -> i64 {
    while frame.len < size {
        let left = until - clock_ns();
        if left <= 0 { return 3; }
        let ready = net::poll_read(socket, ((left + 999999) / 1000000) as i32);
        if ready == 0 { return 3; }
        if ready < 0 { return 2; }
        let n = net::read_some(socket, frame, size - frame.len);
        if n == -2 { continue; }
        if n == 0 { return 4; }
        if n < 0 { return 2; }
    }
    return 0;
}
// Takes ownership of a freshly connected TCP stream, including on invalid input.
fn exchange(socket: i64, host: const u8[:], id: i64, v6: bool, ms: i64, out: u8[>..]&) -> i64 {
    if socket <= 0 { return 2; }
    defer net::close(socket);
    var request: u8[>..] = [];
    if ms < 1 || ms > 60000 || !query(host, id, v6, request) { return 1; }
    let until = clock_ns() + ms * 1000000;
    if !net::set_timeout(socket, ms as i32, ms as i32) || !net::write_all(socket, request) { return 2; }
    var frame: u8[>..] = [];
    let header = receive(socket, frame, 2, until);
    if header != 0 { return header; }
    let size = (frame[0] as i64) * 256 + frame[1] + 2;
    let short = request.len + 12 + (if v6 { 16 } else { 4 });
    if size != short && size != short + request.len - 20 { return 5; }
    let body = receive(socket, frame, size, until);
    if body != 0 { return body; }
    if !lookup_host(host, id, v6, frame, out) { return 5; }
    return 0;
}
