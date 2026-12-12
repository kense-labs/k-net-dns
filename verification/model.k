import std;
import net_dns from "..";

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    for i in 66 { var name = str("a"); for j in i { name.push(97); }
        var b: u8[>..] = []; let ok = net_dns::query(name, 12, false, b);
        law(i, i < 63, ok, if ok { b.len == 21 + i && b[14] == i + 1 } else { b.len == 0 }); }
}
