import { ethers } from "hardhat";
import * as dotenv from "dotenv";
dotenv.config();

async function main() {
  const up = process.env.UP_ADDRESS ?? ethers.ZeroAddress;
  const limitLyx = process.env.LIMIT_LYX || "1000";
  const limitWei = ethers.parseEther(limitLyx);

  // Defaults: 30 days & 10% minimum
  const THIRTY_DAYS = 30 * 24 * 60 * 60;
  const MIN_BPS = 1000;

  const Factory = await ethers.getContractFactory("LUKSOCreditLineV2");
  const credit = await Factory.deploy(up, limitWei, THIRTY_DAYS, MIN_BPS);
  await credit.waitForDeployment();

  console.log("LUKSOCreditLineV2 deployed at:", await credit.getAddress());
}

main().catch((e) => { console.error(e); process.exit(1); });
