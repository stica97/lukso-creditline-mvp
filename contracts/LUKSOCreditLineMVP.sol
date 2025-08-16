// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LUKSO CreditLine (MVP)
/// @notice Minimal on-chain credit line tied to a Universal Profile (UP).
///         Whitelisted dApps can call spend() and whitelisted merchants can receive funds.
///         Contract must be pre-funded with LYX/LYXt to settle spends.
///         Anyone can repay (sends LYX) which reduces usedCredit. Not audited.

contract LUKSOCreditLineMVP {
    event MerchantSet(address indexed merchant, bool allowed);
    event SpenderSet(address indexed spender, bool allowed);
    event CreditLimitChanged(uint256 oldLimit, uint256 newLimit);
    event Spent(address indexed bySpender, address indexed merchant, uint256 amount, uint256 usedAfter);
    event Repaid(address indexed payer, uint256 amount, uint256 usedAfter);

    address public owner;
    address public universalProfile;

    uint256 public creditLimit;
    uint256 public usedCredit;

    mapping(address => bool) public allowedMerchants;
    mapping(address => bool) public allowedSpenders;

    bool private _locked;

    modifier onlyOwner() {
        require(msg.sender == owner, "NOT_OWNER");
        _;
    }

    modifier nonReentrant() {
        require(!_locked, "REENTRANCY");
        _locked = true;
        _;
        _locked = false;
    }

    modifier onlySpender() {
        require(allowedSpenders[msg.sender], "NOT_SPENDER");
        _;
    }

    constructor(address _up, uint256 _limit) {
        owner = msg.sender;
        universalProfile = _up;
        creditLimit = _limit;
        usedCredit = 0;
    }

    function setMerchant(address merchant, bool allowed) external onlyOwner {
        allowedMerchants[merchant] = allowed;
        emit MerchantSet(merchant, allowed);
    }

    function setSpender(address spender, bool allowed) external onlyOwner {
        allowedSpenders[spender] = allowed;
        emit SpenderSet(spender, allowed);
    }

    function setCreditLimit(uint256 newLimit) external onlyOwner {
        uint256 old = creditLimit;
        creditLimit = newLimit;
        emit CreditLimitChanged(old, newLimit);
    }

    function availableCredit() public view returns (uint256) {
        if (usedCredit >= creditLimit) return 0;
        return creditLimit - usedCredit;
    }

    function spend(address merchant, uint256 amount)
        external
        nonReentrant
        onlySpender
    {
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
        if (msg.value >= usedCredit) {
            usedCredit = 0;
        } else {
            unchecked { usedCredit -= msg.value; }
        }
        emit Repaid(msg.sender, msg.value, usedCredit);
        // LYX stays in contract to fund future spends.
    }

    function sweep(address payable to, uint256 amount) external onlyOwner nonReentrant {
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "SWEEP_FAILED");
    }

    receive() external payable {}
}
