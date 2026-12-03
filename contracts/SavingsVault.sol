// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { CallbackBase } from "./ReactiveBase.sol";

/// @title SavingsVault
/// @notice Destination-side vault on Base Sepolia. Holds ETH and, whenever the
/// Reactive callback proxy delivers a `sweep()` callback from the authorized
/// reactive contract, moves a fixed percentage of its balance to the savings
/// address. Nobody else can trigger a sweep: the caller must be the callback
/// proxy and the injected sender must be the reactive contract.
contract SavingsVault is CallbackBase {
    event Swept(uint256 amount, uint256 atBlock);

    /// @notice Percentage of the vault balance moved on each sweep (10%).
    uint256 public constant SWEEP_BPS = 1000; // basis points of 10_000

    /// @notice Where swept funds go.
    address public immutable savingsAddress;

    constructor(
        address callbackProxy_,
        address reactiveContract_,
        address savingsAddress_
    ) payable CallbackBase(callbackProxy_, reactiveContract_) {
        savingsAddress = savingsAddress_;
    }

    /// @notice Callback entry point. The first argument is overwritten by the
    /// network with the reactive contract's address and is authenticated
    /// against the immutable authorized sender.
    function sweep(address reactive_) external onlyServiceProvider onlyCallbackSender(reactive_) {
        uint256 amount = (address(this).balance * SWEEP_BPS) / 10_000;
        if (amount > 0) {
            (bool ok, ) = payable(savingsAddress).call{value: amount}(new bytes(0));
            require(ok, "sweep transfer failed");
        }
        emit Swept(amount, block.number);
    }

    /// @notice Settles outstanding callback debt from this contract's balance.
    function coverDebt() external {
        _coverDebt();
    }
}
