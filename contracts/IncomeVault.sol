// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

/// @title IncomeVault
/// @notice Origin-side vault on Base Sepolia. Every ETH deposit emits
/// `IncomeReceived`, the event the reactive contract subscribes to.
contract IncomeVault {
    event IncomeReceived(address indexed from, uint256 amount);

    address public immutable owner;

    constructor() {
        owner = msg.sender;
    }

    receive() external payable {
        emit IncomeReceived(msg.sender, msg.value);
    }

    function deposit() external payable {
        emit IncomeReceived(msg.sender, msg.value);
    }

    /// @notice Lets the owner recover funds parked in the vault.
    function withdraw(uint256 amount_) external {
        require(msg.sender == owner, "not owner");
        (bool ok, ) = payable(owner).call{value: amount_}(new bytes(0));
        require(ok, "withdraw failed");
    }
}
