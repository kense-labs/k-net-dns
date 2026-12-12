# k-net-dns

K0402 · 域名解析 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

纯 K DNS A 和 AAAA 单地址查询。exchange 消费已连接的独占 TCP 连接，毫秒预算 1 到 60000，检查帧长、问题、标识、应答标志和压缩指针，失败不追加地址并关闭连接。限单条应答、原样问题区和原样名称或指向偏移 12 的名称。未实现 UDP、CNAME、多地址及附加记录。

## 使用与验证

在消费项目运行 `k add kense-labs/k-net-dns` 和 `k lock`，然后在源码中使用 `import net_dns;`。

[实现](net_dns.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

保留标签 1 至 66 字节的 66 项检查，新增两种地址族、八组标志、九类正常或错误报文的 144 项组合，TLC 范围由 65 和 66 扩展到 209 和 210。独立回环覆盖正常、半关闭、截断、超长、超时、无效预算和重试。模型不覆盖网络时序。针对 CoreDNS 的未压缩名称重复全部 144 项报文检查，保留原有 210 项，两组范围扩展至 353 和 354。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
