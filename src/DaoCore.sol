// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {DaoGovernanceToken} from "./DaoGovernanceToken.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IDaoTreasury} from "../src/interfaces/IDaoTreasury.sol";

/**
 * @title DaoCore
 * @author Julioce98
 * @notice DaoCore is the main smart contract that defines the DAO's rules
 */
contract DaoCore is Ownable {
    struct Proposal {
        bytes32 id;
        address proposer;
        string description;
        uint forVotes;
        uint againstVotes;
        uint totalVotes;
        uint startTime;
        uint endTime;
        bool isExecuted;
        uint executedTimestamp;
        bool isCanceled;
        uint canceledTimestamp;
        address recipient;
        uint amount;
        address token;
        mapping(address => bool) hasVoted;
        mapping(address => bool) votedFor;
    }

    DaoGovernanceToken governanceToken;
    IDaoTreasury iDaoTreasury;

    address treasuryAddress;
    uint public proposalThreshold;
    uint public votingPeriod;
    uint public quorumVotes;

    mapping(bytes32 => Proposal) public proposals;

    event onProposalThresholdChanged(uint newProposalThreshold);
    event onVotingPeriodChanged(uint newVotingPeriod);
    event onQuorumVotesChanged(uint newQuorumVotes);
    event onProposalCreated(
        bytes32 proposalId,
        address proposer,
        string description,
        address recipient,
        uint amount,
        address token
    );
    event onVoteProposal(
        bytes32 proposalId,
        address voter,
        bool support,
        uint timestamp
    );
    event onDiscardProposal(
        bytes32 proposalId,
        address discarder,
        uint timestamp
    );
    event onExecutedProposal(
        bytes32 proposalId,
        uint timestamp,
        uint supportVotesPercentage
    );

    /**
     * Constructor of the smart contract
     * @param governanceTokenAddress_ Is the address of the governance token
     * @param treasuryAddress_ Treasury address
     * @param proposalThreshold_ Min amount of governance tokens to create a proposal
     * @param votingPeriod_ Timelapse of the voting perios
     * @param quorumVotes_ Min votes necessary to accept a proposal
     */
    constructor(
        address governanceTokenAddress_,
        address treasuryAddress_,
        uint proposalThreshold_,
        uint votingPeriod_,
        uint quorumVotes_
    ) Ownable(msg.sender) {
        governanceToken = DaoGovernanceToken(governanceTokenAddress_);
        iDaoTreasury = IDaoTreasury(treasuryAddress_);
        treasuryAddress = treasuryAddress_;
        proposalThreshold = proposalThreshold_;
        votingPeriod = votingPeriod_;
        quorumVotes = quorumVotes_;
    }

    /**
     * Allows change the proposal threshold
     * @param newProposalThreshold_ The new proposal threshold
     */
    function changeProposalThreshold(
        uint newProposalThreshold_
    ) external onlyOwner {
        require(newProposalThreshold_ > 0, "INVALID_THRESHOLD");
        proposalThreshold = newProposalThreshold_;
        emit onProposalThresholdChanged(newProposalThreshold_);
    }

    /**
     * Allows change the voting period
     * @param newVotingPeriod_  New voting period
     */
    function changeVotingPeriod(uint newVotingPeriod_) external onlyOwner {
        require(newVotingPeriod_ > 0, "INVALID_VOTING_PERIOD");
        votingPeriod = newVotingPeriod_;
        emit onVotingPeriodChanged(newVotingPeriod_);
    }

    /**
     * Allows change the quorum votes
     * @param newQuorumVotes_  New quorum votes
     */
    function changeQuorumVotes(uint newQuorumVotes_) external onlyOwner {
        require(newQuorumVotes_ > 0, "INVALID_QUORUM_VOTES");
        quorumVotes = newQuorumVotes_;
        emit onQuorumVotesChanged(newQuorumVotes_);
    }

    /**
     * Allows an user to create a proposal
     * @param description_ Proposal description
     * @param recipient_ Address to send the funds of the proposal
     * @param amount_ Amount to be sent if the proposal is approved
     * @param token_ Token address to be sent if the proposal is approved
     */
    function createProposal(
        string memory description_,
        address recipient_,
        uint amount_,
        address token_
    ) external returns (bytes32 proposalId) {
        require(
            governanceToken.getVotingPower(msg.sender) >= proposalThreshold,
            "INSUFFICIENT_VOTING_POWER"
        );
        require(bytes(description_).length > 0, "INVALID_DESCRIPTION");
        require(recipient_ != address(0), "INVALID_RECIPIENT");
        require(amount_ > 0, "INVALID_AMOUNT");

        proposalId = keccak256(
            abi.encodePacked(msg.sender, description_, recipient_, token_)
        );

        Proposal storage proposal = proposals[proposalId];
        require(proposal.proposer == address(0), "PROPOSAL_EXISTS");

        proposal.id = proposalId;
        proposal.proposer = msg.sender;
        proposal.description = description_;
        proposal.startTime = block.timestamp;
        proposal.endTime = block.timestamp + votingPeriod;
        proposal.recipient = recipient_;
        proposal.amount = amount_;
        proposal.token = token_;

        emit onProposalCreated(
            proposalId,
            msg.sender,
            description_,
            recipient_,
            amount_,
            token_
        );
    }

    /**
     * Allows an user to vote for a proposal
     * @param proposalId_  Proposal Id
     * @param support_ True if the user supports the proposal, false otherwise
     */
    function voteProposal(bytes32 proposalId_, bool support_) external {
        uint votingPower = governanceToken.getVotingPower(msg.sender);
        require(votingPower > 0, "NO_VOTING_POWER");

        Proposal storage proposal = proposals[proposalId_];
        require(proposal.proposer != address(0), "PROPOSAL_NOT_EXISTS");
        require(
            proposal.proposer != msg.sender,
            "CANNOT_VOTE_YOUR_OWN_PROPOSAL"
        );
        require(!proposal.isExecuted, "PROPOSAL_ALREADY_EXECUTED");
        require(!proposal.isCanceled, "PROPOSAL_CANCELED");
        require(block.timestamp >= proposal.startTime, "VOTING_NOT_STARTED");
        require(block.timestamp < proposal.endTime, "VOTING_ENDED");
        require(!proposal.hasVoted[msg.sender], "USER_ALREADY_VOTED");

        if (support_) proposal.forVotes += votingPower;
        else proposal.againstVotes += votingPower;

        proposal.totalVotes += votingPower;
        proposal.hasVoted[msg.sender] = true;
        proposal.votedFor[msg.sender] = support_;

        emit onVoteProposal(proposalId_, msg.sender, support_, block.timestamp);
    }

    /**
     * Allows execute a proposal
     * @param proposalId_ Id of the proposal
     */
    function executeProposal(bytes32 proposalId_) external onlyOwner {
        Proposal storage proposal = proposals[proposalId_];
        require(proposal.proposer != address(0), "PROPOSAL_NOT_EXISTS");

        require(!proposal.isExecuted, "PROPOSAL_ALREADY_EXECUTED");
        require(!proposal.isCanceled, "PROPOSAL_CANCELED");
        require(block.timestamp >= proposal.endTime, "VOTING_NOT_FINISHED_YET");
        require(proposal.totalVotes >= quorumVotes, "NO_QUORUM_VOTES_REACHED");

        uint supportVotesPercentage = (proposal.forVotes * 100) /
            proposal.totalVotes;

        require(supportVotesPercentage > 50, "PROPOSAL_NOT_PASSED");

        proposal.isExecuted = true;
        proposal.executedTimestamp = block.timestamp;

        iDaoTreasury.approveProposal(proposalId_);
        iDaoTreasury.executeProposal(
            proposalId_,
            proposal.recipient,
            proposal.token,
            proposal.amount
        );

        emit onExecutedProposal(
            proposalId_,
            block.timestamp,
            supportVotesPercentage
        );
    }

    /**
     * Allows the proposer or the owner to cancel a proposal
     * @param proposalId_ Proposal ID
     */
    function discardProposal(bytes32 proposalId_) external {
        Proposal storage proposal = proposals[proposalId_];
        require(proposal.proposer != address(0), "PROPOSAL_NOT_EXISTS");

        require(
            proposal.proposer == msg.sender || owner() == msg.sender,
            "NOT_AUTHORIZED"
        );

        require(!proposal.isExecuted, "PROPOSAL_ALREADY_EXECUTED");
        require(!proposal.isCanceled, "PROPOSAL_ALREADY_CANCELED");

        proposal.isCanceled = true;
        proposal.canceledTimestamp = block.timestamp;

        emit onDiscardProposal(proposalId_, msg.sender, block.timestamp);
    }

    /**
     * Checks if an user has voted yet in a proposal
     * @param proposalId_  Proposal ID
     * @param userAddress_  User address
     */
    function userHasVoted(
        bytes32 proposalId_,
        address userAddress_
    ) external view returns (bool hasVoted) {
        hasVoted = proposals[proposalId_].hasVoted[userAddress_];
    }

    /**
     * Returns the support vote of an user in a proposal
     * @param proposalId_  Proposal ID
     * @param userAddress_  User address
     */
    function userVotedFor(
        bytes32 proposalId_,
        address userAddress_
    ) external view returns (bool votedFor) {
        votedFor = proposals[proposalId_].votedFor[userAddress_];
    }

    /**
     * Returns a proposal data
     * @param proposalId_ Proposal Id
     * @return id Id of the proposal
     * @return proposer Who created the proposal
     * @return description Proposal description
     * @return forVotes Support votes
     * @return againstVotes Againts votes
     * @return totalVotes Total votes
     * @return startTime Start time of the proposal
     * @return endTime Expected end time of the proposal
     * @return isExecuted If the proposal was executed
     * @return executedTimestamp Timestamp of the execution
     * @return isCanceled If the proposal was canceled
     * @return canceledTimestamp Timestamp of the cancellation
     * @return recipient Where the founds will be send
     * @return amount Amount of founds to send
     * @return token Currency address token of the proposal
     */
    function getProposal(
        bytes32 proposalId_
    )
        external
        view
        returns (
            bytes32 id,
            address proposer,
            string memory description,
            uint forVotes,
            uint againstVotes,
            uint totalVotes,
            uint startTime,
            uint endTime,
            bool isExecuted,
            uint executedTimestamp,
            bool isCanceled,
            uint canceledTimestamp,
            address recipient,
            uint amount,
            address token
        )
    {
        Proposal storage proposal = proposals[proposalId_];
        return (
            proposal.id,
            proposal.proposer,
            proposal.description,
            proposal.forVotes,
            proposal.againstVotes,
            proposal.totalVotes,
            proposal.startTime,
            proposal.endTime,
            proposal.isExecuted,
            proposal.executedTimestamp,
            proposal.isCanceled,
            proposal.canceledTimestamp,
            proposal.recipient,
            proposal.amount,
            proposal.token
        );
    }
}
