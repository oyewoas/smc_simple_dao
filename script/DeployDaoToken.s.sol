// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";
import {DaoToken} from "../src/DaoToken.sol";
import {DevOpsTools} from "lib/foundry-devops/src/DevOpsTools.sol";

contract DeployDaoToken is Script {
    DaoToken public daoToken;

    function setUp() public {}

    function run() public returns (DaoToken) {
        vm.startBroadcast();
        daoToken = new DaoToken();
        vm.stopBroadcast();
        return daoToken;
    }
}
