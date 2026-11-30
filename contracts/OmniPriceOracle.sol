// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

contract OmniPriceOracle is Ownable {
    int256 private _price;
    uint256 public updatedAt;
    uint256 public maxPriceAge = 24 hours;

    event PriceUpdated(int256 newPrice, uint256 timestamp);

    constructor(int256 initialPrice) Ownable(msg.sender) {
        require(initialPrice > 0, "Invalid initial price");
        _price = initialPrice;
        updatedAt = block.timestamp;
    }

    function updatePrice(int256 newPrice) external onlyOwner {
        require(newPrice > 0, "Price must be > 0");
        _price = newPrice;
        updatedAt = block.timestamp;
        emit PriceUpdated(newPrice, block.timestamp);
    }

    function setMaxPriceAge(uint256 _age) external onlyOwner {
        require(_age >= 5 minutes, "Age too short");
        maxPriceAge = _age;
    }

    function getLatestPrice() external view returns (uint256) {
        require(_price > 0, "Oracle: invalid price");
        require(block.timestamp - updatedAt <= maxPriceAge, "Oracle: stale price");
        return uint256(_price);
    }

    function decimals() external pure returns (uint8) {
        return 8;
    }
}
