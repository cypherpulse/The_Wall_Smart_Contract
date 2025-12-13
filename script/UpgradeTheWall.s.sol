// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {TheWall} from "../src/TheWall.sol";

contract UpgradeTheWall is Script {
    function run() external {
        address proxyAddress = vm.envAddress("PROXY_ADDRESS");

        // Validate inputs
        require(proxyAddress != address(0), "PROXY_ADDRESS not set");

        vm.startBroadcast();

        // Get current implementation for logging
        address currentImpl = address(uint160(uint256(vm.load(proxyAddress, 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc))));
        console.log("Current implementation:", currentImpl);

        // Check current version
        TheWall proxy = TheWall(proxyAddress);
        string memory currentVersion = proxy.version();
        console.log("Current version:", currentVersion);

        // Check if the caller has GOVERNOR_ROLE
        bytes32 GOVERNOR_ROLE = 0x7935bd0ae54bc31f548c14dba4d37c5c64b3f8ca900cb468fb8abd54d5894f55;
        bool hasRole = proxy.hasRole(GOVERNOR_ROLE, msg.sender);
        console.log("Caller has GOVERNOR_ROLE:", hasRole);

        // Deploy new implementation
        address newImplementation = address(new TheWall());

        // Upgrade proxy to new implementation
        (bool success,) = proxyAddress.call(abi.encodeWithSignature("upgradeTo(address)", newImplementation));
        require(success, "Upgrade failed");

        vm.stopBroadcast();

        // Verify upgrade
        address newImpl = address(uint160(uint256(vm.load(proxyAddress, 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc))));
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