// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LUKSO CreditLine V2 (Billing Cycle + Min Payment)
/// @notice Adds billing cycles, min payment, and overdue lock on top of MVP.
///         Not audited. For L16 testing only.
contract LUKSOCreditLineV2 {
    event MerchantSet(address indexed merchant, bool allowed);
    event SpenderSet(address indexed spender, bool allowed);
    event CreditLimitChanged(uint256 oldLimit, uint256 newLimit);
    event Spent(address indexed bySpender, address indexed merchant, uint256 amount, uint256 usedAfter);
    event Repaid(address indexed payer, uint256 amount, uint256 usedAfter, uint256 paidThisCycle);
    event CycleClosed(uint256 cycleStart, uint256 dueDate, uint256 cycleUsedSnapshot, uint256 minDue);
    event BillingParamsChanged(uint256 billingPeriod, uint256 minPaymentBps);

    address public owner;
    address public universalProfile;

    uint256 public creditLimit;
    uint256 public usedCredit;

    mapping(address => bool) public allowedMerchants;
    mapping(address => bool) public allowedSpenders;

    bool private _locked;

    // Billing / cycle
    uint256 public billingPeriod;       // seconds per cycle (e.g., 30 days)
    uint256 public minPaymentBps;       // min payment in basis points (1000 = 10%)
    uint256 public currentCycleStart;   // unix ts when current cycle started
    uint256 public dueDate;             // unix ts minimum payment due
    uint256 public cycleUsedSnapshot;   // usedCredit captured at closeCycle
    uint256 public paidThisCycle;       // repayments applied in current cycle
    bool    public isOverdue;           // blocks spend while true

    bool public paused = false;

    modifier onlyOwner() { require(msg.sender == owner, "NOT_OWNER"); _; }
    modifier nonReentrant() { require(!_locked, "REENTRANCY"); _locked = true; _; _locked = false; }
    modifier onlySpender() { require(allowedSpenders[msg.sender], "NOT_SPENDER"); _; }
modifier notPaused() {
    require(!paused, "PAUSED");
    _;
}

function setPaused(bool _p) external onlyOwner {
    paused = _p;
}



    constructor(
        address _up,
        uint256 _limit,
        uint256 _billingPeriod,
        uint256 _minPaymentBps
    ) {
        owner = msg.sender;
        universalProfile = _up;
        creditLimit = _limit;
        billingPeriod = _billingPeriod;
        minPaymentBps = _minPaymentBps;

        usedCredit = 0;
        currentCycleStart = block.timestamp;
        dueDate = currentCycleStart + billingPeriod;
        isOverdue = false;
    }

    // --- Admin
    function setMerchant(address merchant, bool allowed) external onlyOwner {
        allowedMerchants[merchant] = allowed; emit MerchantSet(merchant, allowed);
    }
    function setSpender(address spender, bool allowed) external onlyOwner {
        allowedSpenders[spender] = allowed; emit SpenderSet(spender, allowed);
    }
    function setCreditLimit(uint256 newLimit) external onlyOwner {
        uint256 old = creditLimit; creditLimit = newLimit; emit CreditLimitChanged(old, newLimit);
    }
    function setBillingParams(uint256 _billingPeriod, uint256 _minPaymentBps) external onlyOwner {
        billingPeriod = _billingPeriod; minPaymentBps = _minPaymentBps; emit BillingParamsChanged(_billingPeriod, _minPaymentBps);
    
    }

    // --- Views
    function availableCredit() public view returns (uint256) {
        if (usedCredit >= creditLimit) return 0; return creditLimit - usedCredit;
    }
    function minDue() public view returns (uint256) {
        return (cycleUsedSnapshot * minPaymentBps) / 10_000;
    }
    function nextDueDate() external view returns (uint256) { return dueDate; }

    // --- Spend / Repay      
   function spend(address merchant, uint256 amount)
    external
    nonReentrant
    notPaused
    onlySpender
{

    require(!paused, "PAUSED");              // ← add this INSIDE the function
    require(isOverdue, "ACCOUNT_OVERDUE");
    
        require(allowedMerchants[merchant], "MERCHANT_NOT_ALLOWED");
        require(amount > 0, "ZERO_AMOUNT");
        require(usedCredit + amount <= creditLimit, "LIMIT_EXCEEDED");

        usedCredit += amount;
        (bool ok, ) = payable(merchant).call{value: amount}("");
        require(ok, "TRANSFER_FAILED");
        emit Spent(msg.sender, merchant, amount, usedCredit);
    }

    function repay() external payable nonReentrant {
        require(msg.value > 0, "NO_VALUE");
        if (msg.value >= usedCredit) { usedCredit = 0; } else { unchecked { usedCredit -= msg.value; } }
        paidThisCycle += msg.value;
        if (isOverdue && paidThisCycle >= minDue()) { isOverdue = false; }
        emit Repaid(msg.sender, msg.value, usedCredit, paidThisCycle);
    }

    // --- Cycle management
    function closeCycle() external onlyOwner {
        // Snapshot basis for the cycle that just ended
        cycleUsedSnapshot = usedCredit;

        // If the old due date passed and min wasn't paid, mark overdue
        if (block.timestamp > dueDate) {
            if (paidThisCycle < minDue()) { isOverdue = true; }
        }

        // Start new cycle
        paidThisCycle = 0;
        currentCycleStart = block.timestamp;
        dueDate = currentCycleStart + billingPeriod;

        emit CycleClosed(currentCycleStart, dueDate, cycleUsedSnapshot, minDue());
    }

    // --- Funding helpers (owner)
    function sweep(address payable to, uint256 amount) external onlyOwner nonReentrant {
        (bool ok, ) = to.call{value: amount}(""); require(ok, "SWEEP_FAILED");
    }

    receive() external payable {}
}
