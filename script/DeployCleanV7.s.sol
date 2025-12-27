// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Script.sol";
import "../src/SimpleVotingV7.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

/**
 * @title DeployCleanV7
 * @author Sue
 * @notice 全新独立部署 V7 独立树版本
 * @dev 使用场景：V7 独立树方案的全新部署（不依赖旧代理）
 *
 * 部署特性:
 * - 每个用户独立 Merkle Tree
 * - 极快证明生成 (~0.5s)
 * - 部分匿名性 (教学场景)
 * - 完整的 UUPS 升级能力
 */
contract DeployCleanV7 is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address semaphoreAddress = vm.envAddress("SEMAPHORE_ADDRESS");

        require(semaphoreAddress != address(0), "SEMAPHORE_ADDRESS not set in .env");

        vm.startBroadcast(deployerPrivateKey);

        // 1. 部署 V7 实现合约
        console.log("=== Deploying SimpleVotingV7 Implementation ===");
        SimpleVotingV7 implementation = new SimpleVotingV7();
        console.log("Implementation deployed at:", address(implementation));

        // 2. 准备初始化数据（调用 initialize - 全新部署用）
        bytes memory initData = abi.encodeWithSelector(
            SimpleVotingV7.initialize.selector,
            semaphoreAddress
        );

        // 3. 部署 ERC1967Proxy
        console.log("\n=== Deploying ERC1967Proxy ===");
        ERC1967Proxy proxy = new ERC1967Proxy(
            address(implementation),
            initData
        );
        console.log("Proxy deployed at:", address(proxy));

        // 4. 验证初始化结果
        console.log("\n=== Verifying Initialization ===");
        SimpleVotingV7 voting = SimpleVotingV7(address(proxy));

        string memory version = voting.version();
        console.log("Version:", version);

        address semaphoreAddr = address(voting.semaphore());
        console.log("Semaphore address:", semaphoreAddr);

        uint256 count = voting.proposalCount();
        console.log("Initial proposalCount:", count);

        address owner = voting.owner();
        console.log("Contract owner:", owner);

        // 5. 验证结果正确性
        require(
            keccak256(bytes(version)) == keccak256(bytes("V7.0-IndependentTree")),
            "Version mismatch"
        );
        require(semaphoreAddr == semaphoreAddress, "Semaphore address mismatch");
        require(count == 0, "ProposalCount should be 0");
        require(owner == vm.addr(deployerPrivateKey), "Owner should be deployer");

        console.log("\n=== V7 Deployment Successful ===");
        console.log("Architecture: Independent Merkle Tree per User");
        console.log("Privacy Level: Partial Anonymity (Teaching Scenario)");
        console.log("Proof Generation: ~0.5s (10x faster)");
        console.log("");
        console.log("New Proxy Address:", address(proxy));
        console.log("Implementation Address:", address(implementation));
        console.log("");
        console.log("Save these addresses to your .env file:");
        console.log("PROXY_ADDRESS=", address(proxy));

        vm.stopBroadcast();
    }
}
