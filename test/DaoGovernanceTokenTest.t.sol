// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {DaoGovernanceToken} from "../src/DaoGovernanceToken.sol";

contract DaoGovernanceTokenTest is Test {
    DaoGovernanceToken governanceToken;
    address governanceTokenAddress;

    address owner = vm.addr(1);
    address user = vm.addr(2);

    uint initialSupply = 1_000_000 * 1e18;
    uint tokenBalance = 1_000 * 1e18;

    function setUp() public {
        vm.startPrank(owner);

        string memory name = "Mock";
        string memory symbol = "MT";

        governanceToken = new DaoGovernanceToken(name, symbol, initialSupply);
        governanceTokenAddress = address(governanceToken);

        assertEq(
            governanceToken.balanceOf(owner),
            initialSupply,
            "Initial supply mismatch"
        );

        vm.stopPrank();
    }

    function testGetVotingPower() public {
        vm.startPrank(owner);

        require(governanceToken.transfer(user, tokenBalance));
        assertEq(
            governanceToken.balanceOf(user),
            tokenBalance,
            "Token transfer failed"
        );

        vm.stopPrank();

        uint votingPower = governanceToken.getVotingPower(user);
        assertEq(votingPower, tokenBalance, "Voting power mismatch");
    }

    function testGetNoVotingPower() public view {
        assertEq(governanceToken.balanceOf(user), 0, "User has voting power");

        uint votingPower = governanceToken.getVotingPower(user);
        assertEq(votingPower, 0, "Voting power mismatch");
    }

    function testMintTokens() public {
        vm.startPrank(owner);

        uint gTokenBalance = governanceToken.balanceOf(owner);
        uint toMint = 2_000 * 1e18;
        governanceToken.mintTokens(toMint);
        uint newGTokenBalance = governanceToken.balanceOf(owner);

        assertEq(newGTokenBalance, gTokenBalance + toMint, "Mint failed");

        vm.stopPrank();
    }

    function testMintTokensNoOwner() public {
        vm.startPrank(user);

        uint gTokenBalance = governanceToken.balanceOf(user);
        uint toMint = 2_000 * 1e18;
        vm.expectRevert();
        governanceToken.mintTokens(toMint);
        uint newGTokenBalance = governanceToken.balanceOf(user);

        assertEq(newGTokenBalance, gTokenBalance, "Mint failed");

        vm.stopPrank();
    }

    function testBurnTokens() public {
        vm.startPrank(owner);

        uint gTokenBalance = governanceToken.balanceOf(owner);
        uint toBurn = 2_000 * 1e18;
        governanceToken.burnTokens(toBurn);
        uint newGTokenBalance = governanceToken.balanceOf(owner);

        assertEq(newGTokenBalance, gTokenBalance - toBurn, "Burn failed");

        vm.stopPrank();
    }

    function testDelegateVotes() public {
        vm.startPrank(owner);

        uint ownerTokenBalance = governanceToken.balanceOf(owner);
        uint userTokenBalance = governanceToken.balanceOf(user);

        uint toDelegate = 1_500 * 1e18;
        governanceToken.delegateVotes(user, toDelegate);

        uint newOwnerTokenBalance = governanceToken.balanceOf(owner);
        uint newUserTokenBalance = governanceToken.balanceOf(user);

        assertEq(
            newOwnerTokenBalance,
            ownerTokenBalance - toDelegate,
            "Owner balance must be less"
        );
        assertEq(
            newUserTokenBalance,
            userTokenBalance + toDelegate,
            "User balance must be high"
        );

        bytes32 delegationTo = keccak256(abi.encodePacked(owner, user));

        assertEq(
            governanceToken.hasDelegated(delegationTo),
            true,
            "Has delegate must be true"
        );
        assertEq(
            governanceToken.delegatedTo(delegationTo),
            user,
            "Delegated to mismatch"
        );
        assertEq(
            governanceToken.delegatedVotes(delegationTo),
            toDelegate,
            "Delegated votes mismatch"
        );

        vm.stopPrank();
    }

    function testDelegateVotesInvalidAddress() public {
        vm.startPrank(owner);

        uint ownerTokenBalance = governanceToken.balanceOf(owner);

        uint toDelegate = 1_500 * 1e18;
        vm.expectRevert("INVALID_ADDRESS");
        governanceToken.delegateVotes(address(0), toDelegate);

        uint newOwnerTokenBalance = governanceToken.balanceOf(owner);

        assertEq(
            newOwnerTokenBalance,
            ownerTokenBalance,
            "Owner balance must be the same"
        );

        bytes32 delegationTo = keccak256(abi.encodePacked(owner, address(0)));

        assertEq(
            governanceToken.hasDelegated(delegationTo),
            false,
            "Has delegate must be false"
        );
        assertEq(
            governanceToken.delegatedTo(delegationTo),
            address(0),
            "Delegated to mismatch"
        );
        assertEq(
            governanceToken.delegatedVotes(delegationTo),
            0,
            "Delegated votes mismatch"
        );

        vm.stopPrank();
    }

    function testDelegateVotesSameAddress() public {
        vm.startPrank(owner);

        uint ownerTokenBalance = governanceToken.balanceOf(owner);

        uint toDelegate = 1_500 * 1e18;
        vm.expectRevert("SAME_ADDRESS_DELEGATION");
        governanceToken.delegateVotes(owner, toDelegate);

        uint newOwnerTokenBalance = governanceToken.balanceOf(owner);

        assertEq(
            newOwnerTokenBalance,
            ownerTokenBalance,
            "Owner balance must be the same"
        );

        bytes32 delegationTo = keccak256(abi.encodePacked(owner, owner));

        assertEq(
            governanceToken.hasDelegated(delegationTo),
            false,
            "Has delegate must be false"
        );
        assertEq(
            governanceToken.delegatedTo(delegationTo),
            address(0),
            "Delegated to mismatch"
        );
        assertEq(
            governanceToken.delegatedVotes(delegationTo),
            0,
            "Delegated votes mismatch"
        );

        vm.stopPrank();
    }

    function testDelegateVotesInvalidAmount() public {
        vm.startPrank(owner);

        uint ownerTokenBalance = governanceToken.balanceOf(owner);

        uint toDelegate = 0;
        vm.expectRevert("INVALID_AMOUNT");
        governanceToken.delegateVotes(user, toDelegate);

        uint newOwnerTokenBalance = governanceToken.balanceOf(owner);

        assertEq(
            newOwnerTokenBalance,
            ownerTokenBalance,
            "Owner balance must be the same"
        );

        bytes32 delegationTo = keccak256(abi.encodePacked(owner, user));

        assertEq(
            governanceToken.hasDelegated(delegationTo),
            false,
            "Has delegate must be false"
        );
        assertEq(
            governanceToken.delegatedTo(delegationTo),
            address(0),
            "Delegated to mismatch"
        );
        assertEq(
            governanceToken.delegatedVotes(delegationTo),
            0,
            "Delegated votes mismatch"
        );

        vm.stopPrank();
    }

    function testDelegateVotesInsufficientBalance() public {
        vm.startPrank(owner);

        uint ownerTokenBalance = governanceToken.balanceOf(owner);
        uint userTokenBalance = governanceToken.balanceOf(user);

        uint toDelegate = initialSupply * 2;
        assertTrue(
            governanceToken.getVotingPower(owner) < toDelegate,
            "Owner has sufficient balance"
        );

        vm.expectRevert("INSUFFICIENT_BALANCE");
        governanceToken.delegateVotes(user, toDelegate);

        uint newOwnerTokenBalance = governanceToken.balanceOf(owner);
        uint newUserTokenBalance = governanceToken.balanceOf(user);

        assertEq(
            newOwnerTokenBalance,
            ownerTokenBalance,
            "Owner balance must be the same"
        );

        assertEq(
            newUserTokenBalance,
            userTokenBalance,
            "User balance must be the same"
        );

        bytes32 delegationTo = keccak256(abi.encodePacked(owner, user));

        assertEq(
            governanceToken.hasDelegated(delegationTo),
            false,
            "Has delegate must be false"
        );
        assertEq(
            governanceToken.delegatedTo(delegationTo),
            address(0),
            "Delegated to mismatch"
        );
        assertEq(
            governanceToken.delegatedVotes(delegationTo),
            0,
            "Delegated votes mismatch"
        );

        vm.stopPrank();
    }

    function testUndelegateVotes() public {
        _delegateVotesHelper();

        vm.startPrank(owner);

        uint ownerTokenBalance = governanceToken.balanceOf(owner);
        uint userTokenBalance = governanceToken.balanceOf(user);

        uint toUndelegate = 1_500 * 1e18;
        governanceToken.undelegateVotes(user, toUndelegate);

        uint newOwnerTokenBalance = governanceToken.balanceOf(owner);
        uint newUserTokenBalance = governanceToken.balanceOf(user);

        assertEq(
            newOwnerTokenBalance,
            ownerTokenBalance + toUndelegate,
            "Owner balance must be high"
        );
        assertEq(
            newUserTokenBalance,
            userTokenBalance - toUndelegate,
            "User balance must be less"
        );

        bytes32 delegationTo = keccak256(abi.encodePacked(owner, user));

        assertEq(
            governanceToken.hasDelegated(delegationTo),
            false,
            "Has delegate must be false"
        );
        assertEq(
            governanceToken.delegatedTo(delegationTo),
            address(0),
            "Delegated to mismatch"
        );
        assertEq(
            governanceToken.delegatedVotes(delegationTo),
            0,
            "Delegated votes mismatch"
        );

        vm.stopPrank();
    }

    function testUndelegateVotesNoDelegationFound() public {
        vm.startPrank(owner);

        bytes32 delegationTo = keccak256(abi.encodePacked(owner, user));

        assertEq(
            governanceToken.hasDelegated(delegationTo),
            false,
            "Has delegate must be false"
        );
        assertEq(
            governanceToken.delegatedTo(delegationTo),
            address(0),
            "Delegated to mismatch"
        );
        assertEq(
            governanceToken.delegatedVotes(delegationTo),
            0,
            "Delegated votes mismatch"
        );

        uint ownerTokenBalance = governanceToken.balanceOf(owner);
        uint userTokenBalance = governanceToken.balanceOf(user);

        uint toUndelegate = 1_500 * 1e18;
        vm.expectRevert("NO_DELEGATION_FOUND");
        governanceToken.undelegateVotes(user, toUndelegate);

        uint newOwnerTokenBalance = governanceToken.balanceOf(owner);
        uint newUserTokenBalance = governanceToken.balanceOf(user);

        assertEq(
            newOwnerTokenBalance,
            ownerTokenBalance,
            "Owner balance must be the same"
        );
        assertEq(
            newUserTokenBalance,
            userTokenBalance,
            "User balance must be the same"
        );

        vm.stopPrank();
    }

    function testUndelegateInsufficientVotes() public {
        _delegateVotesHelper();

        bytes32 delegationTo = keccak256(abi.encodePacked(owner, user));
        uint toUndelegate = 1_500 * 1e18;

        assertEq(
            governanceToken.hasDelegated(delegationTo),
            true,
            "Has delegate must be true"
        );
        assertEq(
            governanceToken.delegatedTo(delegationTo),
            user,
            "Delegated to mismatch"
        );
        assertEq(
            governanceToken.delegatedVotes(delegationTo),
            toUndelegate,
            "Delegated votes mismatch"
        );

        vm.startPrank(owner);

        uint ownerTokenBalance = governanceToken.balanceOf(owner);
        uint userTokenBalance = governanceToken.balanceOf(user);

        vm.expectRevert("INSUFFICIENT_DELEGATED_VOTES");
        governanceToken.undelegateVotes(user, toUndelegate * 2);

        uint newOwnerTokenBalance = governanceToken.balanceOf(owner);
        uint newUserTokenBalance = governanceToken.balanceOf(user);

        assertEq(
            newOwnerTokenBalance,
            ownerTokenBalance,
            "Owner balance must be the same"
        );
        assertEq(
            newUserTokenBalance,
            userTokenBalance,
            "User balance must be the same"
        );

        vm.stopPrank();
    }

    function _delegateVotesHelper() internal {
        vm.startPrank(owner);

        uint ownerTokenBalance = governanceToken.balanceOf(owner);
        uint userTokenBalance = governanceToken.balanceOf(user);

        uint toDelegate = 1_500 * 1e18;
        governanceToken.delegateVotes(user, toDelegate);

        uint newOwnerTokenBalance = governanceToken.balanceOf(owner);
        uint newUserTokenBalance = governanceToken.balanceOf(user);

        assertEq(
            newOwnerTokenBalance,
            ownerTokenBalance - toDelegate,
            "Owner balance must be less"
        );
        assertEq(
            newUserTokenBalance,
            userTokenBalance + toDelegate,
            "User balance must be high"
        );

        bytes32 delegationTo = keccak256(abi.encodePacked(owner, user));

        assertEq(
            governanceToken.hasDelegated(delegationTo),
            true,
            "Has delegate must be true"
        );
        assertEq(
            governanceToken.delegatedTo(delegationTo),
            user,
            "Delegated to mismatch"
        );
        assertEq(
            governanceToken.delegatedVotes(delegationTo),
            toDelegate,
            "Delegated votes mismatch"
        );

        vm.stopPrank();
    }
}
