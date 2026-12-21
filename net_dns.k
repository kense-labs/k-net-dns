namespace net_dns;

import std;
import net;
import os;

inline fn push16(out: u8[>..]&, v: i64) { out.push((v >> 8) as u8); out.push(v as! u8); }
fn query(host: const u8[:], id: i64, v6: bool, out: u8[>..]&) -> bool {
    if host.len == 0 || host.len > 253 || id < 0 || id > 65535 || ends_with(host, ".") { return false; }
    var b: u8[>..] = []; for v in [id, 256, 1, 0, 0, 0] { push16(b, v); }
    for part in split(host, '.') {
        if part.len == 0 || part.len > 63 || contains(part, 0) { return false; }
        b.push(part.len as u8); b.append(part); }
    b.push(0); push16(b, if v6 { 28 } else { 1 }); push16(b, 1);
    push16(out, b.len); out.append(b); return true;
}
// Offsets in the packet include the TCP length prefix. Pointers on the wire do not.
fn wire_name(packet: const u8[:], start: i64, limit: i64, known: bool[16386]&, name: u8[>..]&) -> i64 {
    if start < 14 || limit > packet.len || start >= limit { return -1; }
    var p = start; var end = limit; var after = 0; var hops = 0;
    while p < end {
        let n = packet[p] as i64;
        if p < 16386 { known[p] = true; }
        if n >= 192 {
            if p + 1 >= end || hops >= 32 { return -1; }
            let target = (n - 192) * 256 + packet[p + 1] + 2;
            if target >= p || !known[target] { return -1; }
            if after == 0 { after = p + 2; }
            end = p; p = target; hops += 1;
        } else {
            if n > 63 || p + 1 + n > end || name.len + 1 + n > 255 { return -1; }
            name.push(n as u8); p += 1;
            if n == 0 { return if after == 0 { p } else { after }; }
            for j in n {
                let c = packet[p + j]; name.push(if c >= 65 && c <= 90 { c + 32 } else { c });
            }
            p += n;
        }
    }
    return -1;
}
fn decode(host: const u8[:], id: i64, v6: bool, reply: const u8[:], many: bool, out: u8[>..]&) -> bool {
    var q: u8[>..] = [];
    if !query(host, id, v6, q) || reply.len < q.len + 12 { return false; }
    if (reply[0] as i64) * 256 + reply[1] != reply.len - 2 || reply[2..4] != q[2..4] || (reply[4] & 250) != 128 || (reply[5] & 79) != 0 { return false; }
    let count = (reply[8] as i64) * 256 + reply[9];
    if count < 1 || count > 256 || (!many && count != 1) || reply[6..8] != q[6..8] || reply[10..q.len] != q[10..] { return false; }
    var known:   bool[16386] = [false; 16386];
    var current: u8[>..]     = [];
    if wire_name(reply, 14, q.len - 4, known, current) != q.len - 4 { return false; }
    var seen:      u8[>..] = []; var aliases = 0;
    var addresses: u8[>..] = []; var pos = q.len;
    let width = if v6 { 16 } else { 4 };
    for i in count {
        var owner: u8[>..] = [];
        let rr = wire_name(reply, pos, reply.len, known, owner);
        if rr < 0 || rr + 10 > reply.len || owner[..] != current[..] { return false; }
        if reply[rr + 2] != 0 || reply[rr + 3] != 1 || reply[rr] != 0 { return false; }
        let kind = reply[rr + 1];
        let length = (reply[rr + 8] as i64) * 256 + reply[rr + 9];
        pos = rr + 10 + length;
        if pos > reply.len { return false; }
        if kind == 5 {
            if !many || addresses.len != 0 || aliases >= 16 { return false; }
            seen.push(current.len as u8); seen.append(current); aliases += 1;
            current.clear();
            if wire_name(reply, rr + 10, pos, known, current) != pos || current.len <= 1 { return false; }
            var off = 0;
            while off < seen.len {
                let next = off + 1 + seen[off];
                if seen[off + 1..next] == current[..] { return false; }
                off = next;
            }
        } else {
            if kind != q[q.len - 3] || length != width { return false; }
            addresses.append(reply[rr + 10..pos]);
        }
    }
    if pos != reply.len || addresses.len == 0 { return false; }
    out.append(addresses); return true;
}
inline fn lookup_host(host: const u8[:], id: i64, v6: bool, reply: const u8[:], out: u8[>..]&) -> bool {
    return decode(host, id, v6, reply, false, out);
}
// Append A or AAAA bytes in wire order, preserving duplicates and record boundaries.
inline fn lookup_all(host: const u8[:], id: i64, v6: bool, reply: const u8[:], out: u8[>..]&) -> bool {
    return decode(host, id, v6, reply, true, out);
}
inline fn dns_diagnostic(code: i64) -> const u8[:] {
    if code == 0 { return "ok"; }
    if code == 1 { return "invalid request"; }
    if code == 2 { return "connection error"; }
    if code == 3 { return "deadline exceeded"; }
    if code == 4 { return "incomplete frame"; }
    return "invalid or unsupported DNS answer";
}
inline fn receive(socket: i64, frame: u8[>..]&, size: i64, until: i64) -> i64 {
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
fn transact(socket: i64, host: const u8[:], id: i64, v6: bool, ms: i64, many: bool, out: u8[>..]&) -> i64 {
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
    if size < short || (!many && size != short && size != short + request.len - 20) { return 5; }
    let body = receive(socket, frame, size, until);
    if body != 0 { return body; }
    if !decode(host, id, v6, frame, many, out) { return 5; }
    return 0;
}
inline fn exchange(socket: i64, host: const u8[:], id: i64, v6: bool, ms: i64, out: u8[>..]&) -> i64 { return transact(socket, host, id, v6, ms, false, out); }
inline fn exchange_all(socket: i64, host: const u8[:], id: i64, v6: bool, ms: i64, out: u8[>..]&) -> i64 { return transact(socket, host, id, v6, ms, true, out); }
