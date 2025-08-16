import { ethers } from "hardhat";
import * as dotenv from "dotenv";
dotenv.config();

async function main() {
  const address = process.env.CREDITLINE_ADDRESS!;
  const amountLyx = process.env.FUND_LYX || "5";
  const amountWei = ethers.parseEther(amountLyx);

  const [signer] = await ethers.getSigners();
  const tx = await signer.sendTransaction({ to: address, value: amountWei });
  console.log("Funding tx:", tx.hash);
  await tx.wait();
  console.log(`Funded ${amountLyx} LYXt to`, address);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
