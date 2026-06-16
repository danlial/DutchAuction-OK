// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Test, console} from "forge-std/Test.sol";
import {DutchAuction} from "../src/DutchAuction.sol";
import {MyNft, ERC721, IERC721, IERC721Receiver} from "../src/MyNft.sol";

contract DutchAuctionTest is Test {
    MyNft public nft;
    DutchAuction public auction;
    address public seller = makeAddr("seller");
    address public buyer = makeAddr("buyer");
    uint256 constant STARTING_PRICE = 10 ether;
    uint256 constant DISCOUNT_RATE = 1 ether;
    uint256 constant NFT_ID = 1;

    function setUp() public {
        nft = new MyNft();
        vm.prank(seller);
        nft.mint(seller, NFT_ID);
    }

    function _createAuction() internal returns (DutchAuction) {
        uint256 discountPerSecond = DISCOUNT_RATE / 1 days;
        vm.prank(seller);
        DutchAuction a = new DutchAuction(STARTING_PRICE, discountPerSecond, address(nft), NFT_ID);

        // Seller approves auction to transfer NFT
        vm.prank(seller);
        nft.approve(address(a), NFT_ID);

        return a;
    }

    // ========== Constructor ==========

    function test_ConstructorSetsValues() public {
        uint256 discountPerSecond = DISCOUNT_RATE / 1 days;
        vm.prank(seller);
        auction = new DutchAuction(STARTING_PRICE, discountPerSecond, address(nft), NFT_ID);

        assertEq(auction.seller(), seller);
        assertEq(auction.startingPrice(), STARTING_PRICE);
        assertEq(auction.discountRate(), discountPerSecond);
        assertEq(address(auction.nft()), address(nft));
        assertEq(auction.nftId(), NFT_ID);
        assertEq(auction.expiresAt(), block.timestamp + 7 days);
    }

    function test_RevertStartingPriceTooLow() public {
        uint256 discountPerSecond = DISCOUNT_RATE / 1 days;
        uint256 badPrice = discountPerSecond * 7 days - 1;
        vm.prank(seller);
        vm.expectRevert("Starting price must be greater than or equal to discount rate");
        new DutchAuction(badPrice, discountPerSecond, address(nft), NFT_ID);
    }

    // ========== getPrice ==========

    function test_GetPriceAtStart() public {
        auction = _createAuction();
        assertEq(auction.getPrice(), STARTING_PRICE);
    }

    function test_GetPriceAfterOneDay() public {
        auction = _createAuction();
        uint256 discountPerSecond = DISCOUNT_RATE / 1 days;
        vm.warp(block.timestamp + 1 days);
        uint256 expected = STARTING_PRICE - (discountPerSecond * 1 days);
        assertEq(auction.getPrice(), expected);
    }

    function test_GetPriceAfterThreeDays() public {
        auction = _createAuction();
        uint256 discountPerSecond = DISCOUNT_RATE / 1 days;
        vm.warp(block.timestamp + 3 days);
        uint256 expected = STARTING_PRICE - (discountPerSecond * 3 days);
        assertEq(auction.getPrice(), expected);
    }

    // ========== buy ==========

    function test_BuyAtStartingPrice() public {
        auction = _createAuction();
        vm.deal(buyer, STARTING_PRICE);
        vm.prank(buyer);
        auction.buy{value: STARTING_PRICE}();
        assertEq(nft.ownerOf(NFT_ID), buyer);
    }

    function test_BuyAtDiscountedPrice() public {
        auction = _createAuction();
        vm.warp(block.timestamp + 3 days);
        uint256 price = auction.getPrice();
        vm.deal(buyer, price);
        vm.prank(buyer);
        auction.buy{value: price}();
        assertEq(nft.ownerOf(NFT_ID), buyer);
    }

    function test_BuySendsETHToSeller() public {
        auction = _createAuction();
        uint256 sellerBalBefore = seller.balance;
        vm.deal(buyer, STARTING_PRICE);
        vm.prank(buyer);
        auction.buy{value: STARTING_PRICE}();
        assertEq(seller.balance, sellerBalBefore + STARTING_PRICE);
    }

    function test_BuyOverpayGoesToSeller() public {
        auction = _createAuction();
        uint256 overpay = STARTING_PRICE + 1 ether;
        vm.deal(buyer, overpay);
        vm.prank(buyer);
        auction.buy{value: overpay}();
        assertEq(seller.balance, overpay);
    }

    function test_RevertBuyAfterExpiry() public {
        auction = _createAuction();
        vm.warp(block.timestamp + 7 days + 1 seconds);
        vm.deal(buyer, STARTING_PRICE);
        vm.prank(buyer);
        vm.expectRevert("Auction has expired");
        auction.buy{value: STARTING_PRICE}();
    }

    function test_RevertBuyNotEnoughETH() public {
        auction = _createAuction();
        vm.deal(buyer, 1 ether);
        vm.prank(buyer);
        vm.expectRevert("Not enough ETH sent");
        auction.buy{value: 1 ether}();
    }

    // ========== Edge cases ==========

    function test_BuyRightBeforeExpiry() public {
        auction = _createAuction();
        vm.warp(block.timestamp + 7 days - 1 seconds);
        uint256 price = auction.getPrice();
        vm.deal(buyer, price);
        vm.prank(buyer);
        auction.buy{value: price}();
        assertEq(nft.ownerOf(NFT_ID), buyer);
    }

    function test_PriceDecreasesOverTime() public {
        auction = _createAuction();
        uint256 priceStart = auction.getPrice();
        vm.warp(block.timestamp + 1 days);
        uint256 priceDay1 = auction.getPrice();
        vm.warp(block.timestamp + 2 days);
        uint256 priceDay3 = auction.getPrice();
        assertGt(priceStart, priceDay1);
        assertGt(priceDay1, priceDay3);
    }
}
