// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IERC721{
    function transferFrom(address _from, address _to, uint256 _id) external;
}

contract DutchAuction {

    IERC721 public immutable nft;

    uint public immutable nftId;

    uint private constant DURATION = 7 days;

    address public immutable seller; 

    uint public immutable startingPrice;
    uint public immutable startAt ;

    uint public immutable expiresAt ;

    uint public immutable discountRate ;


    constructor (
        uint _startingPrice ,
        uint _discountRate ,
        address _nft ,  
        uint _nftId  ){

            seller = payable(msg.sender);
            startingPrice = _startingPrice;
            discountRate = _discountRate;
            startAt = block.timestamp;
            expiresAt = block.timestamp + DURATION;
            nft = IERC721(_nft);
            nftId = _nftId;

            require(_startingPrice >= _discountRate * DURATION,"Starting price must be greater than or equal to discount rate");
        }

        function buy() external payable {
            require(block.timestamp < expiresAt, "Auction has expired");

            uint price = getPrice();
            require(msg.value >= price, "Not enough ETH sent");
            
            nft.transferFrom(seller, msg.sender, nftId);
            payable(seller).transfer(msg.value);
        }

        function getPrice() public view returns(uint) {
            require(block.timestamp >= startAt, "Auction has not started");
            uint timeElapsed = block.timestamp - startAt;
            uint discount = discountRate * timeElapsed;
            return startingPrice - discount;
        }

}
