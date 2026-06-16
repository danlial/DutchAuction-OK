
###  测试

```shell
$  forge test -vvv 
```
###  部署本地链 1 先部署MyNft.sol  2 找到MyNft.sol的部署地址，替换到DutchAucitions.s.sol 的NFT_ADDRESS字段中。 3 部署DutchAuction.sol

```shell
anvil 
forge script script/MyNft.s.sol \
    --rpc-url $RPC_URL \
    --broadcast \
    --private-key $PRIVATE_KEY

    0x5FbDB2315678afecb367f032d93F642f64180aa3

    # 2. Mint NFT 给 seller (部署者)
cast send 0x5FbDB2315678afecb367f032d93F642f64180aa3 \
    "mint(address,uint256)" \
    0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 \
    1 \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY

# ✅ 授权给 DutchAuction 合约
cast send 0x5FbDB2315678afecb367f032d93F642f64180aa3 \
    "approve(address,uint256)" \
    0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512 \
    1 \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY

# 部署DutchAuction 合约 部署后地址是 0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512
forge script script/DutchAuction.s.sol \
    --rpc-url $RPC_URL \
    --broadcast \
    --private-key $PRIVATE_KEY

# 查看部署后nftId编号
cast call 0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512 \
    "nftId()" \
    --rpc-url http://127.0.0.1:8545

# 查看是否部署成功
cast code 0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512 --rpc-url http://127.0.0.1:8545

# 调用buy 将nft转给user
cast send 0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512 \
    "buy()" \
     --value 11ether \
    --rpc-url $RPC_URL \
    --private-key $USER_KEY
```


# 后续项目部署到测试网  ， 主网   ， 以及进行审计 
