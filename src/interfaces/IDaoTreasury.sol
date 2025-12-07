// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

interface IDaoTreasury {
    function approveProposal(bytes32 proposalId_) external;

    function executeProposal(
        bytes32 proposalId_,
        address to_,
        address token_,
        uint amount_
    ) external;
}
