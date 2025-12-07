// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {DaoTreasury} from "../src/DaoTreasury.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract MockToken is ERC20 {
    constructor(
        string memory name_,
        string memory symbol_
    ) ERC20(name_, symbol_) {}

    function mint(uint amount_) external {
        _mint(msg.sender, amount_);
    }
}

contract DaoTreasuryTest is Test {
    DaoTreasury daoTreasury;
    MockToken mockToken;

    address daoTreasuryAddress;
    IERC20 mockTokenAddress;

    address daoCore = vm.addr(1);
    address owner = vm.addr(2);
    address user = vm.addr(3);
    address recipient = vm.addr(4);

    function setUp() public {
        vm.startPrank(owner);
        daoTreasury = new DaoTreasury(daoCore);
        daoTreasuryAddress = address(daoTreasury);

        mockToken = new MockToken("Mock", "M");
        mockTokenAddress = IERC20(address(mockToken));
        vm.stopPrank();
    }

    function testGetDaoCore() public view {
        assertEq(
            daoTreasury.getDaoCore(),
            daoCore,
            "Dao core address mismatch"
        );
    }

    function testSetDaoCore() public {
        vm.startPrank(owner);

        assertEq(
            daoTreasury.getDaoCore(),
            daoCore,
            "Dao core address mismatch"
        );

        address newDaoCoreAddress = vm.addr(3);
        daoTreasury.setDaoCore(newDaoCoreAddress);

        assertEq(
            daoTreasury.getDaoCore(),
            newDaoCoreAddress,
            "Dao core address mismatch"
        );

        vm.stopPrank();
    }

    function testSetDaoCoreNotOwner() public {
        assertEq(
            daoTreasury.getDaoCore(),
            daoCore,
            "Dao core address mismatch"
        );

        address newDaoCoreAddress = vm.addr(3);
        vm.expectRevert();
        daoTreasury.setDaoCore(newDaoCoreAddress);

        assertEq(
            daoTreasury.getDaoCore(),
            daoCore,
            "Dao core address mismatch"
        );
    }

    function testReceive() public {
        uint toDeal = 1 ether;
        vm.deal(user, toDeal);
        assert(user.balance == toDeal);

        uint treasuryEthBalance = daoTreasuryAddress.balance;

        (bool result, ) = daoTreasuryAddress.call{value: toDeal}("");
        assert(result);

        uint newTreasuryEthBalance = daoTreasuryAddress.balance;

        assertEq(
            newTreasuryEthBalance,
            treasuryEthBalance + toDeal,
            "Eth balance mismatch"
        );
    }

    function testAddEth() public {
        uint toDeal = 1 ether;
        vm.deal(user, toDeal);
        assert(user.balance == toDeal);

        uint treasuryEthBalance = daoTreasuryAddress.balance;

        daoTreasury.addEth{value: toDeal}();

        uint newTreasuryEthBalance = daoTreasuryAddress.balance;

        assertEq(
            newTreasuryEthBalance,
            treasuryEthBalance + toDeal,
            "Eth balance mismatch"
        );
    }

    function testAddTokens() public {
        vm.startPrank(user);

        uint amount = 1_000 * 1e18;
        mockToken.mint(amount);

        uint treasuryTokenBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        mockTokenAddress.approve(daoTreasuryAddress, amount);
        daoTreasury.addTokens(address(mockTokenAddress), amount);

        uint newTreasuryTokenBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance + amount,
            "Token balance mismatch"
        );

        vm.stopPrank();
    }

    function testAddTokensInvalidToken() public {
        vm.startPrank(user);

        uint amount = 1_000 * 1e18;

        uint treasuryTokenBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        vm.expectRevert("INVALID_TOKEN");
        daoTreasury.addTokens(address(0), amount);

        uint newTreasuryTokenBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance,
            "Token balance mismatch"
        );

        vm.stopPrank();
    }

    function testAddTokensInvalidAmount() public {
        vm.startPrank(user);

        uint amount = 0;

        uint treasuryTokenBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        vm.expectRevert("INVALID_TOKEN_AMOUNT");
        daoTreasury.addTokens(address(mockTokenAddress), amount);

        uint newTreasuryTokenBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance,
            "Token balance mismatch"
        );

        vm.stopPrank();
    }

    function testAddTokensInsufficientBalance() public {
        vm.startPrank(user);

        uint userTokenBalance = mockTokenAddress.balanceOf(user);
        assertEq(userTokenBalance, 0, "User has balance");

        uint amount = 1000 * 1e18;

        uint treasuryTokenBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        vm.expectRevert("INSUFFICIENT_TOKEN_BALANCE");
        daoTreasury.addTokens(address(mockTokenAddress), amount);

        uint newTreasuryTokenBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance,
            "Token balance mismatch"
        );

        vm.stopPrank();
    }

    function testWithdrawEth() public {
        uint toDeal = 1 ether;
        vm.deal(daoTreasuryAddress, toDeal);

        vm.startPrank(owner);

        uint ownerBalance = owner.balance;
        uint treasuryBalance = daoTreasuryAddress.balance;

        daoTreasury.withdrawEth(address(0), toDeal);

        uint newOwnerBalance = owner.balance;
        uint newTreasuryBalance = daoTreasuryAddress.balance;

        assertEq(newOwnerBalance, ownerBalance + toDeal);
        assertEq(newTreasuryBalance, treasuryBalance - toDeal);

        vm.stopPrank();
    }

    function testWithdrawEthOtherTo() public {
        uint toDeal = 1 ether;
        vm.deal(daoTreasuryAddress, toDeal);

        vm.startPrank(owner);

        uint ownerBalance = owner.balance;
        uint userBalance = user.balance;
        uint treasuryBalance = daoTreasuryAddress.balance;

        daoTreasury.withdrawEth(user, toDeal);

        uint newOwnerBalance = owner.balance;
        uint newUserBalance = user.balance;
        uint newTreasuryBalance = daoTreasuryAddress.balance;

        assertEq(newOwnerBalance, ownerBalance);
        assertEq(newUserBalance, userBalance + toDeal);
        assertEq(newTreasuryBalance, treasuryBalance - toDeal);

        vm.stopPrank();
    }

    function testWithdrawEthNotOwner() public {
        uint toDeal = 1 ether;
        vm.deal(daoTreasuryAddress, toDeal);

        vm.startPrank(user);

        uint userBalance = user.balance;
        uint treasuryBalance = daoTreasuryAddress.balance;

        vm.expectRevert();
        daoTreasury.withdrawEth(user, toDeal);

        uint newUserBalance = user.balance;
        uint newTreasuryBalance = daoTreasuryAddress.balance;

        assertEq(newUserBalance, userBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testWithdrawEthInvalidAmount() public {
        vm.startPrank(owner);

        uint ownerBalance = owner.balance;
        uint treasuryBalance = daoTreasuryAddress.balance;

        uint toWithdraw = 0;
        vm.expectRevert("INVALID_AMOUNT");
        daoTreasury.withdrawEth(owner, toWithdraw);

        uint newOwnerBalance = owner.balance;
        uint newTreasuryBalance = daoTreasuryAddress.balance;

        assertEq(newOwnerBalance, ownerBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testWithdrawEthNoBalance() public {
        vm.startPrank(owner);

        uint ownerBalance = owner.balance;
        uint treasuryBalance = daoTreasuryAddress.balance;

        uint toWithdraw = 2 ether;
        assertTrue(treasuryBalance < toWithdraw);

        vm.expectRevert("INSUFFICIENT_ETH_BALANCE");
        daoTreasury.withdrawEth(owner, toWithdraw);

        uint newOwnerBalance = owner.balance;
        uint newTreasuryBalance = daoTreasuryAddress.balance;

        assertEq(newOwnerBalance, ownerBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testWithdrawTokens() public {
        vm.startPrank(daoTreasuryAddress);

        uint toMint = 1_000 * 1e18;
        mockToken.mint(toMint);

        vm.stopPrank();

        vm.startPrank(owner);

        uint ownerBalance = mockTokenAddress.balanceOf(owner);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);
        assertEq(treasuryBalance, toMint, "Mint failed");

        daoTreasury.withdrawTokens(owner, address(mockTokenAddress), toMint);

        uint newOwnerBalance = mockTokenAddress.balanceOf(owner);
        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newOwnerBalance, ownerBalance + toMint);
        assertEq(newTreasuryBalance, treasuryBalance - toMint);

        vm.stopPrank();
    }

    function testWithdrawTokensNotOwner() public {
        vm.startPrank(daoTreasuryAddress);

        uint toMint = 1_000 * 1e18;
        mockToken.mint(toMint);

        vm.stopPrank();

        vm.startPrank(user);

        uint userBalance = mockTokenAddress.balanceOf(user);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);
        assertEq(treasuryBalance, toMint, "Mint failed");

        vm.expectRevert();
        daoTreasury.withdrawTokens(user, address(mockTokenAddress), toMint);

        uint newUserBalance = mockTokenAddress.balanceOf(user);
        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newUserBalance, userBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testWithdrawTokensInvalidToken() public {
        vm.startPrank(owner);

        uint ownerBalance = mockTokenAddress.balanceOf(owner);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);

        uint toWithdraw = 1_000 * 1e18;

        vm.expectRevert("INVALID_TOKEN");
        daoTreasury.withdrawTokens(owner, address(0), toWithdraw);

        uint newOwnerBalance = mockTokenAddress.balanceOf(user);
        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newOwnerBalance, ownerBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testWithdrawTokensInvalidAmount() public {
        vm.startPrank(owner);

        uint ownerBalance = mockTokenAddress.balanceOf(owner);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);

        uint toWithdraw = 0;

        vm.expectRevert("INVALID_AMOUNT");
        daoTreasury.withdrawTokens(
            owner,
            address(mockTokenAddress),
            toWithdraw
        );

        uint newOwnerBalance = mockTokenAddress.balanceOf(user);
        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newOwnerBalance, ownerBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testWithdrawTokensNoBalance() public {
        vm.startPrank(owner);

        uint ownerBalance = mockTokenAddress.balanceOf(owner);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);

        uint toWithdraw = 1000 * 1e18;
        assertTrue(treasuryBalance < toWithdraw, "Invalid withdraw condition");

        vm.expectRevert("INSUFFICIENT_TOKEN_BALANCE");
        daoTreasury.withdrawTokens(
            owner,
            address(mockTokenAddress),
            toWithdraw
        );

        uint newOwnerBalance = mockTokenAddress.balanceOf(user);
        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newOwnerBalance, ownerBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testIsProposalApproved() public {
        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        bool isApproved = daoTreasury.isProposalApproved(proposalId);
        assertEq(isApproved, false, "Proposal must be not approved yet");

        vm.startPrank(daoCore);
        daoTreasury.approveProposal(proposalId);
        vm.stopPrank();

        isApproved = daoTreasury.isProposalApproved(proposalId);
        assertTrue(isApproved, "Proposal must be approved");
    }

    function testApproveProposal() public {
        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        bool isApproved = daoTreasury.isProposalApproved(proposalId);
        assertEq(isApproved, false, "Proposal must be not approved yet");

        vm.startPrank(daoCore);
        daoTreasury.approveProposal(proposalId);
        vm.stopPrank();

        isApproved = daoTreasury.isProposalApproved(proposalId);
        assertTrue(isApproved, "Proposal must be approved");
    }

    function testApproveProposalNotDao() public {
        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        bool isApproved = daoTreasury.isProposalApproved(proposalId);
        assertEq(isApproved, false, "Proposal must be not approved yet");

        vm.startPrank(user);

        vm.expectRevert("ONLY_DAO_CAN_APPROVE");
        daoTreasury.approveProposal(proposalId);

        vm.stopPrank();

        isApproved = daoTreasury.isProposalApproved(proposalId);
        assertEq(isApproved, false, "Proposal must be not approved");
    }

    function testApproveProposalAlreadyApproved() public {
        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        bool isApproved = daoTreasury.isProposalApproved(proposalId);
        assertEq(isApproved, false, "Proposal must be not approved yet");

        vm.startPrank(daoCore);
        daoTreasury.approveProposal(proposalId);
        vm.stopPrank();

        isApproved = daoTreasury.isProposalApproved(proposalId);
        assertEq(isApproved, true, "Proposal must be approved");

        vm.startPrank(daoCore);

        vm.expectRevert("PROPOSAL_ALREADY_APPROVED");
        daoTreasury.approveProposal(proposalId);

        vm.stopPrank();
    }

    function testExecuteProposalWithEther() public {
        uint toDeal = 1 ether;
        vm.deal(daoTreasuryAddress, toDeal);
        uint treasuryBalance = daoTreasuryAddress.balance;
        assertEq(treasuryBalance, toDeal, "Deal failed");

        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        vm.startPrank(daoCore);

        daoTreasury.approveProposal(proposalId);

        uint recipientBalance = recipient.balance;
        uint amount = toDeal / 2;
        daoTreasury.executeProposal(proposalId, recipient, address(0), amount);

        uint newRecipientBalance = recipient.balance;
        uint newTreasuryBalance = daoTreasuryAddress.balance;

        assertEq(newRecipientBalance, recipientBalance + amount);
        assertEq(newTreasuryBalance, treasuryBalance - amount);

        vm.stopPrank();
    }

    function testExecuteProposalWithToken() public {
        vm.startPrank(daoTreasuryAddress);

        uint toMint = 1_000 * 1e18;
        mockToken.mint(toMint);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);
        assertEq(treasuryBalance, toMint, "Mint failed");

        vm.stopPrank();

        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        vm.startPrank(daoCore);

        daoTreasury.approveProposal(proposalId);

        uint recipientBalance = mockTokenAddress.balanceOf(recipient);
        uint amount = toMint / 2;
        daoTreasury.executeProposal(
            proposalId,
            recipient,
            address(mockTokenAddress),
            amount
        );

        uint newRecipientBalance = mockTokenAddress.balanceOf(recipient);
        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newRecipientBalance, recipientBalance + amount);
        assertEq(newTreasuryBalance, treasuryBalance - amount);

        vm.stopPrank();
    }

    function testExecuteProposalNotDao() public {
        vm.startPrank(daoTreasuryAddress);

        uint toMint = 1_000 * 1e18;
        mockToken.mint(toMint);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);
        assertEq(treasuryBalance, toMint, "Mint failed");

        vm.stopPrank();

        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        vm.startPrank(daoCore);
        daoTreasury.approveProposal(proposalId);
        vm.stopPrank();

        vm.startPrank(user);

        uint recipientBalance = mockTokenAddress.balanceOf(recipient);
        uint amount = toMint / 2;
        vm.expectRevert("ONLY_DAO_CAN_EXECUTE");
        daoTreasury.executeProposal(
            proposalId,
            recipient,
            address(mockTokenAddress),
            amount
        );

        uint newRecipientBalance = mockTokenAddress.balanceOf(recipient);
        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newRecipientBalance, recipientBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testExecuteProposalNotApprovedYet() public {
        vm.startPrank(daoTreasuryAddress);

        uint toMint = 1_000 * 1e18;
        mockToken.mint(toMint);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);
        assertEq(treasuryBalance, toMint, "Mint failed");

        vm.stopPrank();

        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        vm.startPrank(daoCore);

        uint recipientBalance = mockTokenAddress.balanceOf(recipient);
        uint amount = toMint / 2;
        vm.expectRevert("PROPOSAL_NOT_APPROVED");
        daoTreasury.executeProposal(
            proposalId,
            recipient,
            address(mockTokenAddress),
            amount
        );

        uint newRecipientBalance = mockTokenAddress.balanceOf(recipient);
        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newRecipientBalance, recipientBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testExecuteProposalAlreadyExecuted() public {
        vm.startPrank(daoTreasuryAddress);

        uint toMint = 1_000 * 1e18;
        mockToken.mint(toMint);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);
        assertEq(treasuryBalance, toMint, "Mint failed");

        vm.stopPrank();

        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        vm.startPrank(daoCore);

        daoTreasury.approveProposal(proposalId);

        uint recipientBalance = mockTokenAddress.balanceOf(recipient);
        uint amount = toMint / 2;
        daoTreasury.executeProposal(
            proposalId,
            recipient,
            address(mockTokenAddress),
            amount
        );

        uint newRecipientBalance = mockTokenAddress.balanceOf(recipient);
        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newRecipientBalance, recipientBalance + amount);
        assertEq(newTreasuryBalance, treasuryBalance - amount);

        vm.expectRevert("PROPOSAL_ALREADY_EXECUTED");
        daoTreasury.executeProposal(
            proposalId,
            recipient,
            address(mockTokenAddress),
            amount
        );

        uint secondTryRecipientBalance = mockTokenAddress.balanceOf(recipient);
        uint secondTryTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(secondTryRecipientBalance, newRecipientBalance);
        assertEq(secondTryTreasuryBalance, newTreasuryBalance);

        vm.stopPrank();
    }

    function testExecuteProposalInvalidRecipient() public {
        vm.startPrank(daoTreasuryAddress);

        uint toMint = 1_000 * 1e18;
        mockToken.mint(toMint);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);
        assertEq(treasuryBalance, toMint, "Mint failed");

        vm.stopPrank();

        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        vm.startPrank(daoCore);
        daoTreasury.approveProposal(proposalId);

        uint amount = toMint / 2;
        vm.expectRevert("INVALID_RECIPIENT");
        daoTreasury.executeProposal(
            proposalId,
            address(0),
            address(mockTokenAddress),
            amount
        );

        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testExecuteProposalInvalidAmount() public {
        vm.startPrank(daoTreasuryAddress);

        uint toMint = 1_000 * 1e18;
        mockToken.mint(toMint);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);
        assertEq(treasuryBalance, toMint, "Mint failed");

        vm.stopPrank();

        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        vm.startPrank(daoCore);

        daoTreasury.approveProposal(proposalId);

        uint amount = 0;
        vm.expectRevert("INVALID_PROPOSAL_AMOUNT");
        daoTreasury.executeProposal(
            proposalId,
            recipient,
            address(mockTokenAddress),
            amount
        );

        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testExecuteProposalInsufficientEth() public {
        uint toDeal = 1 ether;
        vm.deal(daoTreasuryAddress, toDeal);
        uint treasuryBalance = daoTreasuryAddress.balance;
        assertEq(treasuryBalance, toDeal, "Deal failed");

        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        vm.startPrank(daoCore);

        daoTreasury.approveProposal(proposalId);

        uint recipientBalance = recipient.balance;
        uint amount = toDeal * 2;
        vm.expectRevert("INSUFFICIENT_ETH_BALANCE");
        daoTreasury.executeProposal(proposalId, recipient, address(0), amount);

        uint newRecipientBalance = recipient.balance;
        uint newTreasuryBalance = daoTreasuryAddress.balance;

        assertEq(newRecipientBalance, recipientBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testExecuteProposalInsufficientTokenBalance() public {
        vm.startPrank(daoTreasuryAddress);

        uint toMint = 1_000 * 1e18;
        mockToken.mint(toMint);
        uint treasuryBalance = mockTokenAddress.balanceOf(daoTreasuryAddress);
        assertEq(treasuryBalance, toMint, "Mint failed");

        vm.stopPrank();

        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        vm.startPrank(daoCore);

        daoTreasury.approveProposal(proposalId);

        uint recipientBalance = mockTokenAddress.balanceOf(recipient);
        uint amount = toMint * 2;
        vm.expectRevert("INSUFFICIENT_TOKEN_BALANCE");
        daoTreasury.executeProposal(
            proposalId,
            recipient,
            address(mockTokenAddress),
            amount
        );

        uint newRecipientBalance = mockTokenAddress.balanceOf(recipient);
        uint newTreasuryBalance = mockTokenAddress.balanceOf(
            daoTreasuryAddress
        );

        assertEq(newRecipientBalance, recipientBalance);
        assertEq(newTreasuryBalance, treasuryBalance);

        vm.stopPrank();
    }

    function testIsProposalExecuted() public {
        uint toDeal = 1 ether;
        vm.deal(daoTreasuryAddress, toDeal);
        uint treasuryBalance = daoTreasuryAddress.balance;
        assertEq(treasuryBalance, toDeal, "Deal failed");

        bytes32 proposalId = keccak256(abi.encodePacked("12345"));

        vm.startPrank(daoCore);

        daoTreasury.approveProposal(proposalId);

        uint recipientBalance = recipient.balance;
        uint amount = toDeal / 2;
        daoTreasury.executeProposal(proposalId, recipient, address(0), amount);

        uint newRecipientBalance = recipient.balance;
        uint newTreasuryBalance = daoTreasuryAddress.balance;

        assertEq(newRecipientBalance, recipientBalance + amount);
        assertEq(newTreasuryBalance, treasuryBalance - amount);

        bool isProposalExecuted = daoTreasury.isProposalExecuted(proposalId);
        assertTrue(isProposalExecuted, "Proposal must be executed");

        vm.stopPrank();
    }
}
