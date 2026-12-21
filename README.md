# k-net-dns

English | [简体中文](README.zh-CN.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE) [![K >= 0.8.5](https://img.shields.io/badge/K-%3E%3D0.8.5-0f766e.svg)](https://github.com/kense-labs/klang) [![Version](https://img.shields.io/badge/version-v0.2.2-1d4ed8.svg)](CHANGELOG.md) [![E2E Coverage](https://img.shields.io/badge/E2E%20Coverage-100.00%25-16a34a.svg)](tests/e2e.k) [![TLC Verified](https://img.shields.io/badge/TLC%201.7.4-PASS%20x2-16a34a.svg)](verification/README.md)

**K0402** · Pure-K **域名解析** library (`网络服务 / 网络基础`) for the [Kense K Language Ecosystem](https://github.com/kense-labs/kense/tree/main/ecosystem).

## Overview

纯 K DNS over TCP。lookup_host 和 exchange 限单条 A 或 AAAA。lookup_all 和 exchange_all 支持同一报文内按序的 CNAME 链与同类型地址集。输出按报文顺序追加定宽地址，保留重复值，失败不追加。exchange 系列接收并关闭已连接的独占 TCP 连接，预算 1 至 60000 毫秒。限原样问题区、最多 256 条应答、16 个别名和每个名称 32 次指针跳转。拒绝环路、非标签位置、越界、无地址或无关应答。未实现 UDP、跨报文追踪、乱序别名、权威区、附加记录、TTL 缓存与 DNSSEC。

## Architecture

- **Single-Module Facade**: [`net_dns.k`](net_dns.k) (`namespace net_dns;`) provides the complete self-contained pure-K implementation.
- **Zero Native/FFI Dependencies**: 100% pure K (`>=0.8.5`), offline-lockable via `k.kcl` + `k.lock`.

## Installation & Usage

Install via the K package manager (`k >= 0.8.5`) with SemVer range resolution:

```sh
k add kense-labs/k-net-dns --version "^0.2.2"
k lock
k audit
```

Import the root module in your K source file:

```k
import net_dns;
```

See [`tests/e2e.k`](tests/e2e.k) for complete runnable end-to-end examples covering normal flows, error diagnostics, and isolated replay.

## Verification & Quality Gates

| Gate | Status | Evidence |
| --- | --- | --- |
| Pure-K Purity | **PASS** (zero FFI / foreign code) | [`net_dns.k`](net_dns.k) |
| End-to-End Tests | **PASS** (**100.00%** `.k` line coverage via `clang --coverage` + `llvm-cov`) | [`tests/e2e.k`](tests/e2e.k) |
| Formal Verification | **PASS x2** (498 bounded observations, TLC 1.7.4 `Prefix` & `Full`, `able-to-fail`, `escape-hatches: 0`) | [`verification/README.md`](verification/README.md) |
| Mutation Testing | **KILLED** (single-site source mutant caught with recorded counterexample) | [`verification/contract.json`](verification/contract.json) |
| Package & SemVer | **PASS** (`k lock`, `k audit`, `k build -O3 --lto --cpu=native`, `k publish --dry-run`, consumer install verified) | [`k.kcl`](k.kcl) · [`CHANGELOG.md`](CHANGELOG.md) |
| Performance | **PASS** (`-O3 --lto --cpu=native`, BCE-optimized pure K) | [`k.kcl`](k.kcl) |


Run all checks locally:

```sh
k task ci
```

Verification domain: 保留标签 1 至 66 字节的 66 项检查，新增两种地址族、八组标志、九类正常或错误报文的 144 项组合，TLC 范围由 65 和 66 扩展到 209 和 210。独立回环覆盖正常、半关闭、截断、超长、超时、无效预算和重试。模型不覆盖网络时序。针对 CoreDNS 的未压缩名称重复全部 144 项报文检查，保留原有 210 项，两组范围扩展至 353 和 354。另增两种地址族、直接或单级别名、1 至 3 条地址、正常及 11 类故障共 144 项，保留全部 354 项，两组范围扩展至 497 和 498。端到端另测 255 至 257 条记录、16 至 18 层别名、别名环、逐字节截断及末条损坏后重试。

## Versioning & Documentation

This package follows [SemVer 2.0.0](https://semver.org/) and the [K Ecosystem Versioning Policy](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md).

- [CHANGELOG](CHANGELOG.md) · [Architecture & Design](DESIGN.md) · [API Specification](API.md) · [Acceptance Criteria](ACCEPTANCE.md)

## License

Licensed under the [MIT License](LICENSE).
