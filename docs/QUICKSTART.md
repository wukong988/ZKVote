# SimpleVotingV2 快速开始指南

**作者**: Sue
**更新时间**: 2025-12-06

---

## 🎯 5 分钟快速开始

### 前提条件

✅ Foundry 已安装 (正在安装中...)

### Step 1: 安装 Semaphore 依赖

```bash
cd /home/sue/dev/my_first_zk/UUPS_SimpleVote
./install_semaphore.sh
```

### Step 2: 编译合约

```bash
~/.foundry/bin/forge build
```

### Step 3: 运行测试

```bash
~/.foundry/bin/forge test -vv
```

### Step 4: 部署到本地测试网

**终端 1 - 启动 Anvil**:
```bash
~/.foundry/bin/anvil
```

**终端 2 - 部署合约**:
```bash
~/.foundry/bin/forge script script/DeployV2.s.sol \
  --rpc-url http://localhost:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

---

## 📋 合约使用示例

### 创建提案

```bash
# 使用 cast 与合约交互
PROXY=0x... # 你的代理合约地址

cast send $PROXY "createProposal(string,uint256)" \
  "选择新的 Logo 设计" \
  86400 \
  --rpc-url http://localhost:8545 \
  --private-key 0x...
```

### 添加选项

```bash
cast send $PROXY "addOption(uint256,string)" \
  1 \
  "方案 A：极简风格" \
  --rpc-url http://localhost:8545 \
  --private-key 0x...

cast send $PROXY "addOption(uint256,string)" \
  1 \
  "方案 B：科技感" \
  --rpc-url http://localhost:8545 \
  --private-key 0x...
```

### 查询提案

```bash
# 获取提案标题
cast call $PROXY "getProposalTitle(uint256)(string)" 1 \
  --rpc-url http://localhost:8545

# 获取所有选项
cast call $PROXY "getOptions(uint256)" 1 \
  --rpc-url http://localhost:8545

# 获取票数
cast call $PROXY "getVotes(uint256,uint256)(uint256)" 1 1 \
  --rpc-url http://localhost:8545
```

---

## 🔍 故障排查

### 问题 1: `forge: command not found`

**解决**:
```bash
# 检查 Foundry 安装
ls ~/.foundry/bin/

# 使用完整路径
~/.foundry/bin/forge --version

# 或添加到 PATH
export PATH="$HOME/.foundry/bin:$PATH"
```

### 问题 2: `Error: Could not find semaphore`

**解决**:
```bash
# 运行安装脚本
./install_semaphore.sh

# 或手动安装
~/.foundry/bin/forge install semaphore-protocol/semaphore --no-commit
```

### 问题 3: 编译错误

**解决**:
```bash
# 清理缓存
~/.foundry/bin/forge clean

# 重新编译
~/.foundry/bin/forge build --force
```

---

## 📚 更多资源

- 📖 [完整文档](./SIMPLEVOTINGV2_README.md)
- 📋 [实施方案](../.claudedocs/SemaphoreScheme/实施方案-详细设计.md)
- 🔧 [集成方案](../.claudedocs/SemaphoreScheme/03-集成方案.md)

---

## ⚡ 常用命令

```bash
# 编译
forge build

# 测试
forge test

# 查看 Gas 报告
forge test --gas-report

# 覆盖率
forge coverage

# 格式化代码
forge fmt

# 清理缓存
forge clean
```

---

**祝你使用愉快!** 🎉
