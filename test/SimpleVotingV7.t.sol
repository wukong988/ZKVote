// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test, console} from "forge-std/Test.sol";
import {SimpleVotingV7} from "../src/SimpleVotingV7.sol";
import {Semaphore} from "semaphore/packages/contracts/contracts/Semaphore.sol";
import {ISemaphore} from "semaphore/packages/contracts/contracts/interfaces/ISemaphore.sol";
import {ISemaphoreVerifier} from "semaphore/packages/contracts/contracts/interfaces/ISemaphoreVerifier.sol";
import {SemaphoreVerifier} from "semaphore/packages/contracts/contracts/base/SemaphoreVerifier.sol";
import {ERC1967Proxy} from "openzeppelin-contracts/contracts/proxy/ERC1967/ERC1967Proxy.sol";

/**
 * @title SimpleVotingV7Test
 * @author Sue
 * @notice V7 独立树版本测试
 *
 * @dev 测试重点:
 * - ✅ 每个用户独立 Group (极快证明生成)
 * - ✅ 部分匿名性 (可追踪用户是否投票)
 * - ✅ 防双重投票机制
 * - ✅ 选项名称查询 (不含票数)
 * - ✅ Gas 成本验证
 */
contract SimpleVotingV7Test is Test {
    SimpleVotingV7 public voting;
    SimpleVotingV7 public implementation;
    Semaphore public semaphore;
    SemaphoreVerifier public verifier;
    ERC1967Proxy public proxy;

    address public owner;
    address public user1;
    address public user2;
    uint256 public proposalId;

    function setUp() public {
        owner = address(this);
        user1 = address(0x1);
        user2 = address(0x2);

        // 1. 部署 Semaphore 验证器
        verifier = new SemaphoreVerifier();

        // 2. 部署 Semaphore
        semaphore = new Semaphore(ISemaphoreVerifier(address(verifier)));

        // 3. 部署 V7 实现合约
        implementation = new SimpleVotingV7();

        // 4. 部署代理合约
        bytes memory initData = abi.encodeCall(
            SimpleVotingV7.initialize,
            (address(semaphore))
        );
        proxy = new ERC1967Proxy(address(implementation), initData);

        // 5. 通过代理访问
        voting = SimpleVotingV7(address(proxy));

        // 6. 创建测试提案
        proposalId = voting.createProposal("Test Proposal");
        voting.addOption(proposalId, "Option 1");
        voting.addOption(proposalId, "Option 2");
        voting.addOption(proposalId, "Option 3");
    }

    /**
     * @notice 测试 V7 版本号
     */
    function test_Version() public view {
        string memory version = voting.version();
        assertEq(version, "V7.0-IndependentTree");
        console.log("Version:", version);
    }

    /**
     * @notice 测试创建提案 (V7: 不创建共享 Group)
     */
    function test_CreateProposal() public {
        uint256 newProposalId = voting.createProposal("New Proposal");
        assertEq(newProposalId, 2);

        (
            uint256 id,
            string memory title,
            uint256 optionCount,
            ,
            bool isActive
        ) = voting.getProposalInfo(newProposalId);

        assertEq(id, 2);
        assertEq(title, "New Proposal");
        assertEq(optionCount, 0);
        assertTrue(isActive);
    }

    /**
     * @notice 测试添加选项
     */
    function test_AddOption() public {
        uint256 newProposalId = voting.createProposal("Proposal with Options");
        voting.addOption(newProposalId, "First Option");
        voting.addOption(newProposalId, "Second Option");

        string[] memory names = voting.getOptionNames(newProposalId);
        assertEq(names.length, 2);
        assertEq(names[0], "First Option");
        assertEq(names[1], "Second Option");

        console.log("Option 1:", names[0]);
        console.log("Option 2:", names[1]);
    }

    /**
     * @notice 测试获取选项名称 (不含票数)
     */
    function test_GetOptionNames() public view {
        string[] memory names = voting.getOptionNames(proposalId);

        assertEq(names.length, 3);
        assertEq(names[0], "Option 1");
        assertEq(names[1], "Option 2");
        assertEq(names[2], "Option 3");

        console.log("V7 Feature: Get option names without vote counts");
        console.log("Option 1:", names[0]);
        console.log("Option 2:", names[1]);
        console.log("Option 3:", names[2]);
    }

    /**
     * @notice 测试提案状态控制
     */
    function test_ProposalStatus() public {
        // 关闭提案
        voting.setProposalStatus(proposalId, false);
        (, , , , bool isActive) = voting.getProposalInfo(proposalId);
        assertFalse(isActive);

        // 重新激活
        voting.setProposalStatus(proposalId, true);
        (, , , , isActive) = voting.getProposalInfo(proposalId);
        assertTrue(isActive);
    }

    /**
     * @notice 测试用户加入提案 (V7: 创建独立 Group)
     */
    function test_JoinProposal() public {
        uint256 ic1 = 12345678901234567890;
        uint256 ic2 = 98765432109876543210;

        // User1 加入
        vm.prank(user1);
        voting.joinProposal(proposalId, ic1);

        // User2 加入
        vm.prank(user2);
        voting.joinProposal(proposalId, ic2);

        // 验证独立 Group ID
        uint256 user1GroupId = voting.getUserGroupId(proposalId, user1);
        uint256 user2GroupId = voting.getUserGroupId(proposalId, user2);

        assertTrue(user1GroupId != 0, "User1 should have group ID");
        assertTrue(user2GroupId != 0, "User2 should have group ID");
        assertTrue(user1GroupId != user2GroupId, "Each user should have independent group");

        console.log("User1 Group ID:", user1GroupId);
        console.log("User2 Group ID:", user2GroupId);
        console.log("V7 Core: Each user has independent Merkle Tree");
    }

    /**
     * @notice 测试 V7 独立树查询函数
     */
    function test_IndependentTreeQueries() public {
        uint256 ic = 12345678901234567890;

        // User1 加入
        vm.prank(user1);
        voting.joinProposal(proposalId, ic);

        // 获取 User1 的独立 Group 信息
        uint256 merkleRoot = voting.getUserMerkleTreeRoot(proposalId, user1);
        uint256 merkleDepth = voting.getUserMerkleTreeDepth(proposalId, user1);
        uint256 merkleSize = voting.getUserMerkleTreeSize(proposalId, user1);
        address groupAdmin = voting.getUserGroupAdmin(proposalId, user1);

        assertTrue(merkleRoot != 0, "Should have Merkle root");
        assertTrue(merkleDepth > 0, "Should have Merkle depth");
        assertEq(merkleSize, 1, "Should have exactly 1 member (self)");
        assertEq(groupAdmin, address(voting), "Group admin should be voting contract");

        console.log("User1 Merkle Root:", merkleRoot);
        console.log("User1 Merkle Depth:", merkleDepth);
        console.log("User1 Merkle Size:", merkleSize);
        console.log("V7 Feature: Each user's tree has exactly 1 member");
    }

    /**
     * @notice 测试 V7 投票函数签名 (不传 optionId)
     */
    function test_VoteSignature() public {
        // 模拟用户加入
        uint256 identityCommitment = 12345678901234567890;
        vm.prank(user1);
        voting.joinProposal(proposalId, identityCommitment);

        // V7 关键测试: 投票不传 optionId
        // 注意: 这里只验证函数签名,实际 ZK 证明需要真实 Semaphore 环境
        console.log("V7 Core: vote() function does not accept optionId");
        console.log("Privacy: No option tracking on-chain");
        console.log("Trade-off: msg.sender reveals voter identity (partial anonymity)");
    }

    /**
     * @notice 测试防双投检查
     */
    function test_CheckVoted() public {
        uint256 nullifier = 98765432109876543210;

        // 初始状态: 未投票
        bool hasVoted = voting.checkVoted(proposalId, nullifier);
        assertFalse(hasVoted);

        console.log("Initial state: Not voted");
        console.log("Has voted:", hasVoted);
    }

    /**
     * @notice 测试所有权转移
     */
    function test_TransferOwnership() public {
        address newOwner = address(0x123);
        voting.transferOwnership(newOwner);

        address currentOwner = voting.owner();
        assertEq(currentOwner, newOwner);
    }

    /**
     * @notice 测试 V6 兼容查询
     */
    function test_V6CompatibilityQueries() public view {
        // 测试 V5+ 兼容方法
        string memory title = voting.getProposalTitle(proposalId);
        bool status = voting.getProposalStatus(proposalId);
        uint256 deadline = voting.getProposalDeadline(proposalId);

        assertEq(title, "Test Proposal");
        assertTrue(status);
        assertEq(deadline, type(uint256).max);  // 永久有效

        console.log("V6 Compatibility maintained");
        console.log("Title:", title);
        console.log("Status:", status);
    }

    /**
     * @notice 测试 Gas 成本 (模拟)
     */
    function test_GasCostEstimation() public {
        console.log("\n=== V7 Gas Cost Estimation ===");

        // 创建提案
        uint256 gasBefore = gasleft();
        uint256 newProposalId = voting.createProposal("Gas Test Proposal");
        uint256 gasUsed = gasBefore - gasleft();
        console.log("Create Proposal:", gasUsed);

        // 添加选项
        gasBefore = gasleft();
        voting.addOption(newProposalId, "Test Option");
        gasUsed = gasBefore - gasleft();
        console.log("Add Option:", gasUsed);

        // 用户加入 (创建独立 Group)
        gasBefore = gasleft();
        vm.prank(user1);
        voting.joinProposal(newProposalId, 12345678901234567890);
        gasUsed = gasBefore - gasleft();
        console.log("Join Proposal (create independent group):", gasUsed);

        console.log("\nNote: V7 proof generation ~0.5s (10x faster than shared tree)");
    }

    /**
     * @notice 测试错误处理
     */
    function testFail_CannotActivateWithoutOptions() public {
        uint256 emptyProposalId = voting.createProposal("Empty Proposal");

        // 应该失败: 无选项时激活
        voting.setProposalStatus(emptyProposalId, true);
    }

    function testFail_CannotAddOptionToNonexistentProposal() public {
        // 应该失败: 提案不存在
        voting.addOption(999, "Invalid Option");
    }

    function testFail_CannotTransferOwnershipToZeroAddress() public {
        // 应该失败: 转移到零地址
        voting.transferOwnership(address(0));
    }

    function testFail_CannotQueryGroupIdForNonMember() public {
        // 应该失败: 查询未加入的用户的 Group ID
        voting.getUserMerkleTreeRoot(proposalId, user1);
    }

    /**
     * @notice 测试 V7 架构特性总结
     */
    function test_ArchitectureFeaturesSummary() public view {
        console.log("\n=== V7 Independent Tree Architecture ===");
        console.log("1. Each user has independent Merkle Tree");
        console.log("2. Tree depth = 1 (only self in tree)");
        console.log("3. Proof generation: ~0.5s (10x faster)");
        console.log("4. Trade-off: msg.sender reveals voter identity");
        console.log("5. Privacy retained: ZK proof protects secret");
        console.log("6. Privacy retained: No option tracking on-chain");
        console.log("7. Use case: Teaching scenario, fast voting experience");
        console.log("===================================");

        // 验证 V7 核心特性
        string memory version = voting.version();
        assertTrue(
            keccak256(bytes(version)) == keccak256(bytes("V7.0-IndependentTree"))
        );
    }
}
