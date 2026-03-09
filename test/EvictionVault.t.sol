// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {EvictionVault} from "../src/EvictionVault.sol";

contract EvictionVaultTest is Test {
    EvictionVault vault;
    address harrisonAddre;
    uint256 harrisonPrivKey1;

    function setUp() public {
        harrisonPrivKey1 = 0xA11CE;
        harrisonAddre = vm.addr(harrisonPrivKey1);

        address[] memory owners = new address[](1);
        owners[0] = harrisonAddre;

        vault = new EvictionVault{value: 10 ether}(owners, 1);
    }
    
    function test_DeployAndOwners() public view {
        assertEq(vault.threshold(), 1);
        assertEq(vault.owners(0), harrisonAddre);
        assertTrue(vault.isOwner(harrisonAddre));
        assertEq(vault.totalVaultValue(), 10 ether);
        assertEq(address(vault).balance, 10 ether);
    }
    
    function test_DepositAndWithdraw() public {
        address user = makeAddr("user");
        vm.deal(user, 2 ether);

        vm.prank(user);
        vault.deposit{value: 1 ether}();
        assertEq(vault.balances(user), 1 ether);

        uint256 before = user.balance;
        vm.prank(user);
        vault.withdraw(1 ether);
        assertEq(user.balance, before + 1 ether);
        assertEq(vault.balances(user), 0);
    }

    function test_MultiSigSubmitAndExecute() public {
        address recipient = makeAddr("recipient");
        uint256 sendAmount = 1 ether;

        vm.prank(harrisonAddre);
        vault.submitTransaction(recipient, sendAmount, "");

      (,,,, uint256 confs,, uint256 execTime) = vault.transactions(0);
        assertEq(confs, 1);
        assertGt(execTime, 0);

        vm.warp(execTime + 1);

        uint256 before = recipient.balance;
        vault.executeTransaction(0);
        assertEq(recipient.balance, before + sendAmount);
    }

    function test_MerkleClaim() public {
        address claimant = makeAddr("claimant");
        uint256 claimAmount = 1 ether;

        bytes32 leaf = keccak256(abi.encodePacked(claimant, claimAmount));
        bytes32 root = leaf;
        bytes32[] memory proof = new bytes32[](0);

        vm.prank(harrisonAddre);
        vault.setMerkleRoot(root);
        assertEq(vault.merkleRoot(), root);

        uint256 before = claimant.balance;
        vm.prank(claimant);
        vault.claim(proof, claimAmount);

        assertTrue(vault.claimed(claimant));
        assertEq(claimant.balance, before + claimAmount);
    }

    function test_PauseViaMultiSig() public {
        assertFalse(vault.paused());

        bytes memory data = abi.encodeWithSignature("pause()");

        vm.prank(harrisonAddre);
        vault.submitTransaction(address(vault), 0, data);

        (,,,,,, uint256 execTime) = vault.transactions(0);
        vm.warp(execTime + 1);

        vault.executeTransaction(0);
        assertTrue(vault.paused());
    }

    function test_VerifySignature() public view {
        bytes32 msgHash = keccak256("nebula yield test");
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(harrisonPrivKey1, msgHash);
        bytes memory sig = abi.encodePacked(r, s, v);
        assertTrue(vault.verifySignature(harrisonAddre, msgHash, sig));
    }
}
