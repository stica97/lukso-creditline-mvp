import { ethers } from "hardhat";
import * as dotenv from "dotenv";
dotenv.config();

const ABI = [
  "function setMerchant(address,bool)",
  "function setSpender(address,bool)",
  "function spend(address,uint256)",
  "function availableCredit() view returns (uint256)",
  "function usedCredit() view returns (uint256)"
];

async function main() {
  const address = process.env.CREDITLINE_ADDRESS!;
  const merchant = process.env.MERCHANT!;
  const spendLyx = process.env.SPEND_LYX || "1";
  const spendWei = ethers.parseEther(spendLyx);

  const [signer] = await ethers.getSigners();
  const me = await signer.getAddress();
  const credit = new ethers.Contract(address, ABI, signer);

  // one-time test config
  let tx = await credit.setMerchant(merchant, true);
  await tx.wait();
  tx = await credit.setSpender(me, true);
  await tx.wait();

  const avail = await credit.availableCredit();
  console.log("Available credit:", ethers.formatEther(avail));

  const txSpend = await credit.spend(merchant, spendWei);
  console.log("Spend tx:", txSpend.hash);
  await txSpend.wait();

  const used = await credit.usedCredit();
  console.log("Used credit:", ethers.formatEther(used));
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
