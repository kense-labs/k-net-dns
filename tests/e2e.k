import std;
import net_dns from "..";

fn main() {
    for i in 2 { var reply: u8[>..] = []; assert(net_dns::query("localhost", 42, i == 1, reply));
        let n = if i == 1 { 16 } else { 4 }; reply[1] += (12 + n) as u8; reply[4] = 129; reply[5] = 128; reply[9] = 1;
        let head: u8[12] = [192, 12, 0, if i == 1 { 28 } else { 1 }, 0, 1, 0, 0, 0, 60, 0, n as u8]; reply.append(head);
        for j in n { reply.push(if j == n - 1 { 1 } else if i == 0 && j == 0 { 127 } else { 0 }); }
        var addr: u8[>..] = []; assert(net_dns::lookup_host("localhost", 42, i == 1, reply, addr) && addr.len == n && addr[n - 1] == 1);
        assert(!net_dns::lookup_host("localhost", 43, i == 1, reply, addr) && addr.len == n); }
    print("E2E OK");
}
