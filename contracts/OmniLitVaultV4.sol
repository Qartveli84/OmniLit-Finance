// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";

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
