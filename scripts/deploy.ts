import { ethers } from "hardhat";
import * as dotenv from "dotenv";
dotenv.config();

async function main() {
  const up = process.env.UP_ADDRESS ?? ethers.ZeroAddress;
  const limitLyx = process.env.LIMIT_LYX || "1000";
  const limitWei = ethers.parseEther(limitLyx);

  const Factory = await ethers.getContractFactory("LUKSOCreditLineMVP");
  const credit = await Factory.deploy(up, limitWei);
  await credit.waitForDeployment();

  console.log("LUKSOCreditLineMVP deployed at:", await credit.getAddress());
  console.log("UP (ref):", up);
  console.log("Credit limit (LYX):", limitLyx);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
