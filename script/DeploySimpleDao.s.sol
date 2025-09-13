// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";
import {SimpleDao} from "../src/SimpleDao.sol";
import {DevOpsTools} from "lib/foundry-devops/src/DevOpsTools.sol";

contract DeploySimpleDao is Script {
    SimpleDao public simpleDao;

    function setUp() public {}

    function run() public returns (SimpleDao) {
        vm.startBroadcast();
        address contractAddress = DevOpsTools.get_most_recent_deployment("DaoToken", block.chainid);
        simpleDao = new SimpleDao(contractAddress);
        vm.stopBroadcast();
        return simpleDao;
    }
}
