// Sources flattened with hardhat v2.30.0 https://hardhat.org

// SPDX-License-Identifier: MIT

// File @openzeppelin/contracts/utils/Context.sol@v5.6.1

// Original license: SPDX_License_Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.1) (utils/Context.sol)

pragma solidity ^0.8.20;

/**
 * @dev Provides information about the current execution context, including the
 * sender of the transaction and its data. While these are generally available
 * via msg.sender and msg.data, they should not be accessed in such a direct
 * manner, since when dealing with meta-transactions the account sending and
 * paying for execution may not be the actual sender (as far as an application
 * is concerned).
 *
 * This contract is only required for intermediate, library-like contracts.
 */
abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return msg.sender;
    }

    function _msgData() internal view virtual returns (bytes calldata) {
        return msg.data;
    }

    function _contextSuffixLength() internal view virtual returns (uint256) {
        return 0;
    }
}


// File @openzeppelin/contracts/access/Ownable.sol@v5.6.1

// Original license: SPDX_License_Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (access/Ownable.sol)

pragma solidity ^0.8.20;

/**
 * @dev Contract module which provides a basic access control mechanism, where
 * there is an account (an owner) that can be granted exclusive access to
 * specific functions.
 *
 * The initial owner is set to the address provided by the deployer. This can
 * later be changed with {transferOwnership}.
 *
 * This module is used through inheritance. It will make available the modifier
 * `onlyOwner`, which can be applied to your functions to restrict their use to
 * the owner.
 */
abstract contract Ownable is Context {
    address private _owner;

    /**
     * @dev The caller account is not authorized to perform an operation.
     */
    error OwnableUnauthorizedAccount(address account);

    /**
     * @dev The owner is not a valid owner account. (eg. `address(0)`)
     */
    error OwnableInvalidOwner(address owner);

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    /**
     * @dev Initializes the contract setting the address provided by the deployer as the initial owner.
     */
    constructor(address initialOwner) {
        if (initialOwner == address(0)) {
            revert OwnableInvalidOwner(address(0));
        }
        _transferOwnership(initialOwner);
    }

    /**
     * @dev Throws if called by any account other than the owner.
     */
    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    /**
     * @dev Returns the address of the current owner.
     */
    function owner() public view virtual returns (address) {
        return _owner;
    }

    /**
     * @dev Throws if the sender is not the owner.
     */
    function _checkOwner() internal view virtual {
        if (owner() != _msgSender()) {
            revert OwnableUnauthorizedAccount(_msgSender());
        }
    }

    /**
     * @dev Leaves the contract without owner. It will not be possible to call
     * `onlyOwner` functions. Can only be called by the current owner.
     *
     * NOTE: Renouncing ownership will leave the contract without an owner,
     * thereby disabling any functionality that is only available to the owner.
     */
    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    /**
     * @dev Transfers ownership of the contract to a new account (`newOwner`).
     * Can only be called by the current owner.
     */
    function transferOwnership(address newOwner) public virtual onlyOwner {
        if (newOwner == address(0)) {
            revert OwnableInvalidOwner(address(0));
        }
        _transferOwnership(newOwner);
    }

    /**
     * @dev Transfers ownership of the contract to a new account (`newOwner`).
     * Internal function without access restriction.
     */
    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}


// File @openzeppelin/contracts/utils/Pausable.sol@v5.6.1

// Original license: SPDX_License_Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (utils/Pausable.sol)

pragma solidity ^0.8.20;

/**
 * @dev Contract module which allows children to implement an emergency stop
 * mechanism that can be triggered by an authorized account.
 *
 * This module is used through inheritance. It will make available the
 * modifiers `whenNotPaused` and `whenPaused`, which can be applied to
 * the functions of your contract. Note that they will not be pausable by
 * simply including this module, only once the modifiers are put in place.
 */
abstract contract Pausable is Context {
    bool private _paused;

    /**
     * @dev Emitted when the pause is triggered by `account`.
     */
    event Paused(address account);

    /**
     * @dev Emitted when the pause is lifted by `account`.
     */
    event Unpaused(address account);

    /**
     * @dev The operation failed because the contract is paused.
     */
    error EnforcedPause();

    /**
     * @dev The operation failed because the contract is not paused.
     */
    error ExpectedPause();

    /**
     * @dev Modifier to make a function callable only when the contract is not paused.
     *
     * Requirements:
     *
     * - The contract must not be paused.
     */
    modifier whenNotPaused() {
        _requireNotPaused();
        _;
    }

    /**
     * @dev Modifier to make a function callable only when the contract is paused.
     *
     * Requirements:
     *
     * - The contract must be paused.
     */
    modifier whenPaused() {
        _requirePaused();
        _;
    }

    /**
     * @dev Returns true if the contract is paused, and false otherwise.
     */
    function paused() public view virtual returns (bool) {
        return _paused;
    }

    /**
     * @dev Throws if the contract is paused.
     */
    function _requireNotPaused() internal view virtual {
        if (paused()) {
            revert EnforcedPause();
        }
    }

    /**
     * @dev Throws if the contract is not paused.
     */
    function _requirePaused() internal view virtual {
        if (!paused()) {
            revert ExpectedPause();
        }
    }

    /**
     * @dev Triggers stopped state.
     *
     * Requirements:
     *
     * - The contract must not be paused.
     */
    function _pause() internal virtual whenNotPaused {
        _paused = true;
        emit Paused(_msgSender());
    }

    /**
     * @dev Returns to normal state.
     *
     * Requirements:
     *
     * - The contract must be paused.
     */
    function _unpause() internal virtual whenPaused {
        _paused = false;
        emit Unpaused(_msgSender());
    }
}


// File @openzeppelin/contracts/utils/StorageSlot.sol@v5.6.1

// Original license: SPDX_License_Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/StorageSlot.sol)
// This file was procedurally generated from scripts/generate/templates/StorageSlot.js.

pragma solidity ^0.8.20;

/**
 * @dev Library for reading and writing primitive types to specific storage slots.
 *
 * Storage slots are often used to avoid storage conflict when dealing with upgradeable contracts.
 * This library helps with reading and writing to such slots without the need for inline assembly.
 *
 * The functions in this library return Slot structs that contain a `value` member that can be used to read or write.
 *
 * Example usage to set ERC-1967 implementation slot:
 * ```solidity
 * contract ERC1967 {
 *     // Define the slot. Alternatively, use the SlotDerivation library to derive the slot.
 *     bytes32 internal constant _IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
 *
 *     function _getImplementation() internal view returns (address) {
 *         return StorageSlot.getAddressSlot(_IMPLEMENTATION_SLOT).value;
 *     }
 *
 *     function _setImplementation(address newImplementation) internal {
 *         require(newImplementation.code.length > 0);
 *         StorageSlot.getAddressSlot(_IMPLEMENTATION_SLOT).value = newImplementation;
 *     }
 * }
 * ```
 *
 * TIP: Consider using this library along with {SlotDerivation}.
 */
library StorageSlot {
    struct AddressSlot {
        address value;
    }

    struct BooleanSlot {
        bool value;
    }

    struct Bytes32Slot {
        bytes32 value;
    }

    struct Uint256Slot {
        uint256 value;
    }

    struct Int256Slot {
        int256 value;
    }

    struct StringSlot {
        string value;
    }

    struct BytesSlot {
        bytes value;
    }

    /**
     * @dev Returns an `AddressSlot` with member `value` located at `slot`.
     */
    function getAddressSlot(bytes32 slot) internal pure returns (AddressSlot storage r) {
        assembly ("memory-safe") {
            r.slot := slot
        }
    }

    /**
     * @dev Returns a `BooleanSlot` with member `value` located at `slot`.
     */
    function getBooleanSlot(bytes32 slot) internal pure returns (BooleanSlot storage r) {
        assembly ("memory-safe") {
            r.slot := slot
        }
    }

    /**
     * @dev Returns a `Bytes32Slot` with member `value` located at `slot`.
     */
    function getBytes32Slot(bytes32 slot) internal pure returns (Bytes32Slot storage r) {
        assembly ("memory-safe") {
            r.slot := slot
        }
    }

    /**
     * @dev Returns a `Uint256Slot` with member `value` located at `slot`.
     */
    function getUint256Slot(bytes32 slot) internal pure returns (Uint256Slot storage r) {
        assembly ("memory-safe") {
            r.slot := slot
        }
    }

    /**
     * @dev Returns a `Int256Slot` with member `value` located at `slot`.
     */
    function getInt256Slot(bytes32 slot) internal pure returns (Int256Slot storage r) {
        assembly ("memory-safe") {
            r.slot := slot
        }
    }

    /**
     * @dev Returns a `StringSlot` with member `value` located at `slot`.
     */
    function getStringSlot(bytes32 slot) internal pure returns (StringSlot storage r) {
        assembly ("memory-safe") {
            r.slot := slot
        }
    }

    /**
     * @dev Returns an `StringSlot` representation of the string storage pointer `store`.
     */
    function getStringSlot(string storage store) internal pure returns (StringSlot storage r) {
        assembly ("memory-safe") {
            r.slot := store.slot
        }
    }

    /**
     * @dev Returns a `BytesSlot` with member `value` located at `slot`.
     */
    function getBytesSlot(bytes32 slot) internal pure returns (BytesSlot storage r) {
        assembly ("memory-safe") {
            r.slot := slot
        }
    }

    /**
     * @dev Returns an `BytesSlot` representation of the bytes storage pointer `store`.
     */
    function getBytesSlot(bytes storage store) internal pure returns (BytesSlot storage r) {
        assembly ("memory-safe") {
            r.slot := store.slot
        }
    }
}


// File @openzeppelin/contracts/utils/ReentrancyGuard.sol@v5.6.1

// Original license: SPDX_License_Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/ReentrancyGuard.sol)

pragma solidity ^0.8.20;

/**
 * @dev Contract module that helps prevent reentrant calls to a function.
 *
 * Inheriting from `ReentrancyGuard` will make the {nonReentrant} modifier
 * available, which can be applied to functions to make sure there are no nested
 * (reentrant) calls to them.
 *
 * Note that because there is a single `nonReentrant` guard, functions marked as
 * `nonReentrant` may not call one another. This can be worked around by making
 * those functions `private`, and then adding `external` `nonReentrant` entry
 * points to them.
 *
 * TIP: If EIP-1153 (transient storage) is available on the chain you're deploying at,
 * consider using {ReentrancyGuardTransient} instead.
 *
 * TIP: If you would like to learn more about reentrancy and alternative ways
 * to protect against it, check out our blog post
 * https://blog.openzeppelin.com/reentrancy-after-istanbul/[Reentrancy After Istanbul].
 *
 * IMPORTANT: Deprecated. This storage-based reentrancy guard will be removed and replaced
 * by the {ReentrancyGuardTransient} variant in v6.0.
 *
 * @custom:stateless
 */
abstract contract ReentrancyGuard {
    using StorageSlot for bytes32;

    // keccak256(abi.encode(uint256(keccak256("openzeppelin.storage.ReentrancyGuard")) - 1)) & ~bytes32(uint256(0xff))
    bytes32 private constant REENTRANCY_GUARD_STORAGE =
        0x9b779b17422d0df92223018b32b4d1fa46e071723d6817e2486d003becc55f00;

    // Booleans are more expensive than uint256 or any type that takes up a full
    // word because each write operation emits an extra SLOAD to first read the
    // slot's contents, replace the bits taken up by the boolean, and then write
    // back. This is the compiler's defense against contract upgrades and
    // pointer aliasing, and it cannot be disabled.

    // The values being non-zero value makes deployment a bit more expensive,
    // but in exchange the refund on every call to nonReentrant will be lower in
    // amount. Since refunds are capped to a percentage of the total
    // transaction's gas, it is best to keep them low in cases like this one, to
    // increase the likelihood of the full refund coming into effect.
    uint256 private constant NOT_ENTERED = 1;
    uint256 private constant ENTERED = 2;

    /**
     * @dev Unauthorized reentrant call.
     */
    error ReentrancyGuardReentrantCall();

    constructor() {
        _reentrancyGuardStorageSlot().getUint256Slot().value = NOT_ENTERED;
    }

    /**
     * @dev Prevents a contract from calling itself, directly or indirectly.
     * Calling a `nonReentrant` function from another `nonReentrant`
     * function is not supported. It is possible to prevent this from happening
     * by making the `nonReentrant` function external, and making it call a
     * `private` function that does the actual work.
     */
    modifier nonReentrant() {
        _nonReentrantBefore();
        _;
        _nonReentrantAfter();
    }

    /**
     * @dev A `view` only version of {nonReentrant}. Use to block view functions
     * from being called, preventing reading from inconsistent contract state.
     *
     * CAUTION: This is a "view" modifier and does not change the reentrancy
     * status. Use it only on view functions. For payable or non-payable functions,
     * use the standard {nonReentrant} modifier instead.
     */
    modifier nonReentrantView() {
        _nonReentrantBeforeView();
        _;
    }

    function _nonReentrantBeforeView() private view {
        if (_reentrancyGuardEntered()) {
            revert ReentrancyGuardReentrantCall();
        }
    }

    function _nonReentrantBefore() private {
        // On the first call to nonReentrant, _status will be NOT_ENTERED
        _nonReentrantBeforeView();

        // Any calls to nonReentrant after this point will fail
        _reentrancyGuardStorageSlot().getUint256Slot().value = ENTERED;
    }

    function _nonReentrantAfter() private {
        // By storing the original value once again, a refund is triggered (see
        // https://eips.ethereum.org/EIPS/eip-2200)
        _reentrancyGuardStorageSlot().getUint256Slot().value = NOT_ENTERED;
    }

    /**
     * @dev Returns true if the reentrancy guard is currently set to "entered", which indicates there is a
     * `nonReentrant` function in the call stack.
     */
    function _reentrancyGuardEntered() internal view returns (bool) {
        return _reentrancyGuardStorageSlot().getUint256Slot().value == ENTERED;
    }

    function _reentrancyGuardStorageSlot() internal pure virtual returns (bytes32) {
        return REENTRANCY_GUARD_STORAGE;
    }
}


// File contracts/OmniLitVaultV4.sol

// Original license: SPDX_License_Identifier: MIT
pragma solidity ^0.8.20;



interface IOmniUSD {
    function mint(address to, uint256 amount) external;
    function burnFrom(address account, uint256 amount) external;
    function burn(uint256 amount) external;
}

interface IOmniPriceOracle {
    function getPrice() external view returns (uint256 price, uint256 updatedAt);
}

contract OmniLitVaultV4 is Ownable, ReentrancyGuard, Pausable {
    IOmniUSD public immutable oUSD;
    IOmniPriceOracle public priceOracle;

    uint256 public constant BPS_DENOM = 10_000;
    uint256 public constant SWAP_FEE_BPS = 30;       // 0.30%
    uint256 public constant STAKING_APY_BPS = 1850;  // 18.50%
    uint256 public constant MAX_LTV_BPS = 6500;      // 65.00%
    uint256 public constant SECONDS_PER_YEAR = 365 days;
    uint256 public constant MIN_PROPOSAL_STAKE = 0.01 ether;

    uint256 public totalPoolZkl;
    uint256 public totalLpShares;
    uint256 public swapReserveZkl;
    uint256 public totalStakedZkl;
    uint256 public totalBorrowedUsd;
    uint256 public totalBridgedZkLink;

    struct UserVault {
        uint256 lpShares;
        uint256 stakedZkl;
        uint256 borrowedUsd;
        uint256 accruedYieldUsd;
        uint256 lastYieldTimestamp;
    }

    struct Proposal {
        string title;
        uint256 yesVotes;
        uint256 noVotes;
        uint256 createdAt;
        bool exists;
    }

    mapping(address => UserVault) public vaults;
    Proposal[] public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    event SwappedZklForUsd(address indexed user, uint256 zklIn, uint256 usdOut, uint256 feeZkl);
    event RedeemedUsdForZkl(address indexed user, uint256 usdIn, uint256 zklOut);
    event LiquidityAdded(address indexed user, uint256 zklAmount, uint256 sharesMinted);
    event LiquidityRemoved(address indexed user, uint256 sharesBurned, uint256 zklReturned);
    event Staked(address indexed user, uint256 amount);
    event Unstaked(address indexed user, uint256 amount);
    event YieldClaimed(address indexed user, uint256 usdAmount);
    event Borrowed(address indexed user, uint256 usdAmount);
    event Repaid(address indexed user, uint256 usdAmount);
    event ProposalCreated(uint256 indexed proposalId, address indexed creator, string title);
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 weight);
    event RelayRecorded(address indexed sender, string sourceChain, string txRef, uint256 amount);
    event OracleUpdated(address indexed newOracle);

    constructor(address _oUsd, address _oracle) Ownable(msg.sender) {
        require(_oUsd != address(0) && _oracle != address(0), "Zero address");
        oUSD = IOmniUSD(_oUsd);
        priceOracle = IOmniPriceOracle(_oracle);

        proposals.push(Proposal({
            title: "Keep Max LTV at 65% and prioritize V4 liquidity incentives",
            yesVotes: 0,
            noVotes: 0,
            createdAt: block.timestamp,
            exists: true
        }));
    }

    function _getOraclePrice() internal view returns (uint256) {
        (uint256 price, ) = priceOracle.getPrice();
        require(price > 0, "Invalid oracle price");
        return price;
    }

    function _zklToUsd(uint256 zklAmount) internal view returns (uint256) {
        uint256 price = _getOraclePrice(); // 8 decimals
        return (zklAmount * price) / 1e8;
    }

    function _usdToZkl(uint256 usdAmount) internal view returns (uint256) {
        uint256 price = _getOraclePrice(); // 8 decimals
        return (usdAmount * 1e8) / price;
    }

    function _pendingYield(address user) internal view returns (uint256) {
        UserVault storage v = vaults[user];
        if (v.stakedZkl == 0 || v.lastYieldTimestamp == 0 || block.timestamp <= v.lastYieldTimestamp) {
            return 0;
        }
        uint256 elapsed = block.timestamp - v.lastYieldTimestamp;
        uint256 stakedUsd = _zklToUsd(v.stakedZkl);
        return (stakedUsd * STAKING_APY_BPS * elapsed) / (BPS_DENOM * SECONDS_PER_YEAR);
    }

    function _syncYield(address user) internal {
        UserVault storage v = vaults[user];
        if (v.stakedZkl > 0 && v.lastYieldTimestamp > 0) {
            v.accruedYieldUsd += _pendingYield(user);
        }
        v.lastYieldTimestamp = block.timestamp;
    }

    // 1. Instant Swap: zkLTC -> oUSD (backed by swapReserveZkl)
    function swapZklForUsd(uint256 minOutUsd) external payable nonReentrant whenNotPaused {
        require(msg.value > 0, "Zero zkLTC");
        uint256 feeZkl = (msg.value * SWAP_FEE_BPS) / BPS_DENOM;
        uint256 netZkl = msg.value - feeZkl;
        uint256 usdOut = _zklToUsd(netZkl);
        require(usdOut > 0 && usdOut >= minOutUsd, "Slippage exceeded");

        swapReserveZkl += msg.value;
        oUSD.mint(msg.sender, usdOut);

        emit SwappedZklForUsd(msg.sender, msg.value, usdOut, feeZkl);
    }

    // Redeem oUSD back to native zkLTC from swapReserveZkl
    function redeemUsd(uint256 usdAmount, uint256 minOutZkl) external nonReentrant {
        require(usdAmount > 0, "Zero oUSD");
        uint256 grossZkl = _usdToZkl(usdAmount);
        uint256 feeZkl = (grossZkl * SWAP_FEE_BPS) / BPS_DENOM;
        uint256 zklOut = grossZkl - feeZkl;
        require(zklOut > 0 && zklOut >= minOutZkl, "Slippage exceeded");
        require(swapReserveZkl >= zklOut, "Insufficient swap reserve");

        swapReserveZkl -= zklOut;
        oUSD.burnFrom(msg.sender, usdAmount);

        (bool ok, ) = payable(msg.sender).call{value: zklOut}("");
        require(ok, "Transfer failed");

        emit RedeemedUsdForZkl(msg.sender, usdAmount, zklOut);
    }

    // 2. Liquidity Pool
    function addLiquidity() external payable nonReentrant whenNotPaused {
        require(msg.value > 0, "Zero liquidity");
        uint256 shares;
        if (totalLpShares == 0 || totalPoolZkl == 0) {
            shares = msg.value;
        } else {
            shares = (msg.value * totalLpShares) / totalPoolZkl;
        }
        require(shares > 0, "Zero shares");

        totalPoolZkl += msg.value;
        totalLpShares += shares;
        vaults[msg.sender].lpShares += shares;

        emit LiquidityAdded(msg.sender, msg.value, shares);
    }

    // Withdraw always allowed even when paused
    function removeLiquidity(uint256 lpAmount) external nonReentrant {
        UserVault storage v = vaults[msg.sender];
        require(lpAmount > 0 && v.lpShares >= lpAmount, "Insufficient LP shares");

        uint256 zklOut = (lpAmount * totalPoolZkl) / totalLpShares;
        require(zklOut > 0, "Zero output");

        v.lpShares -= lpAmount;
        totalLpShares -= lpAmount;
        totalPoolZkl -= zklOut;

        (bool ok, ) = payable(msg.sender).call{value: zklOut}("");
        require(ok, "Transfer failed");

        emit LiquidityRemoved(msg.sender, lpAmount, zklOut);
    }

    // 3. Yield Staking & Unstaking
    function stakeZkl() external payable nonReentrant whenNotPaused {
        require(msg.value > 0, "Zero stake");
        _syncYield(msg.sender);

        vaults[msg.sender].stakedZkl += msg.value;
        totalStakedZkl += msg.value;

        emit Staked(msg.sender, msg.value);
    }

    // Unstake always allowed even when paused, subject to LTV health
    function unstakeZkl(uint256 amount) external nonReentrant {
        UserVault storage v = vaults[msg.sender];
        require(amount > 0 && v.stakedZkl >= amount, "Insufficient stake");
        _syncYield(msg.sender);

        uint256 remaining = v.stakedZkl - amount;
        if (v.borrowedUsd > 0) {
            uint256 maxAllowedDebt = (_zklToUsd(remaining) * MAX_LTV_BPS) / BPS_DENOM;
            require(v.borrowedUsd <= maxAllowedDebt, "Debt exceeds LTV");
        }

        v.stakedZkl = remaining;
        totalStakedZkl -= amount;

        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "Transfer failed");

        emit Unstaked(msg.sender, amount);
    }

    function claimYield() external nonReentrant whenNotPaused {
        _syncYield(msg.sender);
        UserVault storage v = vaults[msg.sender];
        uint256 payout = v.accruedYieldUsd;
        require(payout > 0, "No yield to claim");

        v.accruedYieldUsd = 0;
        oUSD.mint(msg.sender, payout);

        emit YieldClaimed(msg.sender, payout);
    }

    // 4. Collateral Borrow & Repay
    function borrowUsd(uint256 usdAmount) external nonReentrant whenNotPaused {
        require(usdAmount > 0, "Zero borrow");
        UserVault storage v = vaults[msg.sender];
        require(v.stakedZkl > 0, "No collateral staked");

        uint256 maxBorrow = (_zklToUsd(v.stakedZkl) * MAX_LTV_BPS) / BPS_DENOM;
        require(v.borrowedUsd + usdAmount <= maxBorrow, "Exceeds 65% Max LTV");

        v.borrowedUsd += usdAmount;
        totalBorrowedUsd += usdAmount;
        oUSD.mint(msg.sender, usdAmount);

        emit Borrowed(msg.sender, usdAmount);
    }

    function repayUsd(uint256 usdAmount) external nonReentrant {
        UserVault storage v = vaults[msg.sender];
        require(usdAmount > 0 && v.borrowedUsd >= usdAmount, "Invalid repay amount");

        v.borrowedUsd -= usdAmount;
        totalBorrowedUsd -= usdAmount;
        oUSD.burnFrom(msg.sender, usdAmount);

        emit Repaid(msg.sender, usdAmount);
    }

    // 5. Governance (stakedZkl weight only, spam-guarded)
    function createProposal(string calldata title) external whenNotPaused returns (uint256) {
        require(bytes(title).length >= 5 && bytes(title).length <= 160, "Invalid title length");
        require(vaults[msg.sender].stakedZkl >= MIN_PROPOSAL_STAKE, "Stake at least 0.01 zkLTC");

        uint256 id = proposals.length;
        proposals.push(Proposal({
            title: title,
            yesVotes: 0,
            noVotes: 0,
            createdAt: block.timestamp,
            exists: true
        }));

        emit ProposalCreated(id, msg.sender, title);
        return id;
    }

    function vote(uint256 proposalId, bool support) external whenNotPaused {
        require(proposalId < proposals.length && proposals[proposalId].exists, "Invalid proposal");
        require(!hasVoted[proposalId][msg.sender], "Already voted");

        uint256 weight = vaults[msg.sender].stakedZkl;
        require(weight > 0, "Stake zkLTC to vote");

        hasVoted[proposalId][msg.sender] = true;
        if (support) {
            proposals[proposalId].yesVotes += weight;
        } else {
            proposals[proposalId].noVotes += weight;
        }

        emit Voted(proposalId, msg.sender, support, weight);
    }

    function proposalCount() external view returns (uint256) {
        return proposals.length;
    }

    // 6. zkLink Relay Reference Deposit
    function relayFromZkLink(string calldata sourceChain, string calldata txRef) external payable nonReentrant whenNotPaused {
        require(msg.value > 0, "Zero relay amount");
        swapReserveZkl += msg.value;
        totalBridgedZkLink += msg.value;

        emit RelayRecorded(msg.sender, sourceChain, txRef, msg.value);
    }

    // Safe View State (never reverts if oracle becomes stale)
    function getVaultState(address user)
        external
        view
        returns (
            uint256 lpShares,
            uint256 stakedZkl,
            uint256 borrowedUsd,
            uint256 liveYieldUsd,
            uint256 maxBorrowUsd,
            uint256 currentOraclePrice,
            bool oracleFresh
        )
    {
        UserVault storage v = vaults[user];
        lpShares = v.lpShares;
        stakedZkl = v.stakedZkl;
        borrowedUsd = v.borrowedUsd;

        try priceOracle.getPrice() returns (uint256 price, uint256) {
            currentOraclePrice = price;
            oracleFresh = price > 0;
            if (price > 0 && v.stakedZkl > 0) {
                uint256 stakedUsd = (v.stakedZkl * price) / 1e8;
                maxBorrowUsd = (stakedUsd * MAX_LTV_BPS) / BPS_DENOM;
                uint256 pending = 0;
                if (v.lastYieldTimestamp > 0 && block.timestamp > v.lastYieldTimestamp) {
                    uint256 elapsed = block.timestamp - v.lastYieldTimestamp;
                    pending = (stakedUsd * STAKING_APY_BPS * elapsed) / (BPS_DENOM * SECONDS_PER_YEAR);
                }
                liveYieldUsd = v.accruedYieldUsd + pending;
            } else {
                liveYieldUsd = v.accruedYieldUsd;
            }
        } catch {
            currentOraclePrice = 0;
            oracleFresh = false;
            liveYieldUsd = v.accruedYieldUsd;
            maxBorrowUsd = 0;
        }
    }

    // Admin Controls
    function setPriceOracle(address _oracle) external onlyOwner {
        require(_oracle != address(0), "Zero address");
        priceOracle = IOmniPriceOracle(_oracle);
        emit OracleUpdated(_oracle);
    }

    function pause() external onlyOwner {
        _pause();
    }

    function unpause() external onlyOwner {
        _unpause();
    }

    receive() external payable {
        swapReserveZkl += msg.value;
    }
}
