// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./OmniUSD.sol";
import "./OmniPriceOracle.sol";

contract OmniLitVaultV3 is ReentrancyGuard, Pausable, Ownable {
    OmniUSD public immutable oUSD;
    OmniPriceOracle public oracle;

    uint256 public constant SWAP_FEE_BPS = 30;
    uint256 public constant MAX_LTV_BPS = 6500;
    uint256 public constant APY_BPS = 1850;
    uint256 public constant BPS_DENOM = 10000;
    uint256 public constant YEAR_SECONDS = 365 days;

    uint256 public totalPoolZkl;
    uint256 public totalLpShares;
    uint256 public totalBridgedZkLink;

    struct UserVault {
        uint256 lpShares;
        uint256 stakedZkl;
        uint256 accruedYieldUsd;
        uint256 lastYieldUpdate;
        uint256 borrowedUsd;
    }

    struct Proposal {
        uint256 id;
        string title;
        uint256 yesVotes;
        uint256 noVotes;
        uint256 deadline;
        address proposer;
    }

    mapping(address => UserVault) public vaults;
    Proposal[] public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    event Swapped(address indexed user, uint256 zklIn, uint256 oUsdOut);
    event LiquidityAdded(address indexed user, uint256 zklAmount, uint256 shares);
    event LiquidityRemoved(address indexed user, uint256 shares, uint256 zklOut);
    event Staked(address indexed user, uint256 amount);
    event YieldClaimed(address indexed user, uint256 oUsdAmount);
    event Borrowed(address indexed user, uint256 oUsdAmount);
    event Repaid(address indexed user, uint256 oUsdAmount);

    constructor(address _oUsd, address _oracle) Ownable(msg.sender) {
        require(_oUsd != address(0) && _oracle != address(0), "Zero address");
        oUSD = OmniUSD(_oUsd);
        oracle = OmniPriceOracle(_oracle);

        proposals.push(Proposal({
            id: 0,
            title: "Raise Max LTV from 65% to 70% on zkLTC Vault",
            yesVotes: 1 ether,
            noVotes: 0,
            deadline: block.timestamp + 30 days,
            proposer: msg.sender
        }));
    }

    function pause() external onlyOwner { _pause(); }
    function unpause() external onlyOwner { _unpause(); }
    function setOracle(address _newOracle) external onlyOwner {
        require(_newOracle != address(0), "Zero address");
        oracle = OmniPriceOracle(_newOracle);
    }

    function _zklToUsd(uint256 zklWei) internal view returns (uint256) {
        uint256 price8 = oracle.getLatestPrice();
        return (zklWei * price8) / 1e8;
    }

    function _syncYield(address user) internal {
        UserVault storage v = vaults[user];
        if (v.stakedZkl > 0 && v.lastYieldUpdate > 0) {
            uint256 elapsed = block.timestamp - v.lastYieldUpdate;
            if (elapsed > 0) {
                uint256 stakedUsdValue = _zklToUsd(v.stakedZkl);
                uint256 reward = (stakedUsdValue * APY_BPS * elapsed) / (BPS_DENOM * YEAR_SECONDS);
                v.accruedYieldUsd += reward;
            }
        }
        v.lastYieldUpdate = block.timestamp;
    }

    function swapZklForUsd(uint256 minOutUsd) external payable nonReentrant whenNotPaused {
        require(msg.value > 0, "Zero zkLTC");
        uint256 grossUsd = _zklToUsd(msg.value);
        uint256 netUsd = (grossUsd * (BPS_DENOM - SWAP_FEE_BPS)) / BPS_DENOM;
        require(netUsd >= minOutUsd, "Slippage limit exceeded");

        totalPoolZkl += msg.value;
        oUSD.mint(msg.sender, netUsd);
        emit Swapped(msg.sender, msg.value, netUsd);
    }

    function addLiquidity() external payable nonReentrant whenNotPaused {
        require(msg.value > 0, "Zero zkLTC");
        uint256 shares = (totalLpShares == 0 || totalPoolZkl == 0)
            ? msg.value
            : (msg.value * totalLpShares) / totalPoolZkl;

        totalPoolZkl += msg.value;
        totalLpShares += shares;
        vaults[msg.sender].lpShares += shares;
        emit LiquidityAdded(msg.sender, msg.value, shares);
    }

    function removeLiquidity(uint256 lpAmount) external nonReentrant whenNotPaused {
        UserVault storage v = vaults[msg.sender];
        require(lpAmount > 0 && v.lpShares >= lpAmount, "Insufficient LP shares");
        uint256 zklOut = (lpAmount * totalPoolZkl) / totalLpShares;
        require(address(this).balance >= zklOut, "Insufficient contract liquidity");

        v.lpShares -= lpAmount;
        totalLpShares -= lpAmount;
        totalPoolZkl -= zklOut;

        (bool ok, ) = payable(msg.sender).call{value: zklOut}("");
        require(ok, "zkLTC transfer failed");
        emit LiquidityRemoved(msg.sender, lpAmount, zklOut);
    }

    function stakeZkl() external payable nonReentrant whenNotPaused {
        require(msg.value > 0, "Zero zkLTC");
        _syncYield(msg.sender);
        vaults[msg.sender].stakedZkl += msg.value;
        emit Staked(msg.sender, msg.value);
    }

    function claimYield() external nonReentrant whenNotPaused {
        _syncYield(msg.sender);
        uint256 reward = vaults[msg.sender].accruedYieldUsd;
        require(reward > 0, "No yield to claim");
        vaults[msg.sender].accruedYieldUsd = 0;

        oUSD.mint(msg.sender, reward);
        emit YieldClaimed(msg.sender, reward);
    }

    function borrowUsd(uint256 oUsdAmount) external nonReentrant whenNotPaused {
        require(oUsdAmount > 0, "Zero amount");
        _syncYield(msg.sender);
        UserVault storage v = vaults[msg.sender];
        uint256 maxBorrow = (_zklToUsd(v.stakedZkl) * MAX_LTV_BPS) / BPS_DENOM;
        require(v.borrowedUsd + oUsdAmount <= maxBorrow, "Exceeds 65% LTV limit");

        v.borrowedUsd += oUsdAmount;
        oUSD.mint(msg.sender, oUsdAmount);
        emit Borrowed(msg.sender, oUsdAmount);
    }

    function repayUsd(uint256 oUsdAmount) external nonReentrant whenNotPaused {
        UserVault storage v = vaults[msg.sender];
        require(oUsdAmount > 0 && v.borrowedUsd >= oUsdAmount, "Invalid repay amount");
        require(oUSD.balanceOf(msg.sender) >= oUsdAmount, "Insufficient oUSD wallet balance");

        v.borrowedUsd -= oUsdAmount;
        oUSD.burnFromVault(msg.sender, oUsdAmount);
        emit Repaid(msg.sender, oUsdAmount);
    }

    function createProposal(string calldata title, uint256 durationSeconds) external whenNotPaused returns (uint256) {
        require(bytes(title).length > 0, "Empty title");
        require(durationSeconds >= 1 hours && durationSeconds <= 30 days, "Invalid duration");
        uint256 pid = proposals.length;
        proposals.push(Proposal(pid, title, 0, 0, block.timestamp + durationSeconds, msg.sender));
        return pid;
    }

    function vote(uint256 proposalId, bool support) external whenNotPaused {
        require(proposalId < proposals.length, "Invalid proposal");
        Proposal storage p = proposals[proposalId];
        require(block.timestamp <= p.deadline, "Voting ended");
        require(!hasVoted[proposalId][msg.sender], "Already voted");

        uint256 weight = vaults[msg.sender].stakedZkl + oUSD.balanceOf(msg.sender);
        require(weight > 0, "Stake zkLTC or hold oUSD to vote");

        hasVoted[proposalId][msg.sender] = true;
        if (support) p.yesVotes += weight;
        else p.noVotes += weight;
    }

    function relayFromZkLink(string calldata sourceChain, bytes32 txRef) external payable nonReentrant whenNotPaused {
        require(msg.value > 0 && bytes(sourceChain).length > 0 && txRef != bytes32(0), "Invalid relay");
        totalBridgedZkLink += msg.value;
        totalPoolZkl += msg.value;
    }

    function proposalCount() external view returns (uint256) { return proposals.length; }

    function getProposal(uint256 id) external view returns (uint256, string memory, uint256, uint256, uint256, address) {
        Proposal memory p = proposals[id];
        return (p.id, p.title, p.yesVotes, p.noVotes, p.deadline, p.proposer);
    }

    function getVaultState(address user) external view returns (
        uint256 walletOusdBalance,
        uint256 lpShares,
        uint256 stakedZkl,
        uint256 liveYield,
        uint256 borrowedUsd,
        uint256 maxBorrowUsd,
        uint256 currentOraclePrice
    ) {
        UserVault memory v = vaults[user];
        uint256 pending = v.accruedYieldUsd;
        if (v.stakedZkl > 0 && v.lastYieldUpdate > 0) {
            uint256 elapsed = block.timestamp - v.lastYieldUpdate;
            pending += (_zklToUsd(v.stakedZkl) * APY_BPS * elapsed) / (BPS_DENOM * YEAR_SECONDS);
        }
        uint256 maxB = (_zklToUsd(v.stakedZkl) * MAX_LTV_BPS) / BPS_DENOM;
        return (
            oUSD.balanceOf(user),
            v.lpShares,
            v.stakedZkl,
            pending,
            v.borrowedUsd,
            maxB,
            oracle.getLatestPrice()
        );
    }

    receive() external payable { totalPoolZkl += msg.value; }
}
