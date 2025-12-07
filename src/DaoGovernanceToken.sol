// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title DaoGovernanceToken
 * @author JulioCe98
 * @notice DaoGovernanceToken is the governance token of this DAO
 */
contract DaoGovernanceToken is ERC20, Ownable {
    mapping(bytes32 => bool) public hasDelegated;
    mapping(bytes32 => address) public delegatedTo;
    mapping(bytes32 => uint) public delegatedVotes;

    constructor(
        string memory name_,
        string memory symbol_,
        uint initialSupply_
    ) ERC20(name_, symbol_) Ownable(msg.sender) {
        _mint(msg.sender, initialSupply_);
    }

    function getVotingPower(
        address userAddress_
    ) external view returns (uint votingPower) {
        votingPower = balanceOf(userAddress_);
    }

    function mintTokens(uint amount_) external onlyOwner {
        _mint(msg.sender, amount_);
    }

    function burnTokens(uint amount_) external {
        _burn(msg.sender, amount_);
    }

    function delegateVotes(address to_, uint amount_) external {
        require(to_ != address(0), "INVALID_ADDRESS");
        require(to_ != msg.sender, "SAME_ADDRESS_DELEGATION");
        require(amount_ > 0, "INVALID_AMOUNT");
        require(balanceOf(msg.sender) >= amount_, "INSUFFICIENT_BALANCE");

        transfer(to_, amount_);

        bytes32 delegationTo = keccak256(abi.encodePacked(msg.sender, to_));

        hasDelegated[delegationTo] = true;
        delegatedTo[delegationTo] = to_;
        delegatedVotes[delegationTo] += amount_;
    }

    function undelegateVotes(address to_, uint amount_) external {
        bytes32 delegationTo = keccak256(abi.encodePacked(msg.sender, to_));

        require(hasDelegated[delegationTo], "NO_DELEGATION_FOUND");
        uint delegatedVotesAmount = delegatedVotes[delegationTo];
        require(
            delegatedVotesAmount >= amount_,
            "INSUFFICIENT_DELEGATED_VOTES"
        );

        delegatedVotes[delegationTo] -= amount_;

        address from = delegatedTo[delegationTo];
        _transfer(from, msg.sender, amount_);

        delegatedVotesAmount = delegatedVotes[delegationTo];

        if (delegatedVotesAmount == 0) {
            delete hasDelegated[delegationTo];
            delete delegatedTo[delegationTo];
        }
    }
}
