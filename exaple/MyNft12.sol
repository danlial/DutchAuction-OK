// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

interface IERC721 is IERC165 {
    function balanceOf(address _owner) external view returns (uint256);
    function ownerOf(uint256 _id) external view returns (address);
    function transferFrom(address _from, address _to, uint256 _id) external;
    function safeTransferFrom(address _from, address _to, uint256 _tokenId, bytes calldata data) external;
    function approve(address _approved, uint256 _id) external;
    function getApproved(uint256 _id) external view returns (address);
    function setApprovalForAll(address _operator, bool _approved) external;
    function isApprovedForAll(address _owner, address _operator) external view returns (bool);
}

interface IERC721Receiver {
    function onERC721Received(address _operator, address _from, uint256 _tokenId, bytes calldata _data)
        external
        returns (bytes4);
}

contract ERC721 is IERC721 {
    event Transfer(address indexed _from, address indexed _to, uint256 indexed _id);

    event Approval(address indexed _owner, address indexed _approved, uint256 indexed _id);

    event ApprovalForAll(address indexed _owner, address indexed _operator, bool _approved);

    mapping(uint256 => address) internal _ownerOf;

    mapping(address => uint256) internal _balanceOf;

    mapping(uint256 => address) internal _approvals;

    mapping(address => mapping(address => bool)) internal _isApprovedForAll;

    function supportsInterface(bytes4 interfaceId) public view override returns (bool) {
        return interfaceId == type(IERC721).interfaceId || interfaceId == type(IERC165).interfaceId;
    }

    function ownerOf(uint256 _id) public view override returns (address) {
        require(_ownerOf[_id] != address(0), "ERC721: owner query for nonexistent token");
        return _ownerOf[_id];
    }

    function balanceOf(address _owner) public view override returns (uint256) {
        require(_owner != address(0), "ERC721: balance query for the zero address");
        return _balanceOf[_owner];
    }


    function setApprovalForAll(address operator, bool approved) external override {
        _isApprovedForAll[msg.sender][operator] = approved;
        emit ApprovalForAll(msg.sender, operator, approved);
    }

    function approve(address spender, uint256 id) external override     {
        address owner = _ownerOf[id];
        require(
            msg.sender == owner || _isApprovedForAll[owner][msg.sender],
            "not authorized"
        );

        _approvals[id] = spender;

        emit Approval(owner, spender, id);
    }

    function getApproved(uint256 id) external view override returns (address) {
        require(_ownerOf[id] != address(0), "token doesn't exist");
        return _approvals[id];
    }

    function _isApprovedOrOwner(address owner, address spender, uint256 id) internal view override returns (bool) 
    {
        return (
            spender == owner || _isApprovedForAll[owner][spender]
                || spender == _approvals[id]
        );
    }

    function transferFrom(address _from, address _to, uint256 _id) public override {
        require(_from == _ownerOf[_id], "from  != owner");
        require(_to != address(0), "to == 0 address");
        require(_isApprovedOrOwner(_from, msg.sender, _id), "not approved");

        _balanceOf[_from] -= 1;
        _balanceOf[_to] += 1;
        _ownerOf[_id] = _to;

        delete _approvals[_id];

        emit Transfer(_from, _to, _id);
    }

    function safeTransferFrom(address _from, address _to, uint256 _id) external {
        transferFrom(_from, _to, _id);

        require(
            _to.code.length == 0
                || IERC721Receiver(_to).onERC721Received(msg.sender, _from, _id, "")
                    == IERC721Receiver.onERC721Received.selector,
            "unsafe recipient "
        );
    }

    function safeTransferFrom(address _from, address _to, uint256 _id, bytes calldata _data) external {
        transferFrom(_from, _to, _id);

        require(
            _to.code.length == 0
                || IERC721Receiver(_to).onERC721Received(msg.sender, _from, _id, _data)
                    == IERC721Receiver.onERC721Received.selector,
            "unsafe recipient "
        );
    }

    function _mint(address to, uint256 _id) internal {
        require(to != address(0), "ERC721: mint to the zero address");
        require(_ownerOf[_id] == address(0), "ERC721: token already minted");

        _balanceOf[to] += 1;
        _ownerOf[_id] = to;

        emit Transfer(address(0), to, _id);
    }

    function _burn(uint256 id) internal {
        address owner = _ownerOf[id];
        require(owner != address(0), "not minted");

        _balanceOf[owner] -= 1;
        delete _ownerOf[id];
        delete _approvals[id];

        emit Transfer(owner, address(0), id);
    }
}

contract MyNft is ERC721 {
    function mint(address to, uint256 _id) public {
        _mint(to, _id);
    }

    function burn(uint256 _id) public {
        require(_ownerOf[_id] == msg.sender, "not owner");
        _burn(_id);
    }
}
