const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying V3 architecture from:", deployer.address);

  const OmniUSD = await hre.ethers.getContractFactory("OmniUSD");
  const oUsd = await OmniUSD.deploy();
  await oUsd.waitForDeployment();
  const oUsdAddr = await oUsd.getAddress();
  console.log("OmniUSD (oUSD) deployed to:", oUsdAddr);

  const OmniPriceOracle = await hre.ethers.getContractFactory("OmniPriceOracle");
  const oracle = await OmniPriceOracle.deploy(8500000000n);
  await oracle.waitForDeployment();
  const oracleAddr = await oracle.getAddress();
  console.log("OmniPriceOracle deployed to:", oracleAddr);

  const OmniLitVaultV3 = await hre.ethers.getContractFactory("OmniLitVaultV3");
  const vault = await OmniLitVaultV3.deploy(oUsdAddr, oracleAddr);
  await vault.waitForDeployment();
  const vaultAddr = await vault.getAddress();
  console.log("OmniLitVaultV3 deployed to:", vaultAddr);

  const MINTER_ROLE = await oUsd.MINTER_ROLE();
  const tx = await oUsd.grantRole(MINTER_ROLE, vaultAddr);
  await tx.wait();
  console.log("Granted MINTER_ROLE on oUSD to OmniLitVaultV3");

  const out = {
    chainId: 4441,
    deployer: deployer.address,
    omniUSD: oUsdAddr,
    priceOracle: oracleAddr,
    vaultV3: vaultAddr
  };
  fs.writeFileSync(path.join(__dirname, "..", "deployments-v3.json"), JSON.stringify(out, null, 2));
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
