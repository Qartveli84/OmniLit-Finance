const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("OmniLitVaultV4", function () {
  let deployer, user1, user2;
  let oUsd, oracle, vault;

  beforeEach(async function () {
    [deployer, user1, user2] = await ethers.getSigners();

    const MockToken = await ethers.getContractFactory("MockERC20Mintable");
    oUsd = await MockToken.deploy("OmniUSD", "oUSD");
    await oUsd.waitForDeployment();

    const MockOracle = await ethers.getContractFactory("MockPriceOracle");
    oracle = await MockOracle.deploy(8500000000n); // $85.00 (8 decimals)
    await oracle.waitForDeployment();

    const VaultV4 = await ethers.getContractFactory("OmniLitVaultV4");
    vault = await VaultV4.deploy(await oUsd.getAddress(), await oracle.getAddress());
    await vault.waitForDeployment();

    await oUsd.setMinter(await vault.getAddress(), true);
  });

  it("swaps zkLTC for real oUSD and redeems back from swapReserveZkl", async function () {
    const vaultAddr = await vault.getAddress();
    const swapIn = ethers.parseEther("1");
    await vault.connect(user1).swapZklForUsd(0, { value: swapIn });

    const oUsdBal = await oUsd.balanceOf(user1.address);
    expect(oUsdBal).to.be.gt(0n);

    await oUsd.connect(user1).approve(vaultAddr, oUsdBal);

    const beforeZkl = await ethers.provider.getBalance(user1.address);
    const tx = await vault.connect(user1).redeemUsd(oUsdBal, 0);
    const receipt = await tx.wait();
    const gasCost = receipt.gasUsed * receipt.gasPrice;
    const afterZkl = await ethers.provider.getBalance(user1.address);

    expect(afterZkl + gasCost - beforeZkl).to.be.gt(0n);
    expect(await oUsd.balanceOf(user1.address)).to.equal(0n);
  });

  it("stakes zkLTC, enforces LTV on unstake, and allows unstake when within LTV", async function () {
    const vaultAddr = await vault.getAddress();
    const stakeAmt = ethers.parseEther("2"); // $170 at $85
    await vault.connect(user1).stakeZkl({ value: stakeAmt });

    // Max borrow at 65% of $170 = $110.50
    const borrowAmt = ethers.parseEther("100");
    await vault.connect(user1).borrowUsd(borrowAmt);

    // Unstaking 1.5 zkLTC leaves 0.5 zkLTC ($42.50 -> max borrow $27.625 < $100) -> should revert
    await expect(vault.connect(user1).unstakeZkl(ethers.parseEther("1.5"))).to.be.revertedWith(
      "Debt exceeds LTV"
    );

    // Approve & repay debt then unstake
    await oUsd.connect(user1).approve(vaultAddr, borrowAmt);
    await vault.connect(user1).repayUsd(borrowAmt);
    await vault.connect(user1).unstakeZkl(ethers.parseEther("1.5"));
    const state = await vault.getVaultState(user1.address);
    expect(state.stakedZkl).to.equal(ethers.parseEther("0.5"));
  });

  it("allows withdrawals (removeLiquidity & unstakeZkl) even when paused", async function () {
    await vault.connect(user1).addLiquidity({ value: ethers.parseEther("1") });
    await vault.connect(user1).stakeZkl({ value: ethers.parseEther("1") });

    await vault.pause();

    await expect(vault.connect(user1).stakeZkl({ value: ethers.parseEther("0.1") })).to.be.reverted;

    await vault.connect(user1).removeLiquidity(ethers.parseEther("1"));
    await vault.connect(user1).unstakeZkl(ethers.parseEther("1"));

    const state = await vault.getVaultState(user1.address);
    expect(state.lpShares).to.equal(0n);
    expect(state.stakedZkl).to.equal(0n);
  });

  it("keeps getVaultState safe if oracle reverts", async function () {
    await vault.connect(user1).stakeZkl({ value: ethers.parseEther("1") });
    await oracle.setShouldRevert(true);

    const state = await vault.getVaultState(user1.address);
    expect(state.stakedZkl).to.equal(ethers.parseEther("1"));
    expect(state.oracleFresh).to.equal(false);
  });
});
