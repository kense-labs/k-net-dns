# k-net-dns

[English](README.md) | 简体中文

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE) [![K >= 0.8.5](https://img.shields.io/badge/K-%3E%3D0.8.5-0f766e.svg)](https://github.com/kense-labs/klang) [![版本](https://img.shields.io/badge/version-v0.2.2-1d4ed8.svg)](CHANGELOG.md) [![端到端覆盖率](https://img.shields.io/badge/E2E%20Coverage-100.00%25-16a34a.svg)](tests/e2e.k) [![形式化验证](https://img.shields.io/badge/TLC%201.7.4-PASS%20x2-16a34a.svg)](verification/README.md)

**K0402** · K 语言 **域名解析** 纯 K 库（所属领域：网络服务 / 网络基础），隶属 [Kense K 语言生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)。

## 功能简介

纯 K DNS over TCP。lookup_host 和 exchange 限单条 A 或 AAAA。lookup_all 和 exchange_all 支持同一报文内按序的 CNAME 链与同类型地址集。输出按报文顺序追加定宽地址，保留重复值，失败不追加。exchange 系列接收并关闭已连接的独占 TCP 连接，预算 1 至 60000 毫秒。限原样问题区、最多 256 条应答、16 个别名和每个名称 32 次指针跳转。拒绝环路、非标签位置、越界、无地址或无关应答。未实现 UDP、跨报文追踪、乱序别名、权威区、附加记录、TTL 缓存与 DNSSEC。

## 架构设计

- **自包含单模块**：[`net_dns.k`](net_dns.k)（`namespace net_dns;`）提供完整的纯 K 核心实现与公开接口。
- **纯 K 零原生依赖**：100% 纯 K（`>=0.8.5`）实现，零 FFI / 零外部非 K 源码，支持 `k.kcl` + `k.lock` 离线确定性锁定。

## 安装与使用

通过最新版 K 语言包管理器（`k >= 0.8.5`）按 SemVer 语义化版本范围安装：

```sh
k add kense-labs/k-net-dns --version "^0.2.2"
k lock
k audit
```

在 K 源码中直接导入根模块使用：

```k
import net_dns;
```

完整的可运行端到端调用示例（含正常流程、错误诊断与隔离重放）请参见 [`tests/e2e.k`](tests/e2e.k)。

## 测试覆盖率与形式化验证

| 质量门禁 | 状态 | 证据文件 |
| --- | --- | --- |
| 纯 K 纯净度 | **PASS**（零 FFI、零外部非 K 代码） | [`net_dns.k`](net_dns.k) |
| 端到端测试 | **PASS**（`clang --coverage` + `llvm-cov` 实测 `.k` 源码行覆盖率 **100.00%**） | [`tests/e2e.k`](tests/e2e.k) |
| 形式化验证 | **PASS x2**（498 项有限域观察值，TLC 1.7.4 `Prefix`/`Full` 双规模通过、`able-to-fail` 与 `escape-hatches: 0`） | [`verification/README.md`](verification/README.md) |
| 源码变异测试 | **KILLED**（单点语义变异被独立判据捕获并记录反例） | [`verification/contract.json`](verification/contract.json) |
| 包管理与演进 | **PASS**（`k lock`、`k audit`、`k build -O3 --lto --cpu=native`、`k publish --dry-run` 与消费方安装全通过） | [`k.kcl`](k.kcl) · [`CHANGELOG.md`](CHANGELOG.md) |
| 性能优化 | **PASS**（`-O3 --lto --cpu=native` 原生 LTO 编译与 BCE 边界检查消除） | [`k.kcl`](k.kcl) |


在仓库根目录执行一键本地验证：

```sh
k task ci
```

形式化验证域：保留标签 1 至 66 字节的 66 项检查，新增两种地址族、八组标志、九类正常或错误报文的 144 项组合，TLC 范围由 65 和 66 扩展到 209 和 210。独立回环覆盖正常、半关闭、截断、超长、超时、无效预算和重试。模型不覆盖网络时序。针对 CoreDNS 的未压缩名称重复全部 144 项报文检查，保留原有 210 项，两组范围扩展至 353 和 354。另增两种地址族、直接或单级别名、1 至 3 条地址、正常及 11 类故障共 144 项，保留全部 354 项，两组范围扩展至 497 和 498。端到端另测 255 至 257 条记录、16 至 18 层别名、别名环、逐字节截断及末条损坏后重试。

## 版本演进与文档

本仓库严格遵循 [SemVer 2.0.0](https://semver.org/) 与 [K 生态版本演进规范](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。

- [变更日志](CHANGELOG.md) · [设计文档](DESIGN.md) · [接口契约](API.md) · [验收标准](ACCEPTANCE.md)

## 开源协议

本项目采用 [MIT 协议](LICENSE) 开源。
