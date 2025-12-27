# SimpleVotingV4 设计规范

**作者**: Sue
**GitHub**: https://github.com/Im-Sue/
**TG**: @Sue_muyu
**版本**: V4
**创建日期**: 2025-12-09

---

## 🎯 设计目标

**核心需求**: 去除提案的时间限制，使创建的提案永久有效。

**设计原则**:
- ✅ 完全移除基于时间的过期机制
- ✅ 提供灵活的提案状态管理
- ✅ 保持与 V3 的升级兼容性
- ✅ 维持 ZK 匿名投票核心功能
- ✅ 保留 UUPS 可升级性

---

## 📊 V3 → V4 变更总览

### 核心变更

| 类别 | V3 | V4 | 变更类型 |
|------|----|----|----------|
| **提案生命周期** | 基于时间（deadline） | 基于状态（isActive） | 🔄 重大变更 |
| **提案创建** | 需要 duration 参数 | 无需 duration 参数 | ✏️ 修改 |
| **状态控制** | 自动过期 | 手动控制 | ✨ 新增 |
| **投票限制** | 时间检查 | 状态检查 | 🔄 修改 |

### 影响范围

**数据结构**:
- ❌ 移除：`Proposal.deadline`
- ✅ 新增：`Proposal.isActive`

**函数修改**:
- `createProposal()` - 移除 duration 参数
- `joinProposal()` - deadline → isActive 检查
- `vote()` - deadline → isActive 检查
- `getProposalDeadline()` - 废弃（返回 max uint256）

**新增函数**:
- `setProposalStatus()` - 手动控制提案状态
- `getProposalStatus()` - 查询提案状态
- `getProposalInfo()` - 综合查询函数

**新增事件**:
- `ProposalStatusChanged` - 提案状态变更通知

---

## 🏗️ 数据结构设计

### Proposal 结构体（V4）

```solidity
/**
 * @dev 提案（V4 版本）
 */
struct Proposal {
    uint256 id;                                      // 提案 ID
    string title;                                    // 提案标题
    uint256 groupId;                                 // 对应的 Semaphore Group ID
    uint256 optionCount;                             // 选项数量
    mapping(uint256 => Option) options;              // 选项列表
    mapping(uint256 => uint256) nullifierVoteCount;  // nullifier => 投票次数
    uint256 createdAt;                               // 创建时间（保留用于历史记录）
    bool isActive;                                   // V4: 提案状态（替代 deadline）
}
```

**字段说明**:

| 字段 | 类型 | 说明 | V4 变更 |
|------|------|------|---------|
| `id` | uint256 | 提案唯一标识 | - |
| `title` | string | 提案标题 | - |
| `groupId` | uint256 | Semaphore Group ID | - |
| `optionCount` | uint256 | 投票选项数量 | - |
| `options` | mapping | 选项详情映射 | - |
| `nullifierVoteCount` | mapping | 投票次数记录 | - |
| `createdAt` | uint256 | 创建时间戳 | 保留（历史查询） |
| ~~`deadline`~~ | ~~uint256~~ | ~~截止时间戳~~ | ❌ **移除** |
| `isActive` | bool | 提案激活状态 | ✨ **新增** |

**存储优化**:
- 移除 `deadline` 节省 32 字节
- 新增 `isActive` 占用 1 字节
- 净节省: **31 字节/提案**

---

## 🔧 函数接口设计

### 1. 修改的函数

#### `createProposal()` - 创建提案

**V3 签名**:
```solidity
function createProposal(string memory title, uint256 duration)
    external onlyOwner returns (uint256)
```

**V4 签名**:
```solidity
function createProposal(string memory title)
    external onlyOwner returns (uint256)
```

**变更说明**:
- ❌ 移除 `duration` 参数
- ✅ 提案默认创建为激活状态（`isActive = true`）
- ✅ 保留 `createdAt` 字段用于历史记录

**实现逻辑**:
```solidity
function createProposal(
    string memory title
) external onlyOwner returns (uint256) {
    require(bytes(title).length > 0, "Title cannot be empty");

    proposalCount++;
    Proposal storage p = proposals[proposalCount];

    p.id = proposalCount;
    p.title = title;
    p.groupId = proposalCount;
    p.createdAt = block.timestamp;
    p.isActive = true;  // V4: 默认激活

    _createGroup(p.groupId, _owner);

    emit ProposalCreated(proposalCount, title, p.groupId);

    return proposalCount;
}
```

---

#### `joinProposal()` - 加入提案

**变更说明**:
- 🔄 时间检查 → 状态检查
- `require(block.timestamp < p.deadline, "Proposal expired")`
- → `require(p.isActive, "Proposal not active")`

**实现逻辑**:
```solidity
function joinProposal(
    uint256 proposalId,
    uint256 identityCommitment
) external {
    Proposal storage p = proposals[proposalId];
    require(bytes(p.title).length != 0, "Proposal not exist");
    require(p.isActive, "Proposal not active");  // V4: 状态检查

    _addMember(p.groupId, identityCommitment);
    emit MemberJoined(proposalId, p.groupId, identityCommitment);
}
```

---

#### `vote()` - 匿名投票

**变更说明**:
- 🔄 时间检查 → 状态检查
- `require(block.timestamp < p.deadline, "Voting ended")`
- → `require(p.isActive, "Voting not active")`

**实现逻辑**:
```solidity
function vote(
    uint256 proposalId,
    uint256 optionId,
    uint256 merkleTreeDepth,
    uint256 merkleTreeRoot,
    uint256 nullifier,
    uint256[8] calldata proof
) external {
    Proposal storage p = proposals[proposalId];

    // 业务逻辑验证
    require(bytes(p.title).length != 0, "Proposal not exist");
    require(p.isActive, "Voting not active");  // V4: 状态检查
    require(optionId > 0 && optionId <= p.optionCount, "Invalid option");

    // ZK 证明验证
    ISemaphore.SemaphoreProof memory semaphoreProof = ISemaphore.SemaphoreProof({
        merkleTreeDepth: merkleTreeDepth,
        merkleTreeRoot: merkleTreeRoot,
        nullifier: nullifier,
        message: optionId,
        scope: proposalId,
        points: proof
    });

    semaphore.validateProof(p.groupId, semaphoreProof);

    // 记录投票
    p.options[optionId].voteCount++;
    p.nullifierVoteCount[nullifier]++;

    emit VoteCast(proposalId, optionId, nullifier);
}
```

---

#### `getProposalDeadline()` - 获取截止时间（废弃）

**变更说明**:
- 🔄 标记为废弃（Deprecated）
- ✅ 为兼容性保留，始终返回 `type(uint256).max`（永久有效）

**实现逻辑**:
```solidity
/**
 * @notice 获取提案截止时间（V4 废弃）
 * @dev 为兼容性保留，始终返回 type(uint256).max
 * @deprecated 使用 getProposalStatus() 替代
 */
function getProposalDeadline(uint256 proposalId)
    external
    view
    returns (uint256)
{
    Proposal storage p = proposals[proposalId];
    require(bytes(p.title).length != 0, "Proposal not exist");
    return type(uint256).max;  // 永久有效
}
```

---

### 2. 新增的函数

#### `setProposalStatus()` - 设置提案状态

**目的**: 允许所有者手动控制提案的激活/停用状态

**签名**:
```solidity
function setProposalStatus(uint256 proposalId, bool isActive)
    external onlyOwner
```

**参数**:
- `proposalId` - 提案 ID
- `isActive` - 目标状态（true=激活, false=停用）

**实现逻辑**:
```solidity
function setProposalStatus(
    uint256 proposalId,
    bool isActive
) external onlyOwner {
    Proposal storage p = proposals[proposalId];
    require(bytes(p.title).length != 0, "Proposal not exist");

    p.isActive = isActive;

    emit ProposalStatusChanged(proposalId, isActive);
}
```

**使用场景**:
- ✅ 暂停存在问题的提案
- ✅ 重新激活之前停用的提案
- ✅ 灵活管理提案生命周期

---

#### `getProposalStatus()` - 查询提案状态

**目的**: 查询提案当前激活状态

**签名**:
```solidity
function getProposalStatus(uint256 proposalId)
    external view returns (bool)
```

**返回值**:
- `true` - 提案激活中，可投票
- `false` - 提案已停用，不可投票

**实现逻辑**:
```solidity
function getProposalStatus(uint256 proposalId)
    external
    view
    returns (bool)
{
    Proposal storage p = proposals[proposalId];
    require(bytes(p.title).length != 0, "Proposal not exist");
    return p.isActive;
}
```

---

#### `getProposalInfo()` - 综合查询函数

**目的**: 一次调用获取提案完整信息

**签名**:
```solidity
function getProposalInfo(uint256 proposalId)
    external view
    returns (
        uint256 id,
        string memory title,
        uint256 groupId,
        uint256 optionCount,
        uint256 createdAt,
        bool isActive
    )
```

**返回值**:
| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | uint256 | 提案 ID |
| `title` | string | 提案标题 |
| `groupId` | uint256 | Semaphore Group ID |
| `optionCount` | uint256 | 选项数量 |
| `createdAt` | uint256 | 创建时间戳 |
| `isActive` | bool | 激活状态 |

**实现逻辑**:
```solidity
function getProposalInfo(uint256 proposalId)
    external
    view
    returns (
        uint256 id,
        string memory title,
        uint256 groupId,
        uint256 optionCount,
        uint256 createdAt,
        bool isActive
    )
{
    Proposal storage p = proposals[proposalId];
    require(bytes(p.title).length != 0, "Proposal not exist");

    return (
        p.id,
        p.title,
        p.groupId,
        p.optionCount,
        p.createdAt,
        p.isActive
    );
}
```

**优点**:
- ✅ 减少多次调用的 gas 成本
- ✅ 简化前端集成逻辑
- ✅ 提供完整的提案视图

---

### 3. 事件设计

#### `ProposalCreated` - 提案创建事件（修改）

**V3 签名**:
```solidity
event ProposalCreated(
    uint256 indexed proposalId,
    string title,
    uint256 groupId,
    uint256 deadline  // V4: 移除
);
```

**V4 签名**:
```solidity
event ProposalCreated(
    uint256 indexed proposalId,
    string title,
    uint256 groupId
);
```

**变更说明**:
- ❌ 移除 `deadline` 参数
- ✅ 简化事件结构

---

#### `ProposalStatusChanged` - 状态变更事件（新增）

**签名**:
```solidity
event ProposalStatusChanged(
    uint256 indexed proposalId,
    bool isActive
);
```

**触发时机**:
- `setProposalStatus()` 调用时
- `initializeV4()` 升级时（批量设置）

**参数**:
- `proposalId` - 提案 ID（索引）
- `isActive` - 新状态

**使用场景**:
- 前端实时监听提案状态变化
- 链下系统同步提案状态
- 审计和历史追踪

---

## 🔄 升级兼容性方案

### 推荐方案：直接升级

**优点**:
- ✅ 干净的数据结构（无冗余字段）
- ✅ 节省存储成本（每提案 31 字节）
- ✅ 清晰的语义（状态 vs 时间）

**步骤**:

#### 1. 部署 V4 实现合约

```bash
forge create src/SimpleVotingV4.sol:SimpleVotingV4 \
    --rpc-url <RPC_URL> \
    --private-key <PRIVATE_KEY>
```

#### 2. 升级代理合约

```solidity
// 使用代理合约调用
proxy.upgradeToAndCall(
    newImplementation,
    abi.encodeCall(SimpleVotingV4.initializeV4, ())
);
```

#### 3. V4 初始化函数

**`initializeV4()` 实现**:

```solidity
/**
 * @notice V4 升级后初始化
 * @dev 智能迁移现有提案状态
 */
function initializeV4() external onlyOwner {
    // 遍历所有现有提案
    for (uint256 i = 1; i <= proposalCount; i++) {
        Proposal storage p = proposals[i];

        // 跳过无效提案
        if (bytes(p.title).length == 0) {
            continue;
        }

        // 根据原 deadline 设置状态
        // V3 未过期提案 → 激活
        // V3 已过期提案 → 停用
        p.isActive = (block.timestamp < p.deadline);
    }

    emit ContractUpgraded("V3", "V4");
}
```

**迁移逻辑**:

| V3 提案状态 | V3 deadline | V4 isActive | 说明 |
|------------|-------------|-------------|------|
| 进行中 | > block.timestamp | `true` | 可继续投票 |
| 已过期 | < block.timestamp | `false` | 需手动激活 |

**数据完整性**:
- ✅ 所有提案数据保留
- ✅ 所有投票记录保留
- ✅ 所有 Semaphore Group 保留
- ✅ 历史 `createdAt` 保留

---

### 备选方案：软兼容（不推荐）

**实现**:

```solidity
struct Proposal {
    // ... 其他字段
    uint256 createdAt;
    uint256 deadline;      // V4: 已废弃，仅用于兼容
    bool isActive;         // V4: 实际使用的状态字段
}
```

**缺点**:
- ❌ 浪费存储空间（每提案 32 字节）
- ❌ 语义混淆（两个状态字段）
- ❌ 维护复杂度增加

**不推荐原因**:
UUPS 代理模式允许安全修改存储布局（移除字段），推荐使用直接升级方案。

---

## 📋 升级检查清单

### 部署前

- [ ] V4 合约编译通过
- [ ] 单元测试覆盖率 >90%
- [ ] Gas 优化验证
- [ ] 安全审计完成

### 升级时

- [ ] 备份当前代理地址和状态
- [ ] 部署 V4 实现合约
- [ ] 验证实现合约代码
- [ ] 执行 `upgradeToAndCall()`
- [ ] 调用 `initializeV4()`
- [ ] 验证升级成功

### 升级后

- [ ] 验证 `version()` 返回 "V4"
- [ ] 检查现有提案状态迁移正确
- [ ] 测试创建新提案（无 duration）
- [ ] 测试 `setProposalStatus()` 功能
- [ ] 验证投票功能正常
- [ ] 前端更新集成测试

---

## 🎯 使用示例

### 创建永久提案

```solidity
// V3: 需要指定持续时间
uint256 proposalId = voting.createProposal("What's your favorite color?", 7 days);

// V4: 无需时间参数，永久有效
uint256 proposalId = voting.createProposal("What's your favorite color?");
```

### 手动控制提案状态

```solidity
// 暂停提案（例如：发现问题）
voting.setProposalStatus(proposalId, false);

// 重新激活提案（问题解决后）
voting.setProposalStatus(proposalId, true);
```

### 查询提案完整信息

```solidity
(
    uint256 id,
    string memory title,
    uint256 groupId,
    uint256 optionCount,
    uint256 createdAt,
    bool isActive
) = voting.getProposalInfo(proposalId);

console.log("Proposal:", title);
console.log("Status:", isActive ? "Active" : "Inactive");
console.log("Created:", createdAt);
```

### 前端集成示例

```javascript
// 监听提案状态变化
voting.on("ProposalStatusChanged", (proposalId, isActive) => {
    console.log(`Proposal ${proposalId} is now ${isActive ? 'active' : 'inactive'}`);
    updateUI(proposalId, isActive);
});

// 获取提案信息
const info = await voting.getProposalInfo(proposalId);
displayProposal({
    id: info.id,
    title: info.title,
    status: info.isActive ? '进行中' : '已停用',
    createdAt: new Date(info.createdAt * 1000)
});
```

---

## ⚠️ 注意事项

### 安全考虑

1. **状态控制权限**
   - ✅ 仅所有者可调用 `setProposalStatus()`
   - ✅ 使用 `onlyOwner` 修饰符保护

2. **升级安全**
   - ✅ UUPS 模式下仅所有者可升级
   - ✅ `_authorizeUpgrade()` 权限检查

3. **数据完整性**
   - ✅ `initializeV4()` 仅可调用一次
   - ✅ 迁移逻辑保留所有历史数据

### Gas 优化

1. **存储优化**
   - 移除 `deadline` 节省 31 字节/提案
   - `isActive` 使用 bool（1 字节）

2. **查询优化**
   - `getProposalInfo()` 减少多次调用

3. **批量操作**
   - `initializeV4()` 使用循环批量设置

### 兼容性

1. **向后兼容**
   - ✅ `getProposalDeadline()` 保留（返回 max uint256）
   - ✅ V3 调用者可继续使用旧接口

2. **前端适配**
   - 🔄 需更新创建提案的调用（移除 duration）
   - 🔄 需更新状态检查逻辑（deadline → isActive）

---

## 📊 V3 vs V4 对比总结

| 特性 | V3 | V4 | 优势 |
|------|----|----|------|
| **提案生命周期** | 基于时间自动过期 | 基于状态手动控制 | 灵活性 ⬆️ |
| **创建参数** | 需要 duration | 无需 duration | 简洁性 ⬆️ |
| **存储成本** | 基准 | -31 字节/提案 | 成本 ⬇️ |
| **状态管理** | 自动（不可逆） | 手动（可切换） | 控制力 ⬆️ |
| **永久提案** | ❌ 不支持 | ✅ 支持 | 功能性 ⬆️ |
| **ZK 匿名性** | ✅ 完整 | ✅ 完整 | 保持一致 |
| **可升级性** | ✅ UUPS | ✅ UUPS | 保持一致 |

---

## 🚀 下一步行动

### 开发阶段

1. ✅ 完成设计规范（本文档）
2. ⏳ 实现 V4 合约代码
3. ⏳ 编写单元测试
4. ⏳ Gas 优化分析
5. ⏳ 安全审计

### 部署阶段

1. ⏳ 测试网部署和测试
2. ⏳ 主网部署准备
3. ⏳ 升级执行
4. ⏳ 前端集成更新

### 文档阶段

1. ⏳ 用户迁移指南
2. ⏳ API 文档更新
3. ⏳ 前端集成示例

---

## 📚 相关文档

- [SimpleVotingV3 源码](../src/SimpleVotingV3.sol)
- [UUPS 代理模式](https://docs.openzeppelin.com/contracts/4.x/api/proxy#UUPSUpgradeable)
- [Semaphore 协议](https://semaphore.pse.dev/)

---

**设计完成日期**: 2025-12-09
**设计版本**: 1.0
**状态**: ✅ 设计完成，待实现
