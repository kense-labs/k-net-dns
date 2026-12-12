import std;
import net_dns from "..";

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    for i in 66 { var name = str("a"); for j in i { name.push(97); }
        var b: u8[>..] = []; let ok = net_dns::query(name, 12, false, b);
        law(i, i < 63, ok, if ok { b.len == 21 + i && b[14] == i + 1 } else { b.len == 0 }); }

    var index = 66;
    for literal in 2 { for ip in 2 { for flag in 8 { for fault in 9 {
        let v6 = ip == 1;
        var frame = str("\0\0\0\x2a\x81\x80\0\x01\0\x01\0\0\0\0\x03svc\0\0\x01\0\x01\xc0\x0c\0\x01\0\x01\0\0\0\x3c\0\x04");
        let addr = if v6 { "\x20\x01\x0d\xb8\0\0\0\0\0\0\0\0\0\0\0\x01" } else { "\x0a\x2d\0\x01" };
        if v6 { frame[20] = 28; frame[26] = 28; frame[34] = 16; }
        frame.append(addr); frame[1] = (frame.len - 2) as u8;
        let offset = literal * 3;
        if literal == 1 {
            var expanded = str(frame[..23], "\x03svc\0", frame[25..]);
            frame = copy(expanded); frame[1] = (frame.len - 2) as u8;
        }
        if flag == 1 { frame[4] = 133; }
        if flag == 2 { frame[4] = 1; }
        if flag == 3 { frame[4] = 131; }
        if flag == 4 { frame[4] = 137; }
        if flag == 5 { frame[5] = 131; }
        if flag == 6 { frame[5] = 192; }
        if flag == 7 { frame[5] = 160; }
        if fault == 1 { frame[3] = 43; }
        if fault == 2 { frame[1] = 1; }
        if fault == 3 { frame[15] = 97; }
        if fault == 4 { frame[24] = 13; }
        if fault == 5 { frame[26 + offset] = 15; }
        if fault == 6 { frame[34 + offset] = 5; }
        if fault == 7 { frame[9] = 2; }
        if fault == 8 { frame[13] = 1; }
        var out = str("x");
        let ok = net_dns::lookup_host("svc", 42, v6, frame, out);
        let want = fault == 0 && (flag == 0 || flag == 1 || flag == 7);
        law(index, want, ok, if want { out[0] == 120 && out[1..] == addr } else { out[..] == "x" });
        index += 1;
    } } } }
}
