// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {DaoCore} from "./DaoCore.sol";

/**
 * @title DaoTreasury
 * @author Julioce98
 * @notice DaoTreasury is the vault of the DAO
 */
contract DaoTreasury is Ownable {
    using SafeERC20 for IERC20;

    DaoCore daoCore;

    mapping(bytes32 => bool) proposalsApproved;
    mapping(bytes32 => bool) executedProposals;

    event onDaoConfig(address daoCoreAddress, uint timestamp);
    event onFundsAdded(
        address indexed from,
        address indexed token,
        uint indexed amount
    );
    event onFundsWithdrawn(
        address indexed from,
        address indexed to,
        address token,
        uint indexed amount
    );

    event onProposalApproved(
        bytes32 indexed proposalId,
        uint indexed timestamp
    );

    event onProposalExecuted(
        bytes32 indexed proposalId,
        uint indexed timestamp,
        address to,
        address token,
        uint amount
    );

    constructor(address daoCoreAddress_) Ownable(msg.sender) {
        daoCore = DaoCore(daoCoreAddress_);
    }

    /**
     * Gets the dao core address
     * @return daoCoreAddress Address of the dao core
     */
    function getDaoCore() external view returns (address daoCoreAddress) {
        daoCoreAddress = address(daoCore);
    }

    /**
     * Allows change the dao core address for multiple versions
     * @param newDaoCoreAddress_  Dao Core address
     */
    function setDaoCore(address newDaoCoreAddress_) external onlyOwner {
        require(newDaoCoreAddress_ != address(0), "INVALID_ADDRESS");
        daoCore = DaoCore(newDaoCoreAddress_);
        emit onDaoConfig(newDaoCoreAddress_, block.timestamp);
    }

    /**
     * Allows deposit ETH
     */
    receive() external payable {
        require(msg.value > 0, "NO_ETH_SENT");
        emit onFundsAdded(msg.sender, address(0), msg.value);
    }

    /**
     * Allows deposit ETH
     */
    function addEth() external payable {
        require(msg.value > 0, "NO_ETH_SENT");
        emit onFundsAdded(msg.sender, address(0), msg.value);
    }

    /**
     * Allows add tokens to the treasury
     * @param tokenAddress_ Address of the token
     * @param amount_ Amount of the token
     */
    function addTokens(address tokenAddress_, uint amount_) external {
        require(tokenAddress_ != address(0), "INVALID_TOKEN");
        require(amount_ > 0, "INVALID_TOKEN_AMOUNT");

        IERC20 token = IERC20(tokenAddress_);
        uint senderBalance = token.balanceOf(msg.sender);
        require(senderBalance >= amount_, "INSUFFICIENT_TOKEN_BALANCE");

        token.safeTransferFrom(msg.sender, address(this), amount_);

        emit onFundsAdded(msg.sender, tokenAddress_, amount_);
    }

    /**
     * Allows withdraw eth from the treasury
     * @param to_  Address to send the eth (if address(0) then msg.sender)
     * @param amount_  Amount of eth to withdraw
     */
    function withdrawEth(address to_, uint amount_) external onlyOwner {
        require(amount_ > 0, "INVALID_AMOUNT");
        require(address(this).balance >= amount_, "INSUFFICIENT_ETH_BALANCE");

        address to = to_ == address(0) ? msg.sender : to_;

        (bool status, ) = to.call{value: amount_}("");
        require(status, "ETH_TRANSFER_FAILED");

        emit onFundsWithdrawn(msg.sender, to, address(0), amount_);
    }

    /**
     * Allows withdraw tokens from the treasury
     * @param to_ Address to send the tokens (if address(0) then msg.sender)
     * @param token_ Token address
     * @param amount_ Amount of tokens to withdraw
     */
    function withdrawTokens(
        address to_,
        address token_,
        uint amount_
    ) external onlyOwner {
        require(token_ != address(0), "INVALID_TOKEN");
        require(amount_ > 0, "INVALID_AMOUNT");

        address to = to_ == address(0) ? msg.sender : to_;

        IERC20 token = IERC20(token_);
        uint tokenBalance = token.balanceOf(address(this));
        require(tokenBalance >= amount_, "INSUFFICIENT_TOKEN_BALANCE");

        token.safeTransfer(to, amount_);

        emit onFundsWithdrawn(msg.sender, to, token_, amount_);
    }

    /**
     * Gets the proposal status
     * @param proposalId_  Proposal ID
     * @return isApproved True/false if the proposal was approved or not
     */
    function isProposalApproved(
        bytes32 proposalId_
    ) external view returns (bool isApproved) {
        isApproved = proposalsApproved[proposalId_];
    }

    /**
     * Checks if a proposal was executed or not
     * @param proposalId_  Proposal ID
     */
    function isProposalExecuted(
        bytes32 proposalId_
    ) external view returns (bool isExecuted) {
        isExecuted = executedProposals[proposalId_];
    }

    /**
     * Approves a proposal
     * @param proposalId_ ID of the proposal
     */
    function approveProposal(bytes32 proposalId_) external {
        require(msg.sender == address(daoCore), "ONLY_DAO_CAN_APPROVE");
        require(!proposalsApproved[proposalId_], "PROPOSAL_ALREADY_APPROVED");
        proposalsApproved[proposalId_] = true;

        emit onProposalApproved(proposalId_, block.timestamp);
    }

    /**
     * Executes the proposal
     * @param proposalId_ Proposal ID
     * @param to_ Recipient address
     * @param token_ Token address (address(0) for ETH)
     * @param amount_ Amount to transfer
     */
    function executeProposal(
        bytes32 proposalId_,
        address to_,
        address token_,
        uint amount_
    ) external {
        require(msg.sender == address(daoCore), "ONLY_DAO_CAN_EXECUTE");
        require(proposalsApproved[proposalId_], "PROPOSAL_NOT_APPROVED");
        require(!executedProposals[proposalId_], "PROPOSAL_ALREADY_EXECUTED");
        require(to_ != address(0), "INVALID_RECIPIENT");
        require(amount_ > 0, "INVALID_PROPOSAL_AMOUNT");

        executedProposals[proposalId_] = true;

        if (token_ == address(0)) {
            uint ethBalance = address(this).balance;
            require(ethBalance >= amount_, "INSUFFICIENT_ETH_BALANCE");

            (bool status, ) = to_.call{value: amount_}("");
            require(status, "ETH_TRANSFER_FAILED");
        } else {
            IERC20 token = IERC20(token_);
            uint tokenBalance = token.balanceOf(address(this));
            require(tokenBalance >= amount_, "INSUFFICIENT_TOKEN_BALANCE");

            token.safeTransfer(to_, amount_);
        }

        emit onProposalExecuted(
            proposalId_,
            block.timestamp,
            to_,
            token_,
            amount_
        );
    }
}
