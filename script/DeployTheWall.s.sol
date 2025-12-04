// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades/Upgrades.sol";
import {TheWall} from "../src/TheWall.sol";

contract DeployTheWall is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);

        // Deploy UUPS proxy
        address proxy = Upgrades.deployUUPSProxy(
            "TheWall.sol",
            abi.encodeCall(TheWall.initialize, ())
        );

        vm.stopBroadcast();

        console.log("TheWall proxy deployed at:", proxy);
        console.log("Implementation address:", Upgrades.getImplementationAddress(proxy));
    }
}