# SimpleVotingV2 文档中心

> **作者**: Sue
> **项目**: 基于 Semaphore 的匿名投票系统
> **版本**: v2.0
> **更新日期**: 2025-12-07

---

## 📚 文档目录

### 🎨 前端设计文档

- **[前端设计文档](./frontend-design.md)** ⭐ 核心文档
  - 流程问题分析
  - 完整交互流程图
  - UI界面设计 (5个主要页面)
  - 投票进度条设计 (两种场景)
  - 状态流转图
  - 响应式设计规范

### 📖 其他文档

- **[合约实施方案](./合约实施方案.md)**
  - 合约架构设计
  - 技术实现方案

---

## 🎯 项目概述

**SimpleVotingV2** 是一个基于 **Semaphore 协议**的完全匿名投票系统,使用 **ZK-SNARK** 零知识证明技术。

### 核心特性

✅ **完全匿名** - 无法追踪投票者身份
✅ **防重复投票** - nullifier 机制防止双重投票
✅ **可升级** - UUPS 代理模式支持合约升级
✅ **群组管理** - 继承 SemaphoreGroups 合约

---

## 🏗️ 技术栈

### 智能合约

- **Solidity** ^0.8.26
- **OpenZeppelin** - 可升级合约
- **Semaphore Protocol** - ZK 证明验证

### 前端

- **ethers.js** / **viem** - Web3 交互
- **@semaphore-protocol/identity** - 身份管理
- **@semaphore-protocol/group** - Merkle Tree
- **@semaphore-protocol/proof** - ZK 证明生成

---

## 📦 合约部署信息

### Sepolia 测试网

| 合约 | 地址 |
|------|------|
| **代理合约 (使用这个)** | `0xEA22e17ABD5D2fd53dF911Bb21cA861ecdBa2436` |
| SemaphoreVerifier | `0xDfc4C8454623995346701fde6D288f64dA67Ec11` |
| Semaphore | `0xd4122b4ddf7B9832F73c728B1E9157409B071380` |
| 实现合约 | `0xe6B4e64D72cDf40D0d7d275DEf0C5e2d0286857b` |

**Etherscan**: https://sepolia.etherscan.io/address/0xEA22e17ABD5D2fd53dF911Bb21cA861ecdBa2436

---

## 🚦 核心流程

### 投票流程 (两种场景)

**场景A: 用户已加入提案 (5步)**
```
准备数据 → 同步成员 → 生成证明 → 提交投票 → 确认完成
```

**场景B: 用户未加入提案 (6步)**
```
准备数据 → 加入提案 → 同步成员 → 生成证明 → 提交投票 → 确认完成
```

详见 [前端设计文档](./frontend-design.md)

---

## 📊 Gas 费用参考

| 操作 | Gas 消耗 | 费用 (Sepolia) |
|------|----------|----------------|
| createProposal | ~200,000 | ~0.0002 ETH |
| addOption | ~50,000 | ~0.00005 ETH |
| joinProposal | ~150,000 | ~0.00015 ETH |
| vote | ~300,000 | ~0.0003 ETH |

---

## 🛠️ 开发工具

### 测试脚本

```bash
# 快速测试
./scripts/quick_test.sh

# 完整测试
./scripts/test_create_proposal.sh

# Foundry 测试
forge script script/TestCreateProposal.s.sol --rpc-url $RPC_URL --broadcast
```

### 本地开发

```bash
# 启动本地测试网
anvil

# 部署到本地
forge script script/DeployV2.s.sol --rpc-url http://127.0.0.1:8545 --broadcast

# 运行测试
forge test
```

---

## 📝 常见问题

### Q: 如何获取测试 ETH?

A: 访问 Sepolia 水龙头:
- https://sepoliafaucet.com/
- https://www.alchemy.com/faucets/ethereum-sepolia

### Q: Identity 丢失怎么办?

A: Identity 丢失后无法恢复,用户需要:
1. 创建新的 Identity
2. 重新加入提案
3. 建议提前备份 Identity

### Q: ZK 证明生成失败?

A: 检查:
1. Merkle Tree 是否正确重建
2. WASM/zkey 文件是否加载
3. 用户是否已加入群组

### Q: 投票被拒绝?

A: 可能原因:
1. 提案已过期
2. 选项 ID 无效
3. 已经投过票
4. ZK 证明无效

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request!

### 改进建议

- 添加更多语言的文档
- 改进用户体验
- 优化 Gas 消耗
- 添加更多UI组件设计

---

## 📄 许可证

MIT License

---

## 📞 联系方式

- **作者**: Sue
- **Email**: [你的邮箱]
- **GitHub**: [你的 GitHub]

---

## 🔄 更新日志

### v2.0 (2025-12-07)

- ✅ 重新设计前端交互流程
- ✅ 修正 Merkle Tree 获取顺序问题
- ✅ 设计完整 UI 界面 (5个主要页面)
- ✅ 添加动态进度条设计 (5步/6步)
- ✅ 完善状态流转图和时序图
- ✅ 精简文档,移除冗余代码

### v1.0 (2025-12-07)

- ✅ 完成合约开发
- ✅ 部署到 Sepolia 测试网
- ✅ 完成初版文档编写
- ✅ 添加测试脚本

---

**开始使用**: [前端设计文档](./frontend-design.md) →
