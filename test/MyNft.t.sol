// SPDX-License-Identifier: MIT
pragma solidity 0.8.23;

import {Test, console} from "forge-std/Test.sol";
import {MyNft, ERC721, IERC165, IERC721, IERC721Receiver} from "../src/MyNft.sol";

// ========== Helper contracts for safeTransferFrom tests ==========

contract GoodRecipient is IERC721Receiver {
    function onERC721Received(address, address, uint256, bytes calldata) external pure returns (bytes4) {
        return IERC721Receiver.onERC721Received.selector;
    }
}

contract BadRecipient {
    // does not implement onERC721Received
}

contract RevertingRecipient is IERC721Receiver {
    function onERC721Received(address, address, uint256, bytes calldata) external pure returns (bytes4) {
        revert("I reject NFTs");
    }
}

contract WrongReturnRecipient is IERC721Receiver {
    function onERC721Received(address, address, uint256, bytes calldata) external pure returns (bytes4) {
        return 0xdeadbeef;
    }
}

// ========== Main Test Contract ==========

contract MyNftTest is Test {
    MyNft public nft;
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");
    address public carol = makeAddr("carol");

    function setUp() public {
        nft = new MyNft();
    }

    // ========== MINT ==========

    function test_Mint() public {
        nft.mint(alice, 1);
        assertEq(nft.ownerOf(1), alice);
        assertEq(nft.balanceOf(alice), 1);
    }

    function test_MintMultipleTokens() public {
        nft.mint(alice, 1);
        nft.mint(alice, 2);
        nft.mint(alice, 3);
        assertEq(nft.balanceOf(alice), 3);
    }

    function test_MintToDifferentOwners() public {
        nft.mint(alice, 1);
        nft.mint(bob, 2);
        assertEq(nft.ownerOf(1), alice);
        assertEq(nft.ownerOf(2), bob);
    }

    function test_MintEmitsTransfer() public {
        vm.expectEmit(true, true, true, false);
        emit ERC721.Transfer(address(0), alice, 1);
        nft.mint(alice, 1);
    }

    function test_RevertMintToZeroAddress() public {
        vm.expectRevert("mint to zero address");
        nft.mint(address(0), 1);
    }

    function test_RevertMintAlreadyMinted() public {
        nft.mint(alice, 1);
        vm.expectRevert("already minted");
        nft.mint(bob, 1);
    }

    // ========== TRANSFER ==========

    function test_TransferFrom() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        nft.transferFrom(alice, bob, 1);
        assertEq(nft.ownerOf(1), bob);
        assertEq(nft.balanceOf(alice), 0);
        assertEq(nft.balanceOf(bob), 1);
    }

    function test_TransferClearsApproval() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        nft.approve(bob, 1);
        vm.prank(bob);
        nft.transferFrom(alice, carol, 1);
        assertEq(nft.getApproved(1), address(0));
    }

    function test_TransferEmitsTransfer() public {
        nft.mint(alice, 1);
        vm.expectEmit(true, true, true, false);
        emit ERC721.Transfer(alice, bob, 1);
        vm.prank(alice);
        nft.transferFrom(alice, bob, 1);
    }

    function test_TransferSelfToSelf() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        nft.transferFrom(alice, alice, 1);
        assertEq(nft.ownerOf(1), alice);
        assertEq(nft.balanceOf(alice), 1);
    }

    function test_RevertTransferFromNotOwner() public {
        nft.mint(alice, 1);
        vm.prank(bob);
        vm.expectRevert("from != owner");
        nft.transferFrom(bob, carol, 1);
    }

    function test_RevertTransferToZeroAddress() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        vm.expectRevert("transfer to zero address");
        nft.transferFrom(alice, address(0), 1);
    }

    function test_RevertTransferNotAuthorized() public {
        nft.mint(alice, 1);
        vm.prank(bob);
        vm.expectRevert("not authorized");
        nft.transferFrom(alice, bob, 1);
    }

    // ========== APPROVE ==========

    function test_Approve() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        nft.approve(bob, 1);
        assertEq(nft.getApproved(1), bob);
    }

    function test_ApproveEmitsApproval() public {
        nft.mint(alice, 1);
        vm.expectEmit(true, true, true, false);
        emit ERC721.Approval(alice, bob, 1);
        vm.prank(alice);
        nft.approve(bob, 1);
    }

    function test_ApproveThenTransferByApproved() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        nft.approve(bob, 1);
        vm.prank(bob);
        nft.transferFrom(alice, carol, 1);
        assertEq(nft.ownerOf(1), carol);
    }

    function test_RevertApproveNotAuthorized() public {
        nft.mint(alice, 1);
        vm.prank(bob);
        vm.expectRevert("not authorized");
        nft.approve(carol, 1);
    }

    function test_GetApprovedReturnsZero() public {
        nft.mint(alice, 1);
        assertEq(nft.getApproved(1), address(0));
    }

    // ========== APPROVAL FOR ALL ==========

    function test_SetApprovalForAll() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        nft.setApprovalForAll(bob, true);
        assertTrue(nft.isApprovedForAll(alice, bob));
    }

    function test_ApprovalForAllEmitsEvent() public {
        nft.mint(alice, 1);
        vm.expectEmit(true, false, false, true);
        emit ERC721.ApprovalForAll(alice, bob, true);
        vm.prank(alice);
        nft.setApprovalForAll(bob, true);
    }

    function test_RevokeApprovalForAll() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        nft.setApprovalForAll(bob, true);
        vm.prank(alice);
        nft.setApprovalForAll(bob, false);
        assertFalse(nft.isApprovedForAll(alice, bob));
    }

    function test_TransferByOperator() public {
        nft.mint(alice, 1);
        nft.mint(alice, 2);
        vm.prank(alice);
        nft.setApprovalForAll(bob, true);
        vm.prank(bob);
        nft.transferFrom(alice, carol, 1);
        vm.prank(bob);
        nft.transferFrom(alice, carol, 2);
        assertEq(nft.ownerOf(1), carol);
        assertEq(nft.ownerOf(2), carol);
        assertEq(nft.balanceOf(alice), 0);
    }

    // ========== SAFE TRANSFER ==========

    function test_SafeTransferToEOA() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        nft.safeTransferFrom(alice, bob, 1);
        assertEq(nft.ownerOf(1), bob);
    }

    function test_SafeTransferToGoodRecipient() public {
        nft.mint(alice, 1);
        GoodRecipient recipient = new GoodRecipient();
        vm.prank(alice);
        nft.safeTransferFrom(alice, address(recipient), 1);
        assertEq(nft.ownerOf(1), address(recipient));
    }

    function test_SafeTransferWithData() public {
        nft.mint(alice, 1);
        GoodRecipient recipient = new GoodRecipient();
        vm.prank(alice);
        nft.safeTransferFrom(alice, address(recipient), 1, "0x1234");
        assertEq(nft.ownerOf(1), address(recipient));
    }

    function test_RevertSafeTransferToBadRecipient() public {
        nft.mint(alice, 1);
        BadRecipient bad = new BadRecipient();
        vm.prank(alice);
        vm.expectRevert();
        nft.safeTransferFrom(alice, address(bad), 1);
    }

    function test_RevertSafeTransferToRevertingRecipient() public {
        nft.mint(alice, 1);
        RevertingRecipient r = new RevertingRecipient();
        vm.prank(alice);
        vm.expectRevert();
        nft.safeTransferFrom(alice, address(r), 1);
    }

    function test_RevertSafeTransferToWrongReturnRecipient() public {
        nft.mint(alice, 1);
        WrongReturnRecipient w = new WrongReturnRecipient();
        vm.prank(alice);
        vm.expectRevert("unsafe recipient");
        nft.safeTransferFrom(alice, address(w), 1);
    }

    // ========== BURN ==========

    function test_Burn() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        nft.burn(1);
        vm.expectRevert("token doesn't exist");
        nft.ownerOf(1);
        assertEq(nft.balanceOf(alice), 0);
    }

    function test_BurnEmitsTransfer() public {
        nft.mint(alice, 1);
        vm.expectEmit(true, true, true, false);
        emit ERC721.Transfer(alice, address(0), 1);
        vm.prank(alice);
        nft.burn(1);
    }

    function test_BurnClearsApproval() public {
        nft.mint(alice, 1);
        vm.prank(alice);
        nft.approve(bob, 1);
        vm.prank(alice);
        nft.burn(1);
        vm.expectRevert("token doesn't exist");
        nft.getApproved(1);
    }

    function test_RevertBurnNotOwner() public {
        nft.mint(alice, 1);
        vm.prank(bob);
        vm.expectRevert("not owner");
        nft.burn(1);
    }

    // ========== supportsInterface ==========

    function test_SupportsERC165() public {
        assertTrue(nft.supportsInterface(type(IERC165).interfaceId));
    }

    function test_SupportsERC721() public {
        assertTrue(nft.supportsInterface(type(IERC721).interfaceId));
    }

    function test_DoesNotSupportUnknown() public {
        assertFalse(nft.supportsInterface(0xdeadbeef));
    }

    // ========== balanceOf ==========

    function test_RevertBalanceOfZeroAddress() public {
        vm.expectRevert("owner = zero address");
        nft.balanceOf(address(0));
    }

    function test_BalanceOfUnownedAddress() public {
        assertEq(nft.balanceOf(alice), 0);
    }
}
