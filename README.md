# k-net-dns

K0402 · 域名解析 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

纯 K DNS over TCP。lookup_host 和 exchange 限单条 A 或 AAAA。lookup_all 和 exchange_all 支持同一报文内按序的 CNAME 链与同类型地址集。输出按报文顺序追加定宽地址，保留重复值，失败不追加。exchange 系列接收并关闭已连接的独占 TCP 连接，预算 1 至 60000 毫秒。限原样问题区、最多 256 条应答、16 个别名和每个名称 32 次指针跳转。拒绝环路、非标签位置、越界、无地址或无关应答。未实现 UDP、跨报文追踪、乱序别名、权威区、附加记录、TTL 缓存与 DNSSEC。

## 架构与安装

公开接口与实现位于 [`net_dns.k`](net_dns.k)。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import net_dns;`：

```sh
k add kense-labs/k-net-dns --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](net_dns.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：保留标签 1 至 66 字节的 66 项检查，新增两种地址族、八组标志、九类正常或错误报文的 144 项组合，TLC 范围由 65 和 66 扩展到 209 和 210。独立回环覆盖正常、半关闭、截断、超长、超时、无效预算和重试。模型不覆盖网络时序。针对 CoreDNS 的未压缩名称重复全部 144 项报文检查，保留原有 210 项，两组范围扩展至 353 和 354。另增两种地址族、直接或单级别名、1 至 3 条地址、正常及 11 类故障共 144 项，保留全部 354 项，两组范围扩展至 497 和 498。端到端另测 255 至 257 条记录、16 至 18 层别名、别名环、逐字节截断及末条损坏后重试。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
