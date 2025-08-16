const hre = require("hardhat");

async function main() {
  const { ethers } = hre;
  const CreditLine = await ethers.getContractFactory("LUKSOCreditLineV2"); // <- ensure this matches your contract name exactly

  // If you don't need a UP yet, use ZeroAddress (safest)
  const universalProfile = ethers.ZeroAddress;
  const creditLimit      = ethers.parseEther("1000");       // 1000 LYX
  const billingPeriod    = 30n * 24n * 60n * 60n;           // 30 days, as BigInt
  const minPaymentBps    = 1000;                             // 10%

  // ---- preflight validation (will throw with clear messages) ----
  try { ethers.getAddress(universalProfile); } catch {
    throw new Error(`universalProfile is not a valid address: ${universalProfile}`);
  }
  if (typeof minPaymentBps !== "number" || minPaymentBps < 0 || minPaymentBps > 10_000) {
    throw new Error(`minPaymentBps must be 0..10000, got ${minPaymentBps}`);
  }

  console.log("Deploying LUKSOCreditLineV2 with:");
  console.log("  UP:            ", universalProfile);
  console.log("  creditLimit:   ", creditLimit.toString());
  console.log("  billingPeriod: ", billingPeriod.toString());
  console.log("  minPaymentBps: ", minPaymentBps);

  const contract = await CreditLine.deploy(
    universalProfile,
    creditLimit,
    billingPeriod,
    minPaymentBps
  );
  await contract.waitForDeployment();

  console.log(`✅ Contract deployed at: ${contract.target}`);
}

main().catch((e) => { console.error(e); process.exit(1); });

