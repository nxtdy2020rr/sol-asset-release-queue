# sol-asset-release-queue - Shared Open Source Project - Open-Source Project

An Ethereum Solidity smart contract implementing a secure schedule-based ERC-20 token vesting locker. It distributes tokens linearly over time to designated beneficiaries, subject to configurable cliffs, durations, slice periods, and revocation options.

## Project Features

- **Linear Vesting Release**: Calculates vested allocations proportionally based on elapsed block times.
- **Cliff Period Control**: Locks all tokens until the cliff timestamp expires, releasing accumulated amounts immediately after.
- **Vesting Slices**: Configures payouts to vest at periodic time intervals (e.g., once a day, week, or month).
- **Revocable Option**: Allows the owner to cancel a vesting schedule, returning the remaining unvested tokens to the owner's address while sending any accrued vested portion to the beneficiary.
- **Gas Optimized**: Uses packed 32-bit integers for timestamps/periods and optimizes storage slots.

## Repository Layout

```text
sol-asset-release-queue/
├── contracts/
│   └── TokenVesting.sol
├── package.json
└── README.md
```

## Setup & Compilation

The project uses Hardhat. To install development toolchains:

```bash
npm install
```

To compile the smart contract:

```bash
npx hardhat compile
```

## Contract API

### Lifecycle

- **`constructor(address tokenAddress)`**: Initializes the contract pointing to the target ERC-20 token.
- **`createVestingSchedule(...)`**: Deploys a new schedule structure, locking the tokens.
- **`release(bytes32 scheduleId, uint256 amount)`**: Transfers vested tokens to the beneficiary.
- **`revoke(bytes32 scheduleId)`**: Revokes the schedule if configured as revocable.

### Helpers

- **`computeReleasableAmount(bytes32 scheduleId)`**: Computes current claimable tokens.
- **`getVestingSchedule(bytes32 scheduleId)`**: Returns metadata details for a schedule.

---
*Released under the MIT License by Sassywow.*

---
*Released under the MIT License by AlexanderAM1231.*

---
*Released under the MIT License by alibasit-lgtm4.*

---
*Released under the MIT License by nxtdy2020rr.*
