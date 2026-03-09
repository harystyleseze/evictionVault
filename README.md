# EvictionVault

This is eviction test and the project is about eviction vault making it modularised instead of a single architecture.

## Project Structure/Architecture

```
src/
  MultiSig.sol  handles owners, threshold, timelock, pause/unpause
  MerkleClaim.sol   handles merkleRoot, setMerkleRoot, claim
  EvictionVault.sol then inherits both with deposit/withdraw/emergencyWithdrawAll functions
test/
  EvictionVault.t.sol
```

## Fixes Done

-- `setMerkleRoot`: added onlyOwner modifier

-- `emergencyWithdrawAll` public drain: added `onlyMultiSig` — must go through `executeTransaction`

-- `pause`/`unpause` single-owner control: added `onlyMultiSig` — requires threshold consensus

-- `receive()` uses `tx.origin`: changed to `msg.sender`

-- `.transfer` in `withdraw` and `claim`: replaced with `.call{value:}("")`

-- `MerkleProof.recover` does not exist: imported `ECDSA`, uses `ECDSA.recover()` 

-- Timelock bypass when `threshold == 1`: ensure that tha `executionTime` set immediately in `submitTransaction`


## Current State

The current state is that the architecture is modular with 3 smart contract files:

 -- MultiSig.sol that handles all things partaining to ownership, threshold, timelock and ability to pause or unpause the contract

 -- MerkleClaim.sol that handles all things partaining to the merkleroot such as setMerkleRoot and claim.
 
 -- EvictionVault.sol that inherits MerkleClaim and MerkleClaim inherits MuiltiSig 
 and then bugs fixed to improve security.

## Build & Test

```shell
forge build
forge test -v
```
