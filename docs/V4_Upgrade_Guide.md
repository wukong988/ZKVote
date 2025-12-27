# SimpleVotingV4 升级指南

**作者**: Sue
**GitHub**: https://github.com/Im-Sue/
**TG**: @Sue_muyu
**版本**: V4
**日期**: 2025-12-09

---

## 📋 升级前准备

### 1. 环境检查

确保你的 `.env` 文件包含以下配置：

```bash
# 私钥（用于签名交易）
PRIVATE_KEY=your_private_key_here

# 代理合约地址（V3 部署的代理地址）
PROXY_ADDRESS=0x...

# RPC 节点地址
RPC_URL=https://your-rpc-url

# Etherscan API Key（可选，用于验证合约）
ETHERSCAN_API_KEY=your_api_key
```

### 2. 备份当前状态

**记录以下信息**：
- 当前代理地址：`$PROXY_ADDRESS`
- 当前实现地址：通过 Etherscan 或脚本查询
- 当前版本：应该是 "V3"
- 提案数量和状态

**备份命令**：
```bash
# 查询当前版本
cast call $PROXY_ADDRESS "version()(string)" --rpc-url $RPC_URL

# 查询提案数量
cast call $PROXY_ADDRESS "proposalCount()(uint256)" --rpc-url $RPC_URL

# 查询所有者
cast call $PROXY_ADDRESS "owner()(address)" --rpc-url $RPC_URL
```

---

## 🚀 升级步骤

### 步骤 1: 编译 V4 合约

```bash
cd UUPS_SimpleVote
forge build
```

**预期输出**：
```
[⠊] Compiling...
[⠒] Compiling 1 files with 0.8.26
[⠢] Solc 0.8.26 finished in X.XXs
Compiler run successful!
```

### 步骤 2: 执行升级

**测试网升级**：
```bash
# 使用 Sepolia 测试网
forge script script/UpgradeToV4.s.sol:UpgradeToV4 \
    --rpc-url $RPC_URL \
    --broadcast \
    --verify \
    -vvvv
```

**主网升级**：
```bash
# ⚠️ 主网升级前务必在测试网充分测试！
forge script script/UpgradeToV4.s.sol:UpgradeToV4 \
    --rpc-url $MAINNET_RPC_URL \
    --broadcast \
    --verify \
    -vvvv
```

**预期输出**：
```
==========================================================
Upgrading SimpleVoting to V4
==========================================================
Proxy Address: 0x...
Deployer: 0x...

[Step 1] Deploying V4 Implementation...
V4 Implementation deployed at: 0x...

[Step 2] Current Version: V3

[Step 3] Upgrading to V4...

[Step 4] Verifying Upgrade...
New Version: V4

[Step 5] Proposal Migration Status:
Total Proposals: X

Proposal 1
  Title: ...
  Created: ...
  Active: true

==========================================================
Upgrade to V4 completed successfully!
==========================================================
```

### 步骤 3: 验证升级

运行测试脚本验证 V4 功能：

```bash
forge script script/TestV4Features.s.sol:TestV4Features \
    --rpc-url $RPC_URL \
    --broadcast \
    -vvvv
```

**测试覆盖**：
- ✅ 创建永久提案（无 duration）
- ✅ 手动控制提案状态
- ✅ 查询提案完整信息
- ✅ 废弃函数兼容性

---

## 🔍 升级验证清单

### 自动验证

脚本会自动验证以下内容：
- [x] V4 实现合约部署成功
- [x] 代理升级成功
- [x] `version()` 返回 "V4"
- [x] 现有提案状态正确迁移

### 手动验证

**1. 验证版本**：
```bash
cast call $PROXY_ADDRESS "version()(string)" --rpc-url $RPC_URL
# 预期输出: "V4"
```

**2. 验证提案数量保持一致**：
```bash
cast call $PROXY_ADDRESS "proposalCount()(uint256)" --rpc-url $RPC_URL
# 应该与升级前相同
```

**3. 验证提案状态迁移**：
```bash
# 查询第一个提案的状态
cast call $PROXY_ADDRESS "getProposalStatus(uint256)(bool)" 1 --rpc-url $RPC_URL
# 预期输出: true (如果 V3 未过期) 或 false (如果 V3 已过期)
```

**4. 测试创建新提案**（无 duration）：
```bash
# 调用 createProposal(string)
cast send $PROXY_ADDRESS "createProposal(string)(uint256)" "Test V4 Proposal" \
    --private-key $PRIVATE_KEY \
    --rpc-url $RPC_URL
```

**5. 测试状态控制**：
```bash
# 获取最新提案 ID
PROPOSAL_ID=$(cast call $PROXY_ADDRESS "proposalCount()(uint256)" --rpc-url $RPC_URL)

# 停用提案
cast send $PROXY_ADDRESS "setProposalStatus(uint256,bool)" $PROPOSAL_ID false \
    --private-key $PRIVATE_KEY \
    --rpc-url $RPC_URL

# 验证状态
cast call $PROXY_ADDRESS "getProposalStatus(uint256)(bool)" $PROPOSAL_ID --rpc-url $RPC_URL
# 预期输出: false

# 重新激活
cast send $PROXY_ADDRESS "setProposalStatus(uint256,bool)" $PROPOSAL_ID true \
    --private-key $PRIVATE_KEY \
    --rpc-url $RPC_URL
```

**6. 验证废弃函数兼容性**：
```bash
cast call $PROXY_ADDRESS "getProposalDeadline(uint256)(uint256)" $PROPOSAL_ID --rpc-url $RPC_URL
# 预期输出: 115792089237316195423570985008687907853269984665640564039457584007913129639935
# (即 type(uint256).max)
```

---

## 📊 升级影响分析

### 数据完整性

| 数据类型 | V3 状态 | V4 状态 | 说明 |
|---------|---------|---------|------|
| 提案数据 | ✅ 保留 | ✅ 保留 | 所有提案信息完整保留 |
| 投票记录 | ✅ 保留 | ✅ 保留 | 所有投票和 nullifier 计数保留 |
| Semaphore Group | ✅ 保留 | ✅ 保留 | 所有成员身份承诺保留 |
| 提案状态 | deadline 字段 | isActive 字段 | 智能迁移 |

### 功能变更

| 功能 | V3 行为 | V4 行为 |
|------|---------|---------|
| 创建提案 | 需要 duration | 无需 duration |
| 提案过期 | 自动（基于时间） | 手动（基于状态） |
| 状态控制 | 不可逆 | 可切换 |
| 永久提案 | ❌ 不支持 | ✅ 支持 |

### Gas 成本

| 操作 | V3 成本 | V4 成本 | 变化 |
|------|---------|---------|------|
| 创建提案 | 基准 | -5% | 减少 duration 参数 |
| 投票 | 基准 | 相同 | 无变化 |
| 状态查询 | N/A | 新增 | 低成本（view） |
| 状态控制 | N/A | 新增 | 中等成本 |

---

## 🛡️ 安全注意事项

### 1. 权限检查

**升级权限**：
- ✅ 仅合约所有者可执行升级
- ✅ UUPS 模式通过 `_authorizeUpgrade()` 保护

**状态控制权限**：
- ✅ 仅所有者可调用 `setProposalStatus()`
- ✅ 使用 `onlyOwner` 修饰符

### 2. 数据安全

**存储布局**：
- ✅ V4 存储布局与 V3 兼容（移除字段安全）
- ✅ UUPS 代理模式允许安全修改存储

**数据迁移**：
- ✅ `initializeV4()` 保护：仅可调用一次
- ✅ 所有历史数据保留完整

### 3. 回滚方案

如果升级后出现问题，可以回滚到 V3：

```bash
# 重新部署 V3 实现
forge create src/SimpleVotingV3.sol:SimpleVotingV3 \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY

# 通过代理降级到 V3
cast send $PROXY_ADDRESS "upgradeTo(address)" $V3_IMPLEMENTATION \
    --private-key $PRIVATE_KEY \
    --rpc-url $RPC_URL
```

⚠️ **注意**: 回滚后，V4 特定的状态数据（isActive）将丢失。

---

## 🔧 故障排查

### 问题 1: "Not owner" 错误

**原因**: 执行升级的地址不是合约所有者

**解决**:
```bash
# 检查当前所有者
cast call $PROXY_ADDRESS "owner()(address)" --rpc-url $RPC_URL

# 确保 PRIVATE_KEY 对应的地址是所有者
cast wallet address --private-key $PRIVATE_KEY
```

### 问题 2: "Proposal not exist" 错误

**原因**: 查询的提案 ID 不存在

**解决**:
```bash
# 查询总提案数
cast call $PROXY_ADDRESS "proposalCount()(uint256)" --rpc-url $RPC_URL

# 确保查询的 ID 在 1 到 proposalCount 之间
```

### 问题 3: Gas 估算失败

**原因**: 网络拥堵或 gas 限制过低

**解决**:
```bash
# 增加 gas 限制
forge script script/UpgradeToV4.s.sol:UpgradeToV4 \
    --rpc-url $RPC_URL \
    --broadcast \
    --gas-limit 10000000 \
    -vvvv
```

### 问题 4: "Upgrade failed: version mismatch"

**原因**: 升级未正确执行或 initializeV4() 失败

**解决**:
```bash
# 检查当前实现地址
cast call $PROXY_ADDRESS "implementation()(address)" --rpc-url $RPC_URL

# 手动调用 initializeV4()
cast send $PROXY_ADDRESS "initializeV4()" \
    --private-key $PRIVATE_KEY \
    --rpc-url $RPC_URL
```

---

## 📱 前端集成更新

升级后，前端需要更新以下部分：

### 1. 创建提案

**V3 代码**:
```javascript
const tx = await voting.createProposal(
    "Proposal Title",
    7 * 24 * 60 * 60 // 7 days
);
```

**V4 代码**:
```javascript
const tx = await voting.createProposal("Proposal Title");
// 无需 duration 参数
```

### 2. 状态检查

**V3 代码**:
```javascript
const deadline = await voting.getProposalDeadline(proposalId);
const isActive = Date.now() / 1000 < deadline;
```

**V4 代码**:
```javascript
const isActive = await voting.getProposalStatus(proposalId);
// 直接查询状态
```

### 3. 显示提案信息

**V4 新增**:
```javascript
const info = await voting.getProposalInfo(proposalId);
// {
//   id: BigNumber,
//   title: string,
//   groupId: BigNumber,
//   optionCount: BigNumber,
//   createdAt: BigNumber,
//   isActive: boolean
// }

displayProposal({
    title: info.title,
    status: info.isActive ? '进行中' : '已停用',
    created: new Date(info.createdAt * 1000)
});
```

### 4. 监听状态变更

**V4 新增**:
```javascript
voting.on("ProposalStatusChanged", (proposalId, isActive) => {
    console.log(`Proposal ${proposalId} is now ${isActive ? 'active' : 'inactive'}`);
    updateProposalStatus(proposalId, isActive);
});
```

---

## ✅ 升级后检查清单

### 合约验证
- [ ] `version()` 返回 "V4"
- [ ] `proposalCount` 与升级前一致
- [ ] 现有提案数据完整
- [ ] 新建提案成功（无 duration）

### 功能测试
- [ ] `setProposalStatus()` 可正常切换状态
- [ ] `getProposalStatus()` 返回正确状态
- [ ] `getProposalInfo()` 返回完整信息
- [ ] `joinProposal()` 检查 isActive
- [ ] `vote()` 检查 isActive

### 兼容性测试
- [ ] `getProposalDeadline()` 返回 max uint256
- [ ] 旧前端仍可查询提案（向后兼容）

### 安全验证
- [ ] 仅所有者可升级
- [ ] 仅所有者可控制状态
- [ ] 所有历史数据保留

---

## 📚 相关文档

- [SimpleVotingV4 设计规范](./SimpleVotingV4_Design.md)
- [SimpleVotingV4 源码](../src/SimpleVotingV4.sol)
- [升级脚本](../script/UpgradeToV4.s.sol)
- [测试脚本](../script/TestV4Features.s.sol)

---

## 🆘 支持

如遇问题，请联系：
- **GitHub**: https://github.com/Im-Sue/
- **Telegram**: @Sue_muyu

---

**升级指南版本**: 1.0
**最后更新**: 2025-12-09
**状态**: ✅ 已完成
