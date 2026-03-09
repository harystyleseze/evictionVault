// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {MultiSig} from "./MultiSig.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

abstract contract MerkleClaim is MultiSig {
    bytes32 public merkleRoot;
    mapping(address => bool) public claimed;

    uint256 public totalVaultValue;

    event MerkleRootSet(bytes32 indexed newRoot);
    event Claim(address indexed claimant, uint256 amount);

    // we want only owner can set merkle root
    function setMerkleRoot(bytes32 root) external onlyOwner {
        merkleRoot = root;
        emit MerkleRootSet(root);
    }

   function claim(bytes32[] calldata proof, uint256 amount) external {
        require(!paused, "paused");
        bytes32 leaf = keccak256(abi.encodePacked(msg.sender, amount));
        require(MerkleProof.verify(proof, merkleRoot, leaf), "invalid proof");
        require(!claimed[msg.sender], "already claimed");
        claimed[msg.sender] = true;
        totalVaultValue = totalVaultValue - amount;
        // using call instead of transfer here
        (bool isSuccess,) = payable(msg.sender).call{value: amount}("");
        require(isSuccess, "transfer failed");
        emit Claim(msg.sender, amount);
    }
}
