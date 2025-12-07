// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {DaoCore} from "../src/DaoCore.sol";
import {DaoTreasury} from "../src/DaoTreasury.sol";
import {DaoGovernanceToken} from "../src/DaoGovernanceToken.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockToken is ERC20 {
    constructor(
        string memory name_,
        string memory symbol_
    ) ERC20(name_, symbol_) {}

    function mint(uint amount_) external {
        _mint(msg.sender, amount_);
    }
}

contract DaoCoreTest is Test {
    DaoCore daoCore;
    DaoTreasury daoTreasury;
    DaoGovernanceToken daoGovernanceToken;
    MockToken mockToken;

    address daoTreasuryAddress;
    address daoGovernanceTokenAddress;
    address daoCoreAddress;
    address mockTokenAddress;

    address owner = vm.addr(2);
    address user = vm.addr(3);
    address secondaryUser = vm.addr(5);
    address thirdUser = vm.addr(6);
    address recipient = vm.addr(4);

    uint proposalThreshold = 1_000 * 1e18;
    uint votingPeriod = 1 weeks;
    uint quorumVotes = 1_000 * 1e18;

    uint tokensSupply = 100_000 * 1e18;
    uint tokensToSend = 5_000 * 1e18;

    function setUp() public {
        vm.startPrank(owner);

        string memory name = "Mock";
        string memory symbol = "MT";

        mockToken = new MockToken(name, symbol);
        mockTokenAddress = address(mockToken);
        mockToken.mint(tokensSupply);
        assertEq(mockToken.balanceOf(owner), tokensSupply);

        daoGovernanceToken = new DaoGovernanceToken(name, symbol, tokensSupply);
        daoGovernanceTokenAddress = address(daoGovernanceToken);

        daoTreasury = new DaoTreasury(address(0));
        daoTreasuryAddress = address(daoTreasury);

        daoCore = new DaoCore(
            daoGovernanceTokenAddress,
            daoTreasuryAddress,
            proposalThreshold,
            votingPeriod,
            quorumVotes
        );
        daoCoreAddress = address(daoCore);

        daoTreasury.setDaoCore(daoCoreAddress);

        require(daoGovernanceToken.transfer(user, tokensToSend));
        require(daoGovernanceToken.transfer(secondaryUser, 10 * 1e18));

        require(mockToken.transfer(daoTreasuryAddress, tokensSupply));
        assertEq(
            mockToken.balanceOf(daoTreasuryAddress),
            tokensSupply,
            "Mock tokens transfer failed"
        );

        vm.stopPrank();
    }

    function testChangeProposalThreshold() public {
        vm.startPrank(owner);

        uint threshold = daoCore.proposalThreshold();
        uint newThreshold = threshold + 1000;
        daoCore.changeProposalThreshold(newThreshold);

        assertEq(
            daoCore.proposalThreshold(),
            newThreshold,
            "Threshold not changed"
        );

        vm.stopPrank();
    }

    function tesChangeProposalThresholdNotOwner() public {
        vm.startPrank(user);

        uint threshold = daoCore.proposalThreshold();
        uint newThreshold = threshold + 1000;
        vm.expectRevert();
        daoCore.changeProposalThreshold(newThreshold);

        assertEq(daoCore.proposalThreshold(), threshold, "Threshold changed");

        vm.stopPrank();
    }

    function testChangeProposalThresholdInvalid() public {
        vm.startPrank(owner);

        uint threshold = daoCore.proposalThreshold();
        uint newThreshold = 0;
        vm.expectRevert("INVALID_THRESHOLD");
        daoCore.changeProposalThreshold(newThreshold);

        assertEq(daoCore.proposalThreshold(), threshold, "Threshold changed");

        vm.stopPrank();
    }

    function testChangeVotingPeriod() public {
        vm.startPrank(owner);

        uint votingP = daoCore.votingPeriod();
        uint newVotingPeriod = votingP + 1000;
        daoCore.changeVotingPeriod(newVotingPeriod);

        assertEq(
            daoCore.votingPeriod(),
            newVotingPeriod,
            "Voting period not changed"
        );

        vm.stopPrank();
    }

    function testChangeVotingPeriodNotOwner() public {
        vm.startPrank(user);

        uint votingP = daoCore.votingPeriod();
        uint newVotingPeriod = votingP + 1000;
        vm.expectRevert();
        daoCore.changeVotingPeriod(newVotingPeriod);

        assertEq(daoCore.votingPeriod(), votingP, "Voting period not changed");

        vm.stopPrank();
    }

    function testChangeVotingPeriodInvalid() public {
        vm.startPrank(owner);

        uint votingP = daoCore.votingPeriod();
        uint newVotingPeriod = 0;
        vm.expectRevert("INVALID_VOTING_PERIOD");
        daoCore.changeVotingPeriod(newVotingPeriod);

        assertEq(daoCore.votingPeriod(), votingP, "Voting period not changed");

        vm.stopPrank();
    }

    function testChangeQuorumVotes() public {
        vm.startPrank(owner);

        uint quorum = daoCore.quorumVotes();
        uint newQuorum = quorum + 1000;
        daoCore.changeQuorumVotes(newQuorum);

        assertEq(daoCore.quorumVotes(), newQuorum, "Quorum votes not changed");

        vm.stopPrank();
    }

    function testChangeQuorumVotesNotOwner() public {
        vm.startPrank(user);

        uint quorum = daoCore.quorumVotes();
        uint newQuorum = quorum + 1000;
        vm.expectRevert();
        daoCore.changeQuorumVotes(newQuorum);

        assertEq(daoCore.quorumVotes(), quorum, "Quorum votes changed");

        vm.stopPrank();
    }

    function testChangeQuorumVotesInvalid() public {
        vm.startPrank(owner);

        uint quorum = daoCore.quorumVotes();
        uint newQuorum = 0;
        vm.expectRevert("INVALID_QUORUM_VOTES");
        daoCore.changeQuorumVotes(newQuorum);

        assertEq(daoCore.quorumVotes(), quorum, "Quorum votes changed");

        vm.stopPrank();
    }

    function testCreateProposal() public {
        vm.startPrank(user);

        uint userVotingPower = daoGovernanceToken.getVotingPower(user);
        assertTrue(
            userVotingPower >= daoCore.proposalThreshold(),
            "Insufficient voting power"
        );

        string memory description = "Proposal";
        uint amount = 1_000 * 1e18;

        bytes32 expectedProposalId = keccak256(
            abi.encodePacked(
                user,
                description,
                recipient,
                daoGovernanceTokenAddress
            )
        );

        bytes32 proposalId = daoCore.createProposal(
            description,
            recipient,
            amount,
            daoGovernanceTokenAddress
        );

        assertEq(proposalId, expectedProposalId, "Proposal ID mismatch");

        (
            bytes32 id,
            address proposer,
            string memory descriptionReturned,
            ,
            ,
            uint totalVotes,
            uint startTime,
            uint endTime,
            bool isExecuted,
            ,
            bool isCanceled,
            ,
            address recipientReturned,
            uint amountReturned,
            address tokenReturned
        ) = daoCore.getProposal(proposalId);

        assertEq(id, proposalId, "Proposal id Mismatch");
        assertEq(proposer, user, "Proposer mismatch");
        assertEq(descriptionReturned, description, "Description mismatch");
        assertEq(totalVotes, 0, "Invalid total votes");
        assertEq(startTime, block.timestamp, "Invalid start time");
        assertEq(
            endTime,
            startTime + daoCore.votingPeriod(),
            "Invalid end time"
        );
        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, false, "Is canceled mismatch");
        assertEq(recipientReturned, recipient, "Recipient mismatch");
        assertEq(amountReturned, amount, "Amount mismatch");
        assertEq(tokenReturned, daoGovernanceTokenAddress, "Token mismatch");

        vm.stopPrank();
    }

    function testCreateProposalNoVotingPower() public {
        vm.startPrank(secondaryUser);

        uint userVotingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(
            userVotingPower < daoCore.proposalThreshold(),
            "User has voting power"
        );

        string memory description = "Proposal";
        uint amount = 1_000 * 1e18;

        bytes32 expectedProposalId = keccak256(
            abi.encodePacked(
                user,
                description,
                recipient,
                daoGovernanceTokenAddress
            )
        );

        vm.expectRevert("INSUFFICIENT_VOTING_POWER");
        daoCore.createProposal(
            description,
            recipient,
            amount,
            daoGovernanceTokenAddress
        );

        (
            ,
            address proposer,
            ,
            ,
            ,
            ,
            uint startTime,
            uint endTime,
            bool isExecuted,
            ,
            bool isCanceled,
            ,
            address recipientReturned,
            uint amountReturned,
            address tokenReturned
        ) = daoCore.getProposal(expectedProposalId);

        assertEq(proposer, address(0), "Proposer mismatch");
        assertEq(startTime, 0, "Invalid start time");
        assertEq(endTime, 0, "Invalid end time");
        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, false, "Is canceled mismatch");
        assertEq(recipientReturned, address(0), "Recipient mismatch");
        assertEq(amountReturned, 0, "Amount mismatch");
        assertEq(tokenReturned, address(0), "Token mismatch");

        vm.stopPrank();
    }

    function testCreateProposalInvalidDescription() public {
        vm.startPrank(user);

        uint userVotingPower = daoGovernanceToken.getVotingPower(user);
        assertTrue(
            userVotingPower >= daoCore.proposalThreshold(),
            "User doesnt have voting power"
        );

        string memory description = "";
        uint amount = 1_000 * 1e18;

        bytes32 expectedProposalId = keccak256(
            abi.encodePacked(
                user,
                description,
                recipient,
                daoGovernanceTokenAddress
            )
        );

        vm.expectRevert("INVALID_DESCRIPTION");
        daoCore.createProposal(
            description,
            recipient,
            amount,
            daoGovernanceTokenAddress
        );

        (
            ,
            address proposer,
            ,
            ,
            ,
            ,
            uint startTime,
            uint endTime,
            bool isExecuted,
            ,
            bool isCanceled,
            ,
            address recipientReturned,
            uint amountReturned,
            address tokenReturned
        ) = daoCore.getProposal(expectedProposalId);

        assertEq(proposer, address(0), "Proposer mismatch");
        assertEq(startTime, 0, "Invalid start time");
        assertEq(endTime, 0, "Invalid end time");
        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, false, "Is canceled mismatch");
        assertEq(recipientReturned, address(0), "Recipient mismatch");
        assertEq(amountReturned, 0, "Amount mismatch");
        assertEq(tokenReturned, address(0), "Token mismatch");

        vm.stopPrank();
    }

    function testCreateProposalInvalidRecipient() public {
        vm.startPrank(user);

        uint userVotingPower = daoGovernanceToken.getVotingPower(user);
        assertTrue(
            userVotingPower >= daoCore.proposalThreshold(),
            "User doesnt have voting power"
        );

        string memory description = "Proposal";
        uint amount = 1_000 * 1e18;

        bytes32 expectedProposalId = keccak256(
            abi.encodePacked(
                user,
                description,
                address(0),
                daoGovernanceTokenAddress
            )
        );

        vm.expectRevert("INVALID_RECIPIENT");
        daoCore.createProposal(
            description,
            address(0),
            amount,
            daoGovernanceTokenAddress
        );

        (
            ,
            address proposer,
            ,
            ,
            ,
            ,
            uint startTime,
            uint endTime,
            bool isExecuted,
            ,
            bool isCanceled,
            ,
            address recipientReturned,
            uint amountReturned,
            address tokenReturned
        ) = daoCore.getProposal(expectedProposalId);

        assertEq(proposer, address(0), "Proposer mismatch");
        assertEq(startTime, 0, "Invalid start time");
        assertEq(endTime, 0, "Invalid end time");
        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, false, "Is canceled mismatch");
        assertEq(recipientReturned, address(0), "Recipient mismatch");
        assertEq(amountReturned, 0, "Amount mismatch");
        assertEq(tokenReturned, address(0), "Token mismatch");

        vm.stopPrank();
    }

    function testCreateProposalInvalidAmount() public {
        vm.startPrank(user);

        uint userVotingPower = daoGovernanceToken.getVotingPower(user);
        assertTrue(
            userVotingPower >= daoCore.proposalThreshold(),
            "User doesnt have voting power"
        );

        string memory description = "Proposal";
        uint amount = 0;

        bytes32 expectedProposalId = keccak256(
            abi.encodePacked(
                user,
                description,
                recipient,
                daoGovernanceTokenAddress
            )
        );

        vm.expectRevert("INVALID_AMOUNT");
        daoCore.createProposal(
            description,
            recipient,
            amount,
            daoGovernanceTokenAddress
        );

        (
            ,
            address proposer,
            ,
            ,
            ,
            ,
            uint startTime,
            uint endTime,
            bool isExecuted,
            ,
            bool isCanceled,
            ,
            address recipientReturned,
            uint amountReturned,
            address tokenReturned
        ) = daoCore.getProposal(expectedProposalId);

        assertEq(proposer, address(0), "Proposer mismatch");
        assertEq(startTime, 0, "Invalid start time");
        assertEq(endTime, 0, "Invalid end time");
        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, false, "Is canceled mismatch");
        assertEq(recipientReturned, address(0), "Recipient mismatch");
        assertEq(amountReturned, 0, "Amount mismatch");
        assertEq(tokenReturned, address(0), "Token mismatch");

        vm.stopPrank();
    }

    function testCreateProposalExists() public {
        vm.startPrank(user);

        uint userVotingPower = daoGovernanceToken.getVotingPower(user);
        assertTrue(
            userVotingPower >= daoCore.proposalThreshold(),
            "Insufficient voting power"
        );

        string memory description = "Proposal";
        uint amount = 1_000 * 1e18;

        bytes32 expectedProposalId = keccak256(
            abi.encodePacked(
                user,
                description,
                recipient,
                daoGovernanceTokenAddress
            )
        );

        bytes32 proposalId = daoCore.createProposal(
            description,
            recipient,
            amount,
            daoGovernanceTokenAddress
        );

        assertEq(proposalId, expectedProposalId, "Proposal ID mismatch");

        (
            bytes32 id,
            address proposer,
            string memory descriptionReturned,
            ,
            ,
            uint totalVotes,
            uint startTime,
            uint endTime,
            bool isExecuted,
            ,
            bool isCanceled,
            ,
            address recipientReturned,
            uint amountReturned,
            address tokenReturned
        ) = daoCore.getProposal(proposalId);

        assertEq(id, proposalId, "Proposal id Mismatch");
        assertEq(proposer, user, "Proposer mismatch");
        assertEq(descriptionReturned, description, "Description mismatch");
        assertEq(totalVotes, 0, "Invalid total votes");
        assertEq(startTime, block.timestamp, "Invalid start time");
        assertEq(
            endTime,
            startTime + daoCore.votingPeriod(),
            "Invalid end time"
        );
        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, false, "Is canceled mismatch");
        assertEq(recipientReturned, recipient, "Recipient mismatch");
        assertEq(amountReturned, amount, "Amount mismatch");
        assertEq(tokenReturned, daoGovernanceTokenAddress, "Token mismatch");

        //Second try to create the same proposal
        vm.expectRevert("PROPOSAL_EXISTS");
        daoCore.createProposal(
            description,
            recipient,
            amount,
            daoGovernanceTokenAddress
        );

        vm.stopPrank();
    }

    function testVoteProposalInSupport() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower > 0, "No voting power");

        bool support = true;
        daoCore.voteProposal(proposalId, support);

        (bytes32 id, , , , , uint totalVotes, , , , , , , , , ) = daoCore
            .getProposal(proposalId);

        assertEq(id, proposalId, "Proposal id Mismatch");
        assertEq(totalVotes, votingPower, "Invalid total votes");

        bool userHasVoted = daoCore.userHasVoted(proposalId, secondaryUser);
        assertTrue(userHasVoted, "User already voted");

        bool userVotedFor = daoCore.userVotedFor(proposalId, secondaryUser);
        assertEq(userVotedFor, support, "User supported the proposal");

        vm.stopPrank();
    }

    function testVoteProposalAgainst() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower > 0, "No voting power");

        bool support = false;
        daoCore.voteProposal(proposalId, support);

        (bytes32 id, , , , , uint totalVotes, , , , , , , , , ) = daoCore
            .getProposal(proposalId);

        assertEq(id, proposalId, "Proposal id Mismatch");
        assertEq(totalVotes, votingPower, "Invalid total votes");

        bool userHasVoted = daoCore.userHasVoted(proposalId, secondaryUser);
        assertTrue(userHasVoted, "User already voted");

        bool userVotedFor = daoCore.userVotedFor(proposalId, secondaryUser);
        assertEq(userVotedFor, support, "User voted against the proposal");

        vm.stopPrank();
    }

    function testVoteProposalNoVotingPower() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(thirdUser);

        uint votingPower = daoGovernanceToken.getVotingPower(thirdUser);
        assertTrue(votingPower == 0, "User has voting power");

        bool support = true;
        vm.expectRevert("NO_VOTING_POWER");
        daoCore.voteProposal(proposalId, support);

        (bytes32 id, , , , , uint totalVotes, , , , , , , , , ) = daoCore
            .getProposal(proposalId);

        assertEq(id, proposalId, "Proposal id Mismatch");
        assertEq(totalVotes, 0, "Total votes mismatch");

        bool userHasVoted = daoCore.userHasVoted(proposalId, thirdUser);
        assertTrue(!userHasVoted, "User can't vote");

        vm.stopPrank();
    }

    function testVoteProposalNoExists() public {
        bytes32 proposalId = keccak256(abi.encodePacked(vm.addr(1)));

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower > 0, "User doesnt have voting power");

        bool support = true;
        vm.expectRevert("PROPOSAL_NOT_EXISTS");
        daoCore.voteProposal(proposalId, support);

        (, , , , , uint totalVotes, , , , , , , , , ) = daoCore.getProposal(
            proposalId
        );

        assertEq(totalVotes, 0, "Total votes mismatch");

        bool userHasVoted = daoCore.userHasVoted(proposalId, secondaryUser);
        assertTrue(!userHasVoted, "User can't vote");

        vm.stopPrank();
    }

    function testVoteProposalOwnProposal() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(user);

        uint votingPower = daoGovernanceToken.getVotingPower(user);
        assertTrue(votingPower > 0, "User doesnt have voting power");

        bool support = true;
        vm.expectRevert("CANNOT_VOTE_YOUR_OWN_PROPOSAL");
        daoCore.voteProposal(proposalId, support);

        (, , , , , uint totalVotes, , , , , , , , , ) = daoCore.getProposal(
            proposalId
        );

        assertEq(totalVotes, 0, "Total votes mismatch");

        bool userHasVoted = daoCore.userHasVoted(proposalId, user);
        assertTrue(!userHasVoted, "User can't vote");

        vm.stopPrank();
    }

    function testVoteProposalVotingNoStarted() public {
        uint timestamp = 1;
        uint twoWeeks = timestamp + 2 weeks;
        vm.warp(twoWeeks);
        assertEq(block.timestamp, twoWeeks);

        bytes32 proposalId = _createProposalHelper();

        vm.warp(timestamp);
        assertEq(block.timestamp, timestamp);

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower > 0, "User doesnt have voting power");

        bool support = true;
        vm.expectRevert("VOTING_NOT_STARTED");
        daoCore.voteProposal(proposalId, support);

        (, , , , , uint totalVotes, , , , , , , , , ) = daoCore.getProposal(
            proposalId
        );

        assertEq(totalVotes, 0, "Total votes mismatch");

        bool userHasVoted = daoCore.userHasVoted(proposalId, secondaryUser);
        assertTrue(!userHasVoted, "User can't vote");

        vm.stopPrank();
    }

    function testVoteProposalVotingEnded() public {
        uint timestamp = block.timestamp;
        bytes32 proposalId = _createProposalHelper();

        uint endTime = timestamp + daoCore.votingPeriod() + 11000;

        vm.warp(endTime);
        assertEq(block.timestamp, endTime);

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower > 0, "User doesnt have voting power");

        bool support = true;
        vm.expectRevert("VOTING_ENDED");
        daoCore.voteProposal(proposalId, support);

        (, , , , , uint totalVotes, , , , , , , , , ) = daoCore.getProposal(
            proposalId
        );

        assertEq(totalVotes, 0, "Total votes mismatch");

        bool userHasVoted = daoCore.userHasVoted(proposalId, secondaryUser);
        assertTrue(!userHasVoted, "User can't vote");

        vm.stopPrank();
    }

    function testVoteProposalAlreadyExecuted() public {
        bytes32 proposalId = _executeProposalHelper();

        vm.startPrank(secondaryUser);

        (, , , , , uint totalVotes, , , , , , , , , ) = daoCore.getProposal(
            proposalId
        );

        vm.expectRevert("PROPOSAL_ALREADY_EXECUTED");
        daoCore.voteProposal(proposalId, true);

        (, , , , , uint newTotalVotes, , , , , , , , , ) = daoCore.getProposal(
            proposalId
        );

        assertEq(newTotalVotes, totalVotes, "Total votes mismatch");

        vm.stopPrank();
    }

    function testVoteProposalCanceled() public {
        bytes32 proposalId = _discardProposalHelper();

        vm.startPrank(secondaryUser);

        (, , , , , uint totalVotes, , , , , , , , , ) = daoCore.getProposal(
            proposalId
        );

        vm.expectRevert("PROPOSAL_CANCELED");
        daoCore.voteProposal(proposalId, true);

        (, , , , , uint newTotalVotes, , , , , , , , , ) = daoCore.getProposal(
            proposalId
        );

        assertEq(newTotalVotes, totalVotes, "Total votes mismatch");

        vm.stopPrank();
    }

    function testVoteProposalUserAlreadyVoted() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower > 0, "No voting power");

        bool support = true;
        daoCore.voteProposal(proposalId, support);

        (bytes32 id, , , , , uint totalVotes, , , , , , , , , ) = daoCore
            .getProposal(proposalId);

        assertEq(id, proposalId, "Proposal id Mismatch");
        assertEq(totalVotes, votingPower, "Invalid total votes");

        bool userHasVoted = daoCore.userHasVoted(proposalId, secondaryUser);
        assertTrue(userHasVoted, "User already voted");

        bool userVotedFor = daoCore.userVotedFor(proposalId, secondaryUser);
        assertEq(userVotedFor, support, "User supported the proposal");

        //second try to vote
        vm.expectRevert("USER_ALREADY_VOTED");
        daoCore.voteProposal(proposalId, support);

        (, , , , , uint newTotalVotes, , , , , , , , , ) = daoCore.getProposal(
            proposalId
        );

        assertEq(newTotalVotes, totalVotes, "Invalid total votes");

        vm.stopPrank();
    }

    function testExecuteProposal() public {
        uint timestamp = block.timestamp;
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(owner);

        require(daoGovernanceToken.transfer(secondaryUser, quorumVotes));
        assertTrue(
            daoGovernanceToken.balanceOf(secondaryUser) >= quorumVotes,
            "Insuficcient quorum votes sent"
        );

        vm.stopPrank();

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower >= quorumVotes, "Insuficcient quorum votes");
        daoCore.voteProposal(proposalId, true);

        vm.stopPrank();

        uint endTime = timestamp + daoCore.votingPeriod() + 1000;
        vm.warp(endTime);
        assertEq(block.timestamp, endTime, "End time mismatch");

        vm.startPrank(owner);

        uint recipientTokenBalance = mockToken.balanceOf(recipient);
        uint treasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);

        daoCore.executeProposal(proposalId);

        (
            ,
            ,
            ,
            uint forVotes,
            uint againstVotes,
            uint totalVotes,
            ,
            ,
            bool isExecuted,
            uint executedTimestamp,
            bool isCanceled,
            uint canceledTimestamp,
            address recipientExpected,
            uint amount,
            address token
        ) = daoCore.getProposal(proposalId);

        assertEq(forVotes, votingPower, "For votes mismatch");
        assertEq(againstVotes, 0, "Against votes mismatch");
        assertEq(totalVotes, votingPower, "Total votes mismatch");
        assertEq(isExecuted, true, "Execution failed");
        assertEq(executedTimestamp, endTime, "End time mismatch");
        assertEq(isCanceled, false, "Proposal must not be canceled");
        assertEq(recipientExpected, recipient, "Recipient mismatch");
        assertEq(
            canceledTimestamp,
            0,
            "Proposal must not have canceled timestamp"
        );
        assertEq(token, mockTokenAddress, "Proposal token mismatch");

        bool proposalApproved = daoTreasury.isProposalApproved(proposalId);
        assertTrue(proposalApproved, "Proposal must be approved in treasury");

        bool proposalExecuted = daoTreasury.isProposalExecuted(proposalId);
        assertTrue(proposalExecuted, "Proposal must be executed in treasury");

        uint newRecipientTokenBalance = mockToken.balanceOf(recipient);
        assertEq(
            newRecipientTokenBalance,
            recipientTokenBalance + amount,
            "Recipient token balance mismatch"
        );
        uint newTreasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);
        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance - amount,
            "Treasury token balance mismatch"
        );

        vm.stopPrank();
    }

    function testExecuteProposalNotExists() public {
        bytes32 proposalId = keccak256(abi.encodePacked(vm.addr(1)));

        vm.startPrank(owner);

        uint treasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);

        vm.expectRevert("PROPOSAL_NOT_EXISTS");
        daoCore.executeProposal(proposalId);

        uint newTreasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);
        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance,
            "Treasury must have same token balance"
        );

        bool proposalApproved = daoTreasury.isProposalApproved(proposalId);
        assertTrue(
            !proposalApproved,
            "Proposal must be not approved in treasury"
        );

        bool proposalExecuted = daoTreasury.isProposalExecuted(proposalId);
        assertTrue(
            !proposalExecuted,
            "Proposal must be not executed in treasury"
        );

        vm.stopPrank();
    }

    function testExecuteProposalVotingNotFinished() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(owner);

        uint treasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);

        vm.expectRevert("VOTING_NOT_FINISHED_YET");
        daoCore.executeProposal(proposalId);

        uint newTreasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);
        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance,
            "Treasury must have same token balance"
        );

        bool proposalApproved = daoTreasury.isProposalApproved(proposalId);
        assertTrue(
            !proposalApproved,
            "Proposal must be not approved in treasury"
        );

        bool proposalExecuted = daoTreasury.isProposalExecuted(proposalId);
        assertTrue(
            !proposalExecuted,
            "Proposal must be not executed in treasury"
        );

        vm.stopPrank();
    }

    function testExecuteProposalAlreadyExecuted() public {
        uint timestamp = block.timestamp;
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(owner);

        require(daoGovernanceToken.transfer(secondaryUser, quorumVotes));
        assertTrue(
            daoGovernanceToken.balanceOf(secondaryUser) >= quorumVotes,
            "Insuficcient quorum votes sent"
        );

        vm.stopPrank();

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower >= quorumVotes, "Insuficcient quorum votes");
        daoCore.voteProposal(proposalId, true);

        vm.stopPrank();

        uint endTime = timestamp + daoCore.votingPeriod() + 1000;
        vm.warp(endTime);
        assertEq(block.timestamp, endTime, "End time mismatch");

        vm.startPrank(owner);

        uint recipientTokenBalance = mockToken.balanceOf(recipient);
        uint treasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);

        daoCore.executeProposal(proposalId);

        (
            ,
            ,
            ,
            uint forVotes,
            uint againstVotes,
            uint totalVotes,
            ,
            ,
            bool isExecuted,
            uint executedTimestamp,
            bool isCanceled,
            uint canceledTimestamp,
            address recipientExpected,
            uint amount,
            address token
        ) = daoCore.getProposal(proposalId);

        assertEq(forVotes, votingPower, "For votes mismatch");
        assertEq(againstVotes, 0, "Against votes mismatch");
        assertEq(totalVotes, votingPower, "Total votes mismatch");
        assertEq(isExecuted, true, "Execution failed");
        assertEq(executedTimestamp, endTime, "End time mismatch");
        assertEq(isCanceled, false, "Proposal must not be canceled");
        assertEq(recipientExpected, recipient, "Recipient mismatch");
        assertEq(
            canceledTimestamp,
            0,
            "Proposal must not have canceled timestamp"
        );
        assertEq(token, mockTokenAddress, "Proposal token mismatch");

        bool proposalApproved = daoTreasury.isProposalApproved(proposalId);
        assertTrue(proposalApproved, "Proposal must be approved in treasury");

        bool proposalExecuted = daoTreasury.isProposalExecuted(proposalId);
        assertTrue(proposalExecuted, "Proposal must be executed in treasury");

        uint newRecipientTokenBalance = mockToken.balanceOf(recipient);
        assertEq(
            newRecipientTokenBalance,
            recipientTokenBalance + amount,
            "Recipient token balance mismatch"
        );
        uint newTreasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);
        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance - amount,
            "Treasury token balance mismatch"
        );

        //Second try to execute proposal
        vm.expectRevert("PROPOSAL_ALREADY_EXECUTED");
        daoCore.executeProposal(proposalId);

        uint secondTryRecipientTokenBalance = mockToken.balanceOf(recipient);
        assertEq(
            secondTryRecipientTokenBalance,
            newRecipientTokenBalance,
            "Recipient token balance mismatch"
        );
        uint secondTryTreasuryTokenBalance = mockToken.balanceOf(
            daoTreasuryAddress
        );
        assertEq(
            secondTryTreasuryTokenBalance,
            newTreasuryTokenBalance,
            "Treasury token balance mismatch"
        );

        vm.stopPrank();
    }

    function testExecuteProposalCanceled() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(owner);

        daoCore.discardProposal(proposalId);

        (, , , , , , , , , , bool isCanceled, , , , ) = daoCore.getProposal(
            proposalId
        );

        assertEq(isCanceled, true, "Proposal must be canceled");

        vm.expectRevert("PROPOSAL_CANCELED");
        daoCore.executeProposal(proposalId);

        bool proposalApproved = daoTreasury.isProposalApproved(proposalId);
        assertTrue(
            !proposalApproved,
            "Proposal must be not approved in treasury"
        );

        bool proposalExecuted = daoTreasury.isProposalExecuted(proposalId);
        assertTrue(
            !proposalExecuted,
            "Proposal must be not executed in treasury"
        );

        vm.stopPrank();
    }

    function testExecuteProposalNoQuorumVotesReached() public {
        uint timestamp = block.timestamp;
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower < quorumVotes, "Too much voting power");
        daoCore.voteProposal(proposalId, true);

        vm.stopPrank();

        uint endTime = timestamp + daoCore.votingPeriod() + 1000;
        vm.warp(endTime);
        assertEq(block.timestamp, endTime, "End time mismatch");

        vm.startPrank(owner);

        uint treasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);

        vm.expectRevert("NO_QUORUM_VOTES_REACHED");
        daoCore.executeProposal(proposalId);

        uint newTreasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);
        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance,
            "Treasury must have same token balance"
        );

        bool proposalApproved = daoTreasury.isProposalApproved(proposalId);
        assertTrue(
            !proposalApproved,
            "Proposal must be not approved in treasury"
        );

        bool proposalExecuted = daoTreasury.isProposalExecuted(proposalId);
        assertTrue(
            !proposalExecuted,
            "Proposal must be not executed in treasury"
        );

        vm.stopPrank();
    }

    function testExecuteProposalNotPassed() public {
        uint timestamp = block.timestamp;
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(owner);

        require(daoGovernanceToken.transfer(secondaryUser, quorumVotes));
        assertTrue(
            daoGovernanceToken.balanceOf(secondaryUser) >= quorumVotes,
            "Insuficcient quorum votes sent"
        );

        vm.stopPrank();

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower >= quorumVotes, "Insuficcient quorum votes");
        daoCore.voteProposal(proposalId, false);

        vm.stopPrank();

        uint endTime = timestamp + daoCore.votingPeriod() + 1000;
        vm.warp(endTime);
        assertEq(block.timestamp, endTime, "End time mismatch");

        vm.startPrank(owner);

        uint treasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);

        vm.expectRevert("PROPOSAL_NOT_PASSED");
        daoCore.executeProposal(proposalId);

        uint newTreasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);
        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance,
            "Treasury must have same token balance"
        );

        bool proposalApproved = daoTreasury.isProposalApproved(proposalId);
        assertTrue(
            !proposalApproved,
            "Proposal must be not approved in treasury"
        );

        bool proposalExecuted = daoTreasury.isProposalExecuted(proposalId);
        assertTrue(
            !proposalExecuted,
            "Proposal must be not executed in treasury"
        );

        vm.stopPrank();
    }

    function testDiscardProposalByProposer() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(user);

        daoCore.discardProposal(proposalId);

        (
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            bool isExecuted,
            ,
            bool isCanceled,
            uint canceledTimestamp,
            ,
            ,

        ) = daoCore.getProposal(proposalId);

        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, true, "Proposal must be canceled");
        assertEq(
            canceledTimestamp,
            block.timestamp,
            "Canceled timestamp mismatch"
        );

        vm.stopPrank();
    }

    function testDiscardProposalByOwner() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(owner);

        daoCore.discardProposal(proposalId);

        (
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            bool isExecuted,
            ,
            bool isCanceled,
            uint canceledTimestamp,
            ,
            ,

        ) = daoCore.getProposal(proposalId);

        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, true, "Proposal must be canceled");
        assertEq(
            canceledTimestamp,
            block.timestamp,
            "Canceled timestamp mismatch"
        );

        vm.stopPrank();
    }

    function testDiscardProposalNotExists() public {
        bytes32 proposalId = keccak256(abi.encodePacked(vm.addr(1)));

        vm.startPrank(user);

        vm.expectRevert("PROPOSAL_NOT_EXISTS");
        daoCore.discardProposal(proposalId);

        vm.stopPrank();
    }

    function testDiscardProposalNoAuthorized() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(secondaryUser);

        vm.expectRevert("NOT_AUTHORIZED");
        daoCore.discardProposal(proposalId);

        (
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            bool isExecuted,
            ,
            bool isCanceled,
            uint canceledTimestamp,
            ,
            ,

        ) = daoCore.getProposal(proposalId);

        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, false, "Proposal must not be canceled");
        assertEq(canceledTimestamp, 0, "Canceled timestamp must be 0");

        vm.stopPrank();
    }

    function testDiscardProposalExecuted() public {
        bytes32 proposalId = _executeProposalHelper();

        vm.startPrank(owner);

        vm.expectRevert("PROPOSAL_ALREADY_EXECUTED");
        daoCore.discardProposal(proposalId);

        (
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            bool isExecuted,
            ,
            bool isCanceled,
            uint canceledTimestamp,
            ,
            ,

        ) = daoCore.getProposal(proposalId);

        assertEq(isExecuted, true, "Is executed mismatch");
        assertEq(isCanceled, false, "Proposal must not be canceled");
        assertEq(canceledTimestamp, 0, "Canceled timestamp mismatch");

        vm.stopPrank();
    }

    function testDiscardProposalCanceled() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(user);

        daoCore.discardProposal(proposalId);

        (
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            bool isExecuted,
            ,
            bool isCanceled,
            uint canceledTimestamp,
            ,
            ,

        ) = daoCore.getProposal(proposalId);

        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, true, "Proposal must be canceled");
        assertEq(
            canceledTimestamp,
            block.timestamp,
            "Canceled timestamp mismatch"
        );

        //Second try to cancel the proposal
        vm.expectRevert("PROPOSAL_ALREADY_CANCELED");
        daoCore.discardProposal(proposalId);

        vm.stopPrank();
    }

    function testUserHasVoted() public {
        bytes32 proposalId = _createProposalHelper();

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower > 0, "No voting power");

        bool support = true;
        daoCore.voteProposal(proposalId, support);

        (bytes32 id, , , , , uint totalVotes, , , , , , , , , ) = daoCore
            .getProposal(proposalId);

        assertEq(id, proposalId, "Proposal id Mismatch");
        assertEq(totalVotes, votingPower, "Invalid total votes");

        bool userVotedFor = daoCore.userVotedFor(proposalId, secondaryUser);
        assertEq(userVotedFor, support, "User supported the proposal");

        vm.stopPrank();

        bool userHasVoted = daoCore.userHasVoted(proposalId, secondaryUser);
        assertTrue(userHasVoted, "User voted");
    }

    function testUserHasntVoted() public {
        bytes32 proposalId = _createProposalHelper();

        bool userHasVoted = daoCore.userHasVoted(proposalId, secondaryUser);
        assertTrue(!userHasVoted, "User not voted yet");
    }

    function testGetProposal() public {
        vm.startPrank(user);

        uint userVotingPower = daoGovernanceToken.getVotingPower(user);
        assertTrue(
            userVotingPower >= daoCore.proposalThreshold(),
            "Insufficient voting power"
        );

        string memory description = "Proposal";
        uint amount = 1_000 * 1e18;

        bytes32 expectedProposalId = keccak256(
            abi.encodePacked(user, description, recipient, mockTokenAddress)
        );

        bytes32 proposalId = daoCore.createProposal(
            description,
            recipient,
            amount,
            mockTokenAddress
        );

        assertEq(proposalId, expectedProposalId, "Proposal ID mismatch");

        (
            bytes32 id,
            address proposer,
            string memory descriptionReturned,
            ,
            ,
            uint totalVotes,
            uint startTime,
            uint endTime,
            bool isExecuted,
            ,
            bool isCanceled,
            ,
            address recipientReturned,
            uint amountReturned,
            address tokenReturned
        ) = daoCore.getProposal(proposalId);

        assertEq(id, proposalId, "Proposal id Mismatch");
        assertEq(proposer, user, "Proposer mismatch");
        assertEq(descriptionReturned, description, "Description mismatch");
        assertEq(totalVotes, 0, "Invalid total votes");
        assertEq(startTime, block.timestamp, "Invalid start time");
        assertEq(
            endTime,
            startTime + daoCore.votingPeriod(),
            "Invalid end time"
        );
        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, false, "Is canceled mismatch");
        assertEq(recipientReturned, recipient, "Recipient mismatch");
        assertEq(amountReturned, amount, "Amount mismatch");
        assertEq(tokenReturned, mockTokenAddress, "Token mismatch");

        vm.stopPrank();
    }

    function _createProposalHelper() internal returns (bytes32 proposalId) {
        vm.startPrank(user);

        uint userVotingPower = daoGovernanceToken.getVotingPower(user);
        assertTrue(
            userVotingPower >= daoCore.proposalThreshold(),
            "Insufficient voting power"
        );

        string memory description = "Proposal";
        uint amount = 1_000 * 1e18;

        bytes32 expectedProposalId = keccak256(
            abi.encodePacked(user, description, recipient, mockTokenAddress)
        );

        proposalId = daoCore.createProposal(
            description,
            recipient,
            amount,
            mockTokenAddress
        );

        assertEq(proposalId, expectedProposalId, "Proposal ID mismatch");

        (
            bytes32 id,
            address proposer,
            string memory descriptionReturned,
            ,
            ,
            uint totalVotes,
            uint startTime,
            uint endTime,
            bool isExecuted,
            ,
            bool isCanceled,
            ,
            address recipientReturned,
            uint amountReturned,
            address tokenReturned
        ) = daoCore.getProposal(proposalId);

        assertEq(id, proposalId, "Proposal id Mismatch");
        assertEq(proposer, user, "Proposer mismatch");
        assertEq(descriptionReturned, description, "Description mismatch");
        assertEq(totalVotes, 0, "Invalid total votes");
        assertEq(startTime, block.timestamp, "Invalid start time");
        assertEq(
            endTime,
            startTime + daoCore.votingPeriod(),
            "Invalid end time"
        );
        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, false, "Is canceled mismatch");
        assertEq(recipientReturned, recipient, "Recipient mismatch");
        assertEq(amountReturned, amount, "Amount mismatch");
        assertEq(tokenReturned, mockTokenAddress, "Token mismatch");

        vm.stopPrank();
    }

    function _executeProposalHelper() internal returns (bytes32 proposalId) {
        uint timestamp = block.timestamp;
        proposalId = _createProposalHelper();

        vm.startPrank(owner);

        require(daoGovernanceToken.transfer(secondaryUser, quorumVotes));
        assertTrue(
            daoGovernanceToken.balanceOf(secondaryUser) >= quorumVotes,
            "Insuficcient quorum votes sent"
        );

        vm.stopPrank();

        vm.startPrank(secondaryUser);

        uint votingPower = daoGovernanceToken.getVotingPower(secondaryUser);
        assertTrue(votingPower >= quorumVotes, "Insuficcient quorum votes");
        daoCore.voteProposal(proposalId, true);

        vm.stopPrank();

        uint endTime = timestamp + daoCore.votingPeriod() + 1000;
        vm.warp(endTime);
        assertEq(block.timestamp, endTime, "End time mismatch");

        vm.startPrank(owner);

        uint recipientTokenBalance = mockToken.balanceOf(recipient);
        uint treasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);

        daoCore.executeProposal(proposalId);

        (
            ,
            ,
            ,
            uint forVotes,
            ,
            uint totalVotes,
            ,
            ,
            bool isExecuted,
            ,
            ,
            ,
            address recipientExpected,
            uint amount,

        ) = daoCore.getProposal(proposalId);

        assertEq(forVotes, votingPower, "For votes mismatch");
        assertEq(totalVotes, votingPower, "Total votes mismatch");
        assertEq(isExecuted, true, "Execution failed");
        assertEq(recipientExpected, recipient, "Recipient mismatch");

        bool proposalApproved = daoTreasury.isProposalApproved(proposalId);
        assertTrue(proposalApproved, "Proposal must be approved in treasury");

        bool proposalExecuted = daoTreasury.isProposalExecuted(proposalId);
        assertTrue(proposalExecuted, "Proposal must be executed in treasury");

        uint newRecipientTokenBalance = mockToken.balanceOf(recipient);
        assertEq(
            newRecipientTokenBalance,
            recipientTokenBalance + amount,
            "Recipient token balance mismatch"
        );
        uint newTreasuryTokenBalance = mockToken.balanceOf(daoTreasuryAddress);
        assertEq(
            newTreasuryTokenBalance,
            treasuryTokenBalance - amount,
            "Treasury token balance mismatch"
        );

        vm.stopPrank();
    }

    function _discardProposalHelper() internal returns (bytes32 proposalId) {
        proposalId = _createProposalHelper();

        vm.startPrank(user);

        daoCore.discardProposal(proposalId);

        (
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            bool isExecuted,
            ,
            bool isCanceled,
            uint canceledTimestamp,
            ,
            ,

        ) = daoCore.getProposal(proposalId);

        assertEq(isExecuted, false, "Is executed mismatch");
        assertEq(isCanceled, true, "Proposal must be canceled");
        assertEq(
            canceledTimestamp,
            block.timestamp,
            "Canceled timestamp mismatch"
        );

        vm.stopPrank();
    }
}
