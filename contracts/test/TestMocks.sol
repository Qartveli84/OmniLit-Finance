// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockERC20Mintable is ERC20 {
    mapping(address => bool) public minters;

    constructor(string memory name_, string memory symbol_) ERC20(name_, symbol_) {}

    function setMinter(address account, bool allowed) external {
        minters[account] = allowed;
    }

    function mint(address to, uint256 amount) external {
        require(minters[msg.sender], "Not minter");
        _mint(to, amount);
    }

    function burnFrom(address account, uint256 amount) external {
        _spendAllowance(account, msg.sender, amount);
        _burn(account, amount);
    }

    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
}

contract MockPriceOracle {
    uint256 public price;
    uint256 public updatedAt;
    bool public shouldRevert;

    constructor(uint256 _price) {
        price = _price;
        updatedAt = block.timestamp;
    }

    function setShouldRevert(bool _rev) external {
        shouldRevert = _rev;
    }

    function getPrice() external view returns (uint256, uint256) {
        require(!shouldRevert, "Oracle down");
        return (price, updatedAt);
    }
}
