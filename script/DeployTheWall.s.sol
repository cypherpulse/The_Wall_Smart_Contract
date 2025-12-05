// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {TheWall} from "../src/TheWall.sol";

contract DeployTheWall is Script {
    function run() external {
        vm.startBroadcast();

        // Deploy implementation
        TheWall implementation = new TheWall();

        // Deploy UUPS proxy
        ERC1967Proxy proxy = new ERC1967Proxy(
            address(implementation),
            abi.encodeCall(TheWall.initialize, ())
        );

        vm.stopBroadcast();

        console.log("TheWall implementation deployed at:", address(implementation));
        console.log("TheWall proxy deployed at:", address(proxy));
    }
}