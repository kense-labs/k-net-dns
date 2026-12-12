# k-net-dns

K 语言的域名解析库。**实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

构建 DNS A、AAAA 请求并检查标识、问题区和首个压缩名称应答，支持 TCP 长度前缀。调用方提供回复，不跟随 CNAME。

## 使用

```k
import net_dns from "kense-labs/k-net-dns@main";
```

[实际接口](net_dns.k) · [端到端调用示例](tests/e2e.k) · [有限域验证与反例](verification/README.md)

```sh
k run tests/e2e.k
k run verification/model.k
```

验证域为构造 1 到 66 字节标签，检查 63 字节上限和失败输出。 [原始设计](DESIGN.md)、[接口提案](API.md)与[验收规划](ACCEPTANCE.md)用于追踪后续工作，未覆盖的能力不计为已实现。
