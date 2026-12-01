const hre = require("hardhat");
const fs = require("fs");

async function main() {
  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying OmniLitVaultV4 with:", deployer.address);

  const OUSD_ADDR = "0x581e7313FF7AE28930184541e23d52A8FB118E44";
  const ORACLE_ADDR = "0xCb611bD48c1CD970F699e629D1FF2013DA19D4Db";

  const VaultV4 = await hre.ethers.getContractFactory("OmniLitVaultV4");
  const vault = await VaultV4.deploy(OUSD_ADDR, ORACLE_ADDR);
  await vault.waitForDeployment();
  const vaultAddr = await vault.getAddress();
  console.log("OmniLitVaultV4 deployed to:", vaultAddr);

  const oUSD = await hre.ethers.getContractAt(
    ["function MINTER_ROLE() view returns (bytes32)", "function grantRole(bytes32 role, address account) external", "function hasRole(bytes32 role, address account) view returns (bool)"],
    OUSD_ADDR
  );

  const minterRole = await oUSD.MINTER_ROLE();
  const alreadyMinter = await oUSD.hasRole(minterRole, vaultAddr);
  if (!alreadyMinter) {
    const tx = await oUSD.grantRole(minterRole, vaultAddr);
    await tx.wait();
    console.log("Granted MINTER_ROLE to OmniLitVaultV4");
  }

  const out = {
    network: "litvm_testnet",
    chainId: 4441,
    omniUSD: OUSD_ADDR,
    priceOracle: ORACLE_ADDR,
    omniLitVaultV4: vaultAddr,
    deployedAt: new Date().toISOString()
  };
  fs.writeFileSync("./deployments-v4.json", JSON.stringify(out, null, 2));
  console.log("Saved deployments-v4.json");
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
