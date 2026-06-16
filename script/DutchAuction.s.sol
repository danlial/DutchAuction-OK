// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script, console} from "forge-std/Script.sol";
import {DutchAuction} from "../src/DutchAuction.sol";

contract DeployDutchAuction is Script {
    // Configure these before deploying
    uint256 constant STARTING_PRICE = 10 ether;
    uint256 constant DISCOUNT_RATE = 1 ether; // per day
    // TODO: replace with your deployed MyNft address
    address constant NFT_ADDRESS = 0x5FbDB2315678afecb367f032d93F642f64180aa3;
    uint256 constant NFT_ID = 1;

    function run() external returns (DutchAuction) {
        require(NFT_ADDRESS != address(0), "Set NFT_ADDRESS before deploying");

        uint256 discountPerSecond = DISCOUNT_RATE / 1 days;

        vm.startBroadcast();
        DutchAuction auction = new DutchAuction(
            STARTING_PRICE,
            discountPerSecond,
            NFT_ADDRESS,
            NFT_ID
        );
        vm.stopBroadcast();

        console.log("DutchAuction deployed at:", address(auction));
        return auction;
    }
}
