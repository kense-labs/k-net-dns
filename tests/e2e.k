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
