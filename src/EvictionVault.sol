// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {MultiSig} from "./MultiSig.sol";
import {MerkleClaim} from "./MerkleClaim.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

contract EvictionVault is MerkleClaim {

    mapping(address => uint256) public balances;

    event Deposit(address indexed depositor, uint256 amount);
    event Withdrawal(address indexed withdrawer, uint256 amount);

    constructor(address[] memory _owners, uint256 _threshold) payable MultiSig(_owners, _threshold) {
        totalVaultValue = msg.value;
    }

    receive() external payable {
        balances[msg.sender] = balances[msg.sender] + msg.value;
        totalVaultValue = totalVaultValue + msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    function deposit() external payable {
        balances[msg.sender] = balances[msg.sender] + msg.value;
        totalVaultValue = totalVaultValue + msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    function withdraw(uint256 amount) external {
        require(!paused, "paused");
        require(balances[msg.sender] >= amount, "insufficient balance");
        balances[msg.sender] = balances[msg.sender] - amount;
        totalVaultValue = totalVaultValue - amount;
        (bool isSuccess,) = payable(msg.sender).call{value: amount}("");
        require(isSuccess, "transfer failed");
        emit Withdrawal(msg.sender, amount);
    }

    function emergencyWithdrawAll(address payable recipient) external onlyMultiSig {
        uint256 bal = address(this).balance;
        // we update this before external call 
        // since we already cache the balance in bal
        totalVaultValue = 0;
        (bool isSuccess,) = recipient.call{value: bal}("");
        require(isSuccess, "transfer failed");
    }

    function verifySignature(
        address signer,
        bytes32 messageHash,
        bytes memory signature
    ) external pure returns (bool) {
        // Using ECDSA.recover for signature verification against the signer address
        return ECDSA.recover(messageHash, signature) == signer;
    }
}
