// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Script, console} from "forge-std/Script.sol";
import {SimpleVotingV7} from "../src/SimpleVotingV7.sol";
import {UUPSUpgradeable} from "openzeppelin-contracts/contracts/proxy/utils/UUPSUpgradeable.sol";

/**
 * @title UpgradeToV7
 * @author Sue
 * @notice 升级脚本 - SimpleVotingV6 → V7 (极简隐私版本)
 *
 * @dev 升级说明:
 * V7 核心改进:
 * - ✅ 完全移除 voteCount 统计
 * - ✅ vote() 函数不接收 optionId 参数
 * - ✅ 链上完全无法追踪投票选项
 * - ✅ 保留 ZK 身份验证和防双投机制
 * - ✅ 降低 Gas 成本约 44%
 *
 * @dev 升级流程:
 * 1. 部署 SimpleVotingV7 新实现合约
 * 2. 通过代理调用 upgradeToAndCall()
 * 3. 执行 initializeV7() 初始化
 * 4. 验证升级成功
 *
 * @dev 数据兼容性:
 * - ✅ 历史提案数据保留 (proposalCount, proposals)
 * - ✅ 所有权保留 (_owner)
 * - ✅ V6 历史票数仍在存储槽中 (但 V7 不再使用)
 * - ✅ 新投票使用 V7 隐私逻辑
 *
 * 使用方法:
 * forge script script/UpgradeToV7.s.sol \
 *   --rpc-url $SEPOLIA_RPC \
 *   --broadcast \
 *   --verify \
 *   -vvvv
 */
contract UpgradeToV7 is Script {
    /// @notice SimpleVotingV7 新实现合约
    SimpleVotingV7 public newImplementation;

    /// @notice 现有代理合约地址 (需从环境变量读取)
    address public proxyAddress;

    /**
     * @notice 升级主函数
     */
    function run() external {
        // 1. 获取部署者私钥
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        // 2. 获取代理合约地址
        proxyAddress = vm.envAddress("PROXY_ADDRESS");
        require(proxyAddress != address(0), "PROXY_ADDRESS not set");

        console.log("====================================");
        console.log("Upgrade SimpleVotingV6 -> V7");
        console.log("====================================");
        console.log("Deployer:", deployer);
        console.log("Proxy Address:", proxyAddress);

        // 3. 开始部署
        vm.startBroadcast(deployerPrivateKey);

        // 4. 部署 V7 新实现合约
        console.log("\n[Step 1] Deploying SimpleVotingV7 implementation...");
        newImplementation = new SimpleVotingV7();
        console.log("V7 Implementation deployed at:", address(newImplementation));

        // 5. 准备初始化数据
        // V7 不需要更换 Semaphore 地址,传 address(0) 保持不变
        bytes memory initData = abi.encodeCall(
            SimpleVotingV7.initializeV7,
            (address(0))
        );

        // 6. 执行升级
        console.log("\n[Step 2] Upgrading proxy to V7...");
        UUPSUpgradeable(proxyAddress).upgradeToAndCall(
            address(newImplementation),
            initData
        );
        console.log("Upgrade successful!");

        // 7. 验证升级
        console.log("\n[Step 3] Verifying upgrade...");
        SimpleVotingV7 upgradedVoting = SimpleVotingV7(proxyAddress);

        string memory version = upgradedVoting.version();
        address owner = upgradedVoting.owner();
        uint256 proposalCount = upgradedVoting.proposalCount();

        console.log("Version:", version);
        console.log("Owner:", owner);
        console.log("Proposal Count:", proposalCount);

        // 8. 验证关键特性
        require(
            keccak256(bytes(version)) == keccak256(bytes("V7.0-PrivacyFirst")),
            "Version mismatch"
        );
        require(owner == deployer, "Owner mismatch");

        console.log("\n====================================");
        console.log("V7 Upgrade Complete!");
        console.log("====================================");
        console.log("Key Features:");
        console.log("- Complete privacy: No voteCount tracking");
        console.log("- Simplified vote(): No optionId parameter");
        console.log("- Gas cost reduced by ~44%");
        console.log("- Educational focus: ZK anonymity demonstration");
        console.log("====================================");

        vm.stopBroadcast();

        // 9. 保存部署信息
        console.log("\n[Step 4] Saving deployment info...");
        string memory deploymentInfo = string(
            abi.encodePacked(
                "V7 Implementation: ",
                _addressToString(address(newImplementation)),
                "\n",
                "Proxy: ",
                _addressToString(proxyAddress),
                "\n",
                "Owner: ",
                _addressToString(owner),
                "\n",
                "Version: ",
                version,
                "\n",
                "Proposal Count: ",
                _uintToString(proposalCount)
            )
        );

        console.log("\n", deploymentInfo);
    }

    /**
     * @notice 地址转字符串 (辅助函数)
     */
    function _addressToString(address _addr) internal pure returns (string memory) {
        bytes memory s = new bytes(42);
        s[0] = "0";
        s[1] = "x";
        for (uint256 i = 0; i < 20; i++) {
            bytes1 b = bytes1(uint8(uint256(uint160(_addr)) / (2 ** (8 * (19 - i)))));
            bytes1 hi = bytes1(uint8(b) / 16);
            bytes1 lo = bytes1(uint8(b) - 16 * uint8(hi));
            s[2 * i + 2] = _char(hi);
            s[2 * i + 3] = _char(lo);
        }
        return string(s);
    }

    /**
     * @notice 字节转字符 (辅助函数)
     */
    function _char(bytes1 b) internal pure returns (bytes1 c) {
        if (uint8(b) < 10) return bytes1(uint8(b) + 0x30);
        else return bytes1(uint8(b) + 0x57);
    }

    /**
     * @notice uint256 转字符串 (辅助函数)
     */
    function _uintToString(uint256 _i) internal pure returns (string memory) {
        if (_i == 0) {
            return "0";
        }
        uint256 j = _i;
        uint256 len;
        while (j != 0) {
            len++;
            j /= 10;
        }
        bytes memory bstr = new bytes(len);
        uint256 k = len;
        while (_i != 0) {
            k = k - 1;
            uint8 temp = (48 + uint8(_i - (_i / 10) * 10));
            bytes1 b1 = bytes1(temp);
            bstr[k] = b1;
            _i /= 10;
        }
        return string(bstr);
    }
}
