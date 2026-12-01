require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();

module.exports = {
  solidity: {
    compilers: [
      { version: "0.8.20", settings: { optimizer: { enabled: true, runs: 200 } } },
      { version: "0.8.24", settings: { optimizer: { enabled: true, runs: 200 } } }
    ]
  },
  networks: {
    liteforge: {
      url: "https://rpc.testnet.liteforge.zeeve.net/",
      chainId: 4441,
      accounts: process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : []
    }
  }
};

// Added for OmniLit Finance V3 (LitVM LiteForge Testnet - Chain ID 4441)
try {
  require("dotenv").config();
} catch (_) {}

const _pk = process.env.PRIVATE_KEY && process.env.PRIVATE_KEY.trim()
  ? [process.env.PRIVATE_KEY.trim().startsWith("0x") ? process.env.PRIVATE_KEY.trim() : "0x" + process.env.PRIVATE_KEY.trim()]
  : [];

if (module.exports) {
  module.exports.networks = Object.assign({}, module.exports.networks || {}, {
    litvm_testnet: {
      url: "https://rpc.testnet.liteforge.zeeve.net/",
      chainId: 4441,
      accounts: _pk
    }
  });

  const existingCustomChains = (module.exports.etherscan && module.exports.etherscan.customChains) || [];
  const hasLitvmChain = existingCustomChains.some(c => c.network === "litvm_testnet" || c.chainId === 4441);

  module.exports.etherscan = Object.assign({}, module.exports.etherscan || {}, {
    apiKey: Object.assign({}, (module.exports.etherscan && module.exports.etherscan.apiKey) || {}, {
      litvm_testnet: "empty"
    }),
    customChains: hasLitvmChain
      ? existingCustomChains
      : existingCustomChains.concat([{
          network: "litvm_testnet",
          chainId: 4441,
          urls: {
            apiURL: "https://explorer.testnet.liteforge.zeeve.net/api",
            browserURL: "https://explorer.testnet.liteforge.zeeve.net/"
          }
        }])
  });
}
