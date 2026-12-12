namespace net_dns;

import std;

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
    if reply.len != p + 12 + n || (reply[0] as i64) * 256 + reply[1] != reply.len - 2 || reply[2..4] != q[2..4] || (reply[4] & 130) != 128 || (reply[5] & 15) != 0 { return false; }
    if reply[6..8] != q[6..8] || reply[8] != 0 || reply[9] != 1 || reply[10..p] != q[10..p] { return false; }
    if reply[p] != 192 || reply[p + 1] != 12 || reply[p + 2..p + 6] != q[p - 4..p] || reply[p + 10] != 0 || reply[p + 11] != n { return false; }
    out.append(reply[p + 12..]); return true;
}
