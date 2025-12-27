# SimpleVotingV2 - 基于 Semaphore 的匿名投票系统

**作者**: Sue
**创建日期**: 2025-12-06
**版本**: v2.0

---

## 📋 概述

SimpleVotingV2 是基于 Semaphore 协议的完全匿名投票系统,通过零知识证明 (ZK-SNARK) 实现:

- ✅ **完全匿名投票** - 无法追踪投票者身份
- ✅ **防重复投票** - nullifier 机制确保一人一票
- ✅ **可升级合约** - UUPS 代理模式
- ✅ **保留原有功能** - 提案管理、选项管理等

---

## 📁 文件结构

```
UUPS_SimpleVote/
├── src/
│   ├── SimpleVoting.sol        # 原始合约 (V1)
│   └── SimpleVotingV2.sol      # 新合约 (V2 - Semaphore)
├── script/
│   ├── SimpleVotingDeploy.s.sol  # V1 部署脚本
│   └── DeployV2.s.sol            # V2 部署脚本
├── test/
│   └── SimpleVotingV2.t.sol      # V2 测试套件
├── lib/
│   ├── openzeppelin-contracts/   # OpenZeppelin 库
│   ├── forge-std/                # Foundry 标准库
│   └── semaphore/                # Semaphore 协议 (需安装)
├── foundry.toml                   # Foundry 配置
├── install_semaphore.sh           # Semaphore 安装脚本
└── SIMPLEVOTINGV2_README.md       # 本文件
```

---

## 🚀 快速开始

### 1. 安装 Foundry

如果还没有安装 Foundry:

```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

或者使用项目中已有的 foundryup:

```bash
~/.foundry/bin/foundryup
```

### 2. 安装 Semaphore 依赖

使用提供的安装脚本:

```bash
cd /home/sue/dev/my_first_zk/UUPS_SimpleVote
./install_semaphore.sh
```

或手动安装:

```bash
# 添加 Foundry 到 PATH
export PATH="$HOME/.foundry/bin:$PATH"

# 安装 Semaphore
forge install semaphore-protocol/semaphore --no-commit

# 验证安装
ls lib/semaphore/packages/contracts/contracts
```

### 3. 编译合约

```bash
forge build
```

预期输出:

```
[⠊] Compiling...
[⠒] Compiling 50 files with 0.8.26
[⠢] Solc 0.8.26 finished in 5.23s
Compiler run successful!
```

### 4. 运行测试

```bash
# 运行所有测试
forge test

# 运行特定测试
forge test --match-test test_CreateProposal

# 查看详细输出
forge test -vvv

# 查看覆盖率
forge coverage
```

---

## 📝 合约架构

### 继承关系

```
SimpleVotingV2
├── Initializable          (OpenZeppelin)
├── UUPSUpgradeable       (OpenZeppelin)
└── SemaphoreGroups       (Semaphore Protocol)
```

### 核心数据结构

```solidity
struct Proposal {
    uint256 id;
    string title;
    uint256 groupId;                       // Semaphore Group ID
    uint256 optionCount;
    mapping(uint256 => Option) options;
    mapping(uint256 => bool) usedNullifiers; // 防重复投票
    uint256 createdAt;
    uint256 deadline;
}

struct Option {
    uint256 id;
    string name;
    uint256 voteCount;
}
```

### 关键函数

| 函数 | 权限 | 说明 |
|------|------|------|
| `initialize()` | 一次性 | 初始化合约 |
| `createProposal()` | onlyOwner | 创建提案 |
| `addOption()` | onlyOwner | 添加选项 |
| `joinProposal()` | 任何人 | 加入提案 (注册) |
| `vote()` | 任何人 | 匿名投票 (需 ZK 证明) |
| `getVotes()` | 只读 | 查询票数 |
| `getOptions()` | 只读 | 获取所有选项 |

---

## 🔐 隐私机制

### 数据流

```
1. 用户注册
   用户生成 Identity → commitment → 提交到链上

   privateKey (私密)
        ↓ Poseidon Hash
   commitment (公开)
        ↓ 添加到 Merkle Tree
   Merkle Root (链上)

2. 用户投票
   用户选择选项 → 生成 ZK 证明 → 提交到链上

   identity + proposalId + optionId
        ↓ ZK 电路
   proof + nullifier + root
        ↓ 验证
   票数 +1, nullifier 标记已使用
```

### 隐私保证

| 数据 | 位置 | 链上可见 | 可否反推身份 |
|------|------|---------|-------------|
| privateKey | 前端 (不上链) | ❌ | - |
| commitment | 链上 | ✅ | ❌ |
| nullifier | 链上 | ✅ | ❌ |
| proof | 链上 | ✅ | ❌ |
| optionId | 链上 | ✅ | ❌ |

**关键点**:
- commitment 是 privateKey 的哈希,无法反推
- nullifier 是 commitment + proposalId 的哈希,无法反推
- ZK 证明确保投票合法性,但不泄露身份

---

## 🧪 测试

### 测试覆盖

- ✅ 初始化测试
- ✅ 提案创建和管理
- ✅ 选项添加
- ✅ 用户注册 (joinProposal)
- ✅ 投票验证 (基础,不含真实 ZK 证明)
- ✅ 查询函数
- ✅ 权限控制
- ✅ 边界条件
- ✅ Gas 优化测试
- ✅ 事件测试

### 运行测试

```bash
# 所有测试
forge test

# 查看 Gas 报告
forge test --gas-report

# 查看覆盖率
forge coverage
```

### 测试示例

```solidity
function test_CreateProposal() public {
    string memory title = "Test Proposal";
    uint256 duration = 86400; // 24 hours

    uint256 proposalId = voting.createProposal(title, duration);

    assertEq(proposalId, 1);
    assertEq(voting.getProposalTitle(proposalId), title);
}
```

---

## 🚢 部署

### 本地测试网 (Anvil)

```bash
# 1. 启动本地测试网
anvil

# 2. 部署 (新终端)
forge script script/DeployV2.s.sol \
  --rpc-url http://localhost:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

### Sepolia 测试网

```bash
# 1. 配置环境变量
export PRIVATE_KEY="0x..."
export RPC_URL="https://sepolia.infura.io/v3/YOUR-PROJECT-ID"
export ETHERSCAN_API_KEY="YOUR-API-KEY"

# 2. 部署并验证
forge script script/DeployV2.s.sol \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify \
  -vvvv

# 3. 记录输出地址
# Semaphore:     0x...
# Implementation: 0x...
# Proxy:          0x... (使用这个地址!)
```

### 主网部署

**⚠️ 注意**: 主网部署前请确保:
1. 完成完整测试
2. 进行安全审计
3. 准备足够的 Gas 费用
4. 使用硬件钱包

```bash
export PRIVATE_KEY="0x..."
export RPC_URL="https://mainnet.infura.io/v3/YOUR-PROJECT-ID"

forge script script/DeployV2.s.sol \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify \
  --slow \
  -vvvv
```

---

## 📊 Gas 成本估算

| 操作 | Gas 成本 (估算) | 备注 |
|------|----------------|------|
| 部署 Semaphore | ~2,500,000 | 一次性 |
| 部署 SimpleVotingV2 | ~1,500,000 | 一次性 |
| 部署 Proxy | ~300,000 | 一次性 |
| createProposal | ~150,000 | 包含创建 Group |
| addOption | ~80,000 | - |
| joinProposal | ~100,000 | 包含 Merkle Tree 更新 |
| vote | ~350,000 | 包含 ZK 证明验证 |

**优化建议**:
- 考虑部署到 L2 (Polygon, Arbitrum) 降低成本
- 批量操作 (如一次性添加多个选项)
- 使用 calldata 代替 memory (已实现)

---

## 🔧 升级合约 (UUPS)

```bash
# 1. 部署新实现
forge create src/SimpleVotingV2.sol:SimpleVotingV2 \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY

# 输出: 0xNEW_IMPL_ADDRESS

# 2. 升级代理
cast send $PROXY_ADDRESS "upgradeToAndCall(address,bytes)" \
  0xNEW_IMPL_ADDRESS \
  "0x" \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY

# 3. 验证升级
cast call $PROXY_ADDRESS "owner()(address)" --rpc-url $RPC_URL
```

---

## 📚 参考资料

### 官方文档
- [Semaphore 官方文档](https://semaphore.pse.dev/)
- [Semaphore GitHub](https://github.com/semaphore-protocol/semaphore)
- [Foundry Book](https://book.getfoundry.sh/)
- [OpenZeppelin Upgrades](https://docs.openzeppelin.com/upgrades-plugins)

### 项目文档
- [集成方案](./.claudedocs/SemaphoreScheme/03-集成方案.md)
- [实施方案](./.claudedocs/SemaphoreScheme/实施方案-详细设计.md)
- [代码示例](./.claudedocs/SemaphoreScheme/04-代码示例.md)

---

## 🐛 故障排查

### 编译错误

**问题**: `Error: Could not find semaphore/...`

**解决**:
```bash
# 确保已安装 Semaphore
ls lib/semaphore

# 检查 remappings
cat foundry.toml

# 重新安装
./install_semaphore.sh
```

### 测试失败

**问题**: `forge: command not found`

**解决**:
```bash
# 添加到 PATH
export PATH="$HOME/.foundry/bin:$PATH"

# 或永久添加
echo 'export PATH="$HOME/.foundry/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### 部署失败

**问题**: `Insufficient funds`

**解决**:
```bash
# 检查余额
cast balance $YOUR_ADDRESS --rpc-url $RPC_URL

# 从水龙头获取测试币 (Sepolia)
# https://sepoliafaucet.com/
```

---

## 📄 许可证

MIT License

---

## 👤 作者

**Sue**

如有问题或建议,请查阅项目文档或提交 issue。

---

**文档版本**: v1.0
**最后更新**: 2025-12-06
