require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();

module.exports = {
  solidity: "0.8.20",                 // match your pragma
  networks: {
    luksoTestnet: {
      url: "https://rpc.testnet.lukso.network",
      accounts: [process.env.PRIVATE_KEY], // from .env (must start with 0x… and be 66 chars)
      chainId: 4201,
    },
  },
};

