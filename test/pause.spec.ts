import { expect } from "chai";
import { ethers } from "hardhat";

describe("CreditLine Pause (flag only)", () => {
  it("setPaused toggles paused()", async () => {
    const F = await ethers.getContractFactory("LUKSOCreditLineV2"); // change if your contract name differs
    const c = await F.deploy(
      ethers.ZeroAddress,
      ethers.parseEther("1000"),
      30n * 24n * 60n * 60n,
      1000
    );
    await c.waitForDeployment();

    expect(await (c as any).paused()).to.equal(false);
    await (await (c as any).setPaused(true)).wait();
    expect(await (c as any).paused()).to.equal(true);
    await (await (c as any).setPaused(false)).wait();
    expect(await (c as any).paused()).to.equal(false);
  });
});
