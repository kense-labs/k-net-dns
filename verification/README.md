# 有限域契约验证

- 实现提交 `822de86a6a282f21c2d62578260c74a50ad3309a`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为纯 K DNS A 和 AAAA 单地址查询。exchange 消费已连接的独占 TCP 连接，毫秒预算 1 到 60000，检查帧长、问题、标识、应答标志和压缩指针，失败不追加地址并关闭连接。限单条应答、原样问题区和原样名称或指向偏移 12 的名称。未实现 UDP、CNAME、多地址及附加记录。
- [独立判据及枚举](model.k) 生成 354 个观察值，期望为真的有 75 个，为假的有 279 个。
- 输入边界为保留标签 1 至 66 字节的 66 项检查，新增两种地址族、八组标志、九类正常或错误报文的 144 项组合，TLC 范围由 65 和 66 扩展到 209 和 210。独立回环覆盖正常、半关闭、截断、超长、超时、无效预算和重试。模型不覆盖网络时序。针对 CoreDNS 的未压缩名称重复全部 144 项报文检查，保留原有 210 项，两组范围扩展至 353 和 354。
- 契约文件 SHA-256 为 `97501aaaf18b4b9e7afec7c6fdd6598b54acfb407e14b6ed714597294edd8fc7`。

## 结果

```text
states: 707 generated, 354 distinct, 0 left on queue, depth 2
actions (times enabled): Done=353 Evaluate=353
VERDICT: PASS
states: 709 generated, 355 distinct, 0 left on queue, depth 2
actions (times enabled): Done=354 Evaluate=354
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `reply[p..rr] != q[14..p - 4]` 改为 `false` 后，第 214 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
