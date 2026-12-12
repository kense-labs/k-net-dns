# 有限域契约验证

- 实现提交 `a692106100c47ecdcc57e223159594945023257b`，工具 `k v0.2.2-1-gad64ed9-dirty (runtime 2f7840622c2e)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为构建 DNS A、AAAA 请求并检查标识、问题区和首个压缩名称应答，支持 TCP 长度前缀。调用方提供回复，不跟随 CNAME。
- [独立判据及枚举](model.k) 生成 66 个观察值，期望为真的有 63 个，为假的有 3 个。
- 输入边界为构造 1 到 66 字节标签，检查 63 字节上限和失败输出。
- 契约文件 SHA-256 为 `78ac1f34b08e9847ee72d2ce4d4c77279f0421f026e32a70fd751513e57c3df7`。

## 结果

```text
states: 131 generated, 66 distinct, 0 left on queue, depth 2
actions (times enabled): Done=65 Evaluate=65
VERDICT: PASS
states: 133 generated, 67 distinct, 0 left on queue, depth 2
actions (times enabled): Done=66 Evaluate=66
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `        if part.len == 0 || part.len > 63 || contains(part, 0) { return false; }` 改为 `        if part.len == 0 || part.len >= 63 || contains(part, 0) { return false; }` 后，第 62 号观察值出现反例。预期 1，实际 0，后置条件 1。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
