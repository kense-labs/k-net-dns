import std;
import net;
import net_dns from "..";

fn main() {
    for i in 2 { var reply: u8[>..] = []; assert(net_dns::query("localhost", 42, i == 1, reply));
        let n = if i == 1 { 16 } else { 4 }; reply[1] += (12 + n) as u8; reply[4] = 129; reply[5] = 128; reply[9] = 1;
        let head: u8[12] = [192, 12, 0, if i == 1 { 28 } else { 1 }, 0, 1, 0, 0, 0, 60, 0, n as u8]; reply.append(head);
        for j in n { reply.push(if j == n - 1 { 1 } else if i == 0 && j == 0 { 127 } else { 0 }); }
        transport(reply, i == 1);
        var literal = str(reply[..29], "\x09localhost\0", reply[31..]);
        literal[1] += 9; transport(literal, i == 1); var addr: u8[>..] = []; assert(net_dns::lookup_host("localhost", 42, i == 1, reply, addr) && addr.len == n && addr[n - 1] == 1);
        assert(!net_dns::lookup_host("localhost", 43, i == 1, reply, addr) && addr.len == n); }
    rrsets();
    record_limits();
    for rc in 6 { assert(net_dns::dns_diagnostic(rc).len > 0); }
    print("E2E OK");
}
fn transport(reply: const u8[:], v6: bool) {
    let server = net::listen_tcp("127.0.0.1", 0); assert(server > 0); defer net::close(server);
    for mode in 7 {
        let client = net::connect_tcp("127.0.0.1", net::local_port(server), 1000); assert(client > 0);
        let peer = net::accept(server, 1000); assert(peer > 0); defer net::close(peer);
        assert(net::set_timeout(peer, 1000, 1000));
        if mode == 1 { assert(net::write_all(peer, reply[..1])); }
        else if mode == 2 { assert(net::write_all(peer, reply[..reply.len - 1])); }
        else if mode == 3 { assert(net::write_all(peer, "\xff\xff")); }
        else if mode != 4 && mode != 5 { for b in reply { let one: u8[1] = [b]; assert(net::write_all(peer, one)); } }
        if mode != 4 { assert(net::shutdown_write(peer)); }
        var output = str("x");
        let rc = net_dns::exchange(client, "localhost", 42, v6, if mode == 4 { 20 } else if mode == 5 { 0 } else { 1000 }, output);
        let expected = [0, 4, 4, 5, 3, 1, 0];
        if rc != expected[mode] { print(mode, " ", net_dns::dns_diagnostic(rc)); }
        assert(rc == expected[mode]);
        if rc == 0 { assert(output[1..] == reply[reply.len - (if v6 { 16 } else { 4 })..]); } else { assert(output[..] == "x"); }
        var got: u8[>..] = [];
        loop { let n = net::read(peer, got, 1); if n == 0 { break; } assert(n == 1); }
        if mode == 5 { assert(got.len == 0); } else {
            var want: u8[>..] = []; assert(net_dns::query("localhost", 42, v6, want)); assert(got[..] == want[..]);
        }
    }
}

fn rrsets() {
    let question = "\0\0\0\x2a\x81\x80\0\x01\0\x03\0\0\0\0\x03svc\0\0\x01\0\x01";
    let alias = "\xc0\x0c\0\x05\0\x01\0\0\0\x1e\0\x05\x02db\xc0\x0c";
    let first = "\xc0\x21\0\x01\0\x01\0\0\0\x1e\0\x04\x0a\x2d\0\x07";
    let second = "\x02DB\x03svc\0\0\x01\0\x01\0\0\0\x1e\0\x04\x0a\x2d\0\x08";
    var frame = str(question, alias, first, second);
    frame[1] = (frame.len - 2) as u8;
    var out = str("x");
    for i in frame.len {
        var partial = str(frame[..i]);
        if i >= 2 { partial[1] = (i - 2) as u8; }
        assert(!net_dns::lookup_all("svc", 42, false, partial, out) && out[..] == "x");
    }
    var cycle = str(question, "\xc0\x0c\0\x05\0\x01\0\0\0\x1e\0\x02\xc0\x0c", first, second);
    cycle[1] = (cycle.len - 2) as u8;
    assert(!net_dns::lookup_all("svc", 42, false, cycle, out) && out[..] == "x");
    assert(!net_dns::lookup_host("svc", 42, false, frame, out) && out[..] == "x");
    let listener = net::listen_tcp("127.0.0.1", 0); assert(listener > 0); defer net::close(listener);
    for i in 3 {
        let socket = net::connect_tcp("127.0.0.1", net::local_port(listener), 1000); assert(socket > 0);
        let peer = net::accept(listener, 1000); assert(peer > 0); defer net::close(peer);
        var data = str(frame); if i == 1 { data[data.len - 5] = 5; }
        assert(net::write_all(peer, data) && net::shutdown_write(peer));
        let result = net_dns::exchange_all(socket, "svc", 42, false, 1000, out);
        if i == 1 { assert(result == 5 && out[..] == "x\x0a\x2d\0\x07\x0a\x2d\0\x08"); }
        else { assert(result == 0); }
    }
    assert(out[..] == "x\x0a\x2d\0\x07\x0a\x2d\0\x08\x0a\x2d\0\x07\x0a\x2d\0\x08");
}
fn record_limits() {
    let question = "\0\0\0\x2a\x81\x80\0\x01\0\0\0\0\0\0\x03svc\0\0\x01\0\x01";
    let a = "\xc0\x0c\0\x01\0\x01\0\0\0\x1e\0\x04\x0a\x2d\0\x07";
    for i in 3 {
        let count = 255 + i;
        var reply = str(question); for j in count { reply.append(a); }
        reply[0] = ((reply.len - 2) / 256) as u8; reply[1] = ((reply.len - 2) % 256) as u8;
        reply[8] = (count / 256) as u8; reply[9] = (count % 256) as u8;
        var output = str("x");
        assert(net_dns::lookup_all("svc", 42, false, reply, output) == (i < 2));
        assert(output.len == (if i < 2 { 1 + 4 * count } else { 1 }));
    }
    for i in 3 {
        var reply = str(question); var owner = str("\xc0\x0c");
        for j in (16 + i) {
            reply.append(owner); reply.append("\0\x05\0\x01\0\0\0\x1e\0\x03");
            owner.clear(); owner.push(1); owner.push((97 + j) as u8); owner.push(0);
            reply.append(owner);
        }
        reply.append(owner); reply.append(a[2..]);
        reply[0] = ((reply.len - 2) / 256) as u8; reply[1] = ((reply.len - 2) % 256) as u8;
        reply[9] = (17 + i) as u8;
        var output = str("x"); assert(net_dns::lookup_all("svc", 42, false, reply, output) == (i == 0));
        assert(output.len == (if i == 0 { 5 } else { 1 }));
    }
    var cycle = str(question, "\xc0\x0c\0\x05\0\x01\0\0\0\x1e\0\x02\xc0\x0c", a);
    cycle[1] = (cycle.len - 2) as u8; cycle[9] = 2;
    var unchanged = str("x");
    assert(!net_dns::lookup_all("svc", 42, false, cycle, unchanged) && unchanged[..] == "x");
}
