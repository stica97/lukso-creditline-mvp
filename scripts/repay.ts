import { ethers } from "hardhat";
import * as dotenv from "dotenv";
dotenv.config();

const ABI = [
  "function repay() payable",
  "function usedCredit() view returns (uint256)"
];

async function main() {
  const address = process.env.CREDITLINE_ADDRESS!;
  const repayLyx = process.env.REPAY_LYX || "0.5";
  const repayWei = ethers.parseEther(repayLyx);

  const [signer] = await ethers.getSigners();
  const credit = new ethers.Contract(address, ABI, signer);

  const before = await credit.usedCredit();
  console.log("Used before:", ethers.formatEther(before));

  const tx = await credit.repay({ value: repayWei });
  console.log("Repay tx:", tx.hash);
  await tx.wait();

  const after = await credit.usedCredit();
  console.log("Used after:", ethers.formatEther(after));
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
