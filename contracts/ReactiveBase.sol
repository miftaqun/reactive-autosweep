// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

/// @notice Minimal local implementations of the Reactive Network Omni patterns,
/// written from the official documentation (https://dev.reactive.network).
/// The system contract and callback proxies implement `IPayable`:
/// they can call `pay(uint256)` on a contract to collect fees, and expose
/// `debt(address)` / `reserves(address)` / `depositTo(address)`.

interface IPayableLike {
    function debt(address contract_) external view returns (uint256);
    function reserves(address contract_) external view returns (uint256);
    function depositTo(address contract_) external payable;
}

interface ISystemContractLike is IPayableLike {
    enum CallbackVersion { V_1_0 }

    struct CallbackConfiguration_V_1_0 {
        uint256 chainId;
        address recipient;
        uint64 gasLimit;
        bytes payload;
    }

    function subscribe(
        uint256 chainId_,
        address contract_,
        uint256 topic0_,
        uint256 topic1_,
        uint256 topic2_,
        uint256 topic3_
    ) external;

    function unsubscribe(
        uint256 chainId_,
        address contract_,
        uint256 topic0_,
        uint256 topic1_,
        uint256 topic2_,
        uint256 topic3_
    ) external;

    function requestCallbackV_1_0(CallbackConfiguration_V_1_0 memory config_) external;
}

/// @notice Standard representation of a log record delivered to `react()`.
struct LogRecord {
    uint256 chainId;
    address contractAddress;
    uint256 topic0;
    uint256 topic1;
    uint256 topic2;
    uint256 topic3;
    bytes data;
    uint256 blockNumber;
    uint256 opCode;
    uint256 blockHash;
    uint256 txHash;
    uint256 logIndex;
}

/// @notice Payment plumbing shared by reactive contracts and callback contracts.
/// Mirrors the documented behaviour of the official AbstractPayer base:
/// the service provider (system contract or callback proxy) may call
/// `pay(uint256)` to collect what the contract owes, straight from its balance.
abstract contract PayerBase {
    error NotAuthorized(address sender_, address provider_);
    error InsufficientFunds(uint256 required_, uint256 available_);
    error TransferFailed();

    /// @notice The only contract allowed to bill this contract.
    IPayableLike public immutable _SERVICE_PROVIDER;

    constructor(address serviceProvider_) {
        _SERVICE_PROVIDER = IPayableLike(serviceProvider_);
    }

    receive() external payable virtual {}

    modifier onlyServiceProvider() {
        _onlyServiceProvider();
        _;
    }

    function _onlyServiceProvider() internal view {
        if (msg.sender != address(_SERVICE_PROVIDER)) {
            revert NotAuthorized(msg.sender, address(_SERVICE_PROVIDER));
        }
    }

    /// @notice Called by the service provider to collect fees. Do not override.
    function pay(uint256 amount_) external onlyServiceProvider {
        _pay(payable(msg.sender), amount_);
    }

    /// @notice Settles any outstanding debt from this contract's own balance.
    function _coverDebt() internal {
        uint256 amount = _SERVICE_PROVIDER.debt(address(this));
        _pay(payable(address(_SERVICE_PROVIDER)), amount);
    }

    function _pay(address payable recipient_, uint256 amount_) internal {
        if (address(this).balance < amount_) {
            revert InsufficientFunds(amount_, address(this).balance);
        }
        if (amount_ > 0) {
            (bool success, ) = recipient_.call{value: amount_}(new bytes(0));
            if (!success) {
                revert TransferFailed();
            }
        }
    }
}

/// @notice Base for reactive contracts on Reactive Network (Omni pattern).
abstract contract ReactiveBase is PayerBase {
    /// @notice The Reactive system contract (same address on mainnet and Lasna).
    ISystemContractLike internal constant SYSTEM =
        ISystemContractLike(0x8888888888888888888888888888888888888888);

    /// @notice Wildcard topic value for event subscriptions.
    uint256 internal constant REACTIVE_IGNORE =
        0xa65f96fc951c35ead38878e0f0b7a3c744a6f5ccc1476b313353ce31712313ad;

    constructor() PayerBase(address(SYSTEM)) {}

    modifier onlySystem() {
        _onlyServiceProvider();
        _;
    }

    /// @notice Entry point invoked by the system contract for matching logs.
    function react(LogRecord memory log_) external virtual;
}

/// @notice Base for contracts that receive Reactive callbacks on a destination chain.
abstract contract CallbackBase is PayerBase {
    error CallbackNotAuthorized(address sender_, address expectedSender_);

    /// @notice The reactive contract allowed to trigger this contract's callbacks.
    address public immutable _CALLBACK_SENDER;

    constructor(address callbackProxy_, address callbackSender_)
        PayerBase(callbackProxy_)
    {
        _CALLBACK_SENDER = callbackSender_;
    }

    modifier onlyCallbackSender(address callbackSender_) {
        if (callbackSender_ != _CALLBACK_SENDER) {
            revert CallbackNotAuthorized(callbackSender_, _CALLBACK_SENDER);
        }
        _;
    }
}
