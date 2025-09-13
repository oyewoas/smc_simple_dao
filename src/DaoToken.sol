// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract DaoToken is ERC20 {
    constructor() ERC20("Dao Token", "DAOT") {
        _mint(msg.sender, 100_000_000_000 ether);
    }
}
