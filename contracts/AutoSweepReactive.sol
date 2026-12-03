// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { ReactiveBase, ISystemContractLike, LogRecord } from "./ReactiveBase.sol";

/// @title AutoSweepReactive
/// @notice Reactive Smart Contract on Reactive Lasna. Subscribes to
/// `IncomeReceived(address,uint256)` events from the IncomeVault on
/// Base Sepolia and, for every deposit, requests a callback that makes the
/// SavingsVault on Base Sepolia sweep 10% of its balance into savings.
/// Set it once and forget it: no keeper, no bot, no manual trigger.
contract AutoSweepReactive is ReactiveBase {
    uint256 private constant BASE_SEPOLIA_CHAIN_ID = 84532;
    uint64 private constant CALLBACK_GAS_LIMIT = 1000000;

    /// @notice keccak256("IncomeReceived(address,uint256)")
    uint256 private constant INCOME_TOPIC0 =
        0xd5ee6b7d9a8d86ee35109671b287d23a05380d802f4a327dea2a68231378c689;

    address public immutable owner;
    address public immutable incomeVault;

    /// @notice Callback recipient on Base Sepolia; set once after both sides
    /// are deployed (the callback contract needs this contract's address at
    /// construction, so the cycle is broken on this side, per the docs).
    address public savingsVault;

    uint256 public reactions;

    event SweepRequested(uint256 indexed originTxHash, uint256 depositAmount);

    constructor(address incomeVault_) payable {
        owner = msg.sender;
        incomeVault = incomeVault_;
        SYSTEM.subscribe(
            BASE_SEPOLIA_CHAIN_ID,
            incomeVault_,
            INCOME_TOPIC0,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE
        );
    }

    function setSavingsVault(address savingsVault_) external {
        require(msg.sender == owner, "not owner");
        require(savingsVault == address(0), "already set");
        savingsVault = savingsVault_;
    }

    /// @inheritdoc ReactiveBase
    function react(LogRecord memory log_) external override onlySystem {
        if (log_.topic0 != INCOME_TOPIC0 || savingsVault == address(0)) {
            return; // Not ours, or not wired up yet: fall through, don't revert.
        }
        uint256 depositAmount = log_.data.length >= 32
            ? abi.decode(log_.data, (uint256))
            : 0;
        reactions += 1;
        bytes memory payload = abi.encodeWithSignature(
            "sweep(address)",
            address(0) // Placeholder: the network injects this contract's address.
        );
        SYSTEM.requestCallbackV_1_0(
            ISystemContractLike.CallbackConfiguration_V_1_0({
                chainId: BASE_SEPOLIA_CHAIN_ID,
                recipient: savingsVault,
                gasLimit: CALLBACK_GAS_LIMIT,
                payload: payload
            })
        );
        emit SweepRequested(log_.txHash, depositAmount);
    }

    /// @notice Settles outstanding debt from this contract's own balance.
    function coverDebt() external {
        _coverDebt();
    }
}
