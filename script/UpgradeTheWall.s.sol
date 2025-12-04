// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades/Upgrades.sol";
import {TheWall} from "../src/TheWall.sol";

contract UpgradeTheWall is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address proxyAddress = vm.envAddress("PROXY_ADDRESS");

        // Validate inputs
        require(proxyAddress != address(0), "PROXY_ADDRESS not set");
        require(deployerPrivateKey != 0, "PRIVATE_KEY not set");

        vm.startBroadcast(deployerPrivateKey);

        // Get current implementation for logging
        address currentImpl = Upgrades.getImplementationAddress(proxyAddress);
        console.log("Current implementation:", currentImpl);

        // Check current version
        TheWall proxy = TheWall(proxyAddress);
        string memory currentVersion = proxy.version();
        console.log("Current version:", currentVersion);

        // Upgrade proxy to new implementation
        Upgrades.upgradeProxy(
            proxyAddress,
            "TheWall.sol", // This should point to the new version file
            "" // No additional initialization data needed
        );

        vm.stopBroadcast();

        // Verify upgrade
        address newImpl = Upgrades.getImplementationAddress(proxyAddress);
        string memory newVersion = proxy.version();

        console.log("Upgrade completed successfully!");
        console.log("New implementation:", newImpl);
        console.log("New version:", newVersion);

        // Basic validation
        require(newImpl != currentImpl, "Implementation address didn't change");
        require(keccak256(bytes(newVersion)) != keccak256(bytes(currentVersion)), "Version didn't change");

        console.log("Validation passed: Upgrade successful");
    }
}