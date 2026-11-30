# OmniLit Finance V3

DeFi protocol on **LitVM LiteForge Testnet** (`Chain ID: 4441` / `0x1159`) featuring a real **ERC-20 (`oUSD`)** token, an **8-decimal Price Oracle** (`OmniPriceOracle`) with stale-price protection, and security guards (`ReentrancyGuard`, `Pausable`, `Ownable`, and slippage protection) in `OmniLitVaultV3`.

- **Live App:** https://omnilit-finance.xyz/
- **Repository:** https://github.com/Qartveli84/OmniLit-Finance
- **Network:** LitVM LiteForge Testnet (`Chain ID: 4441` / `0x1159`)
- **RPC URL:** `https://rpc.testnet.liteforge.zeeve.net/`
- **Explorer:** https://explorer.testnet.liteforge.zeeve.net/

## Deployed V3 Contracts (Chain ID: 4441)

- **VaultV3 (`OmniLitVaultV3`):** `0x4893e695fB9fECf76aB3aCA3c94Cdc3fB0CF322A`
- **ERC-20 Token (`OmniUSD` / `oUSD`):** `0x581e7313FF7AE28930184541e23d52A8FB118E44`
- **Price Oracle (`OmniPriceOracle`):** `0xCb611bD48c1CD970F699e629D1FF2013DA19D4Db`

## Core Modules & Security

- **Swap (`0.30%` fee + slippage guard):** `swapZklForUsd(minOutUsd)` prices native `zkLTC` via `OmniPriceOracle`, checks `minOutUsd`, and mints real `oUSD` tokens.
- **Liquidity Pool:** `addLiquidity()` and `removeLiquidity(lpAmount)` track `zkLTC` pool liquidity and LP shares.
- **Yield Staking Vault (`18.5%` APY):** `stakeZkl()` accrues yield over time and `claimYield()` mints `oUSD` rewards.
- **Collateral Borrow & Repay (`65%` max LTV):** `borrowUsd(oUsdAmount)` mints `oUSD` against staked `zkLTC`; `repayUsd(oUsdAmount)` burns `oUSD` from the caller wallet.
- **Governance & zkLink Relay:** On-chain proposals/voting (`createProposal`, `vote`) and `relayFromZkLink(sourceChain, txRef)` tracking.
- **Security Controls:** `ReentrancyGuard`, `Pausable`, `Ownable`, `AccessControl` (`MINTER_ROLE` on `OmniUSD`), and stale-price protection (`maxPriceAge`) in `OmniPriceOracle`.

> Testnet notice: All contracts and `oUSD` balances run on LitVM LiteForge Testnet for testing and demonstration purposes.
