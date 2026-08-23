// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @dev Interface of the ERC20 standard as defined in the EIP.
 */
interface IERC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

/**
 * @title TokenVesting
 * @dev A smart contract that handles the vesting of ERC20 tokens for beneficiaries.
 */
contract TokenVesting {
    struct VestingSchedule {
        address beneficiary;
        uint32 start;
        uint32 cliff;
        uint32 duration;
        uint32 slicePeriodSeconds;
        uint256 amountTotal;
        uint256 released;
        bool revocable;
        bool revoked;
    }

    IERC20 public immutable token;
    address public immutable owner;

    bytes32[] public vestingScheduleIds;
    mapping(bytes32 => VestingSchedule) private vestingSchedules;
    uint256 public totalVestingSchedulesAmount;

    event VestingScheduleCreated(bytes32 indexed scheduleId, address indexed beneficiary, uint256 amount);
    event TokensReleased(bytes32 indexed scheduleId, address indexed beneficiary, uint256 amount);
    event VestingScheduleRevoked(bytes32 indexed scheduleId);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call");
        _;
    }

    modifier onlyBeneficiaryOrOwner(bytes32 scheduleId) {
        address beneficiary = vestingSchedules[scheduleId].beneficiary;
        require(msg.sender == owner || msg.sender == beneficiary, "Unauthorized");
        _;
    }

    constructor(address tokenAddress) {
        require(tokenAddress != address(0), "Invalid token address");
        token = IERC20(tokenAddress);
        owner = msg.sender;
    }

    /**
     * @notice Creates a new vesting schedule for a beneficiary.
     */
    function createVestingSchedule(
        address _beneficiary,
        uint32 _start,
        uint32 _cliff,
        uint32 _duration,
        uint32 _slicePeriodSeconds,
        bool _revocable,
        uint256 _amount
    ) external onlyOwner {
        require(_beneficiary != address(0), "Invalid beneficiary");
        require(_duration > 0, "Duration must be > 0");
        require(_amount > 0, "Vesting amount must be > 0");
        require(_slicePeriodSeconds >= 1, "Slice period must be >= 1");
        require(_duration >= _cliff, "Duration must be >= cliff");

        // Verify contract has enough token balance to fund schedule
        uint256 currentBalance = token.balanceOf(address(this));
        require(currentBalance >= totalVestingSchedulesAmount + _amount, "Insufficient tokens in contract");

        // Compute unique schedule ID
        bytes32 scheduleId = keccak256(abi.encodePacked(_beneficiary, block.timestamp, vestingScheduleIds.length));

        vestingSchedules[scheduleId] = VestingSchedule({
            beneficiary: _beneficiary,
            start: _start,
            cliff: _start + _cliff,
            duration: _duration,
            slicePeriodSeconds: _slicePeriodSeconds,
            amountTotal: _amount,
            released: 0,
            revocable: _revocable,
            revoked: false
        });

        vestingScheduleIds.push(scheduleId);
        totalVestingSchedulesAmount += _amount;

        emit VestingScheduleCreated(scheduleId, _beneficiary, _amount);
    }

    /**
     * @notice Releases vested tokens for a specific schedule.
     */
    function release(bytes32 scheduleId, uint256 amount) external onlyBeneficiaryOrOwner(scheduleId) {
        VestingSchedule storage schedule = vestingSchedules[scheduleId];
        require(!schedule.revoked, "Vesting schedule is revoked");

        uint256 releasable = computeReleasableAmount(scheduleId);
        require(releasable >= amount, "Not enough vested tokens available");

        schedule.released += amount;
        totalVestingSchedulesAmount -= amount;

        token.transfer(schedule.beneficiary, amount);

        emit TokensReleased(scheduleId, schedule.beneficiary, amount);
    }

    /**
     * @notice Revokes the vesting schedule and returns remaining unvested tokens to the owner.
     */
    function revoke(bytes32 scheduleId) external onlyOwner {
        VestingSchedule storage schedule = vestingSchedules[scheduleId];
        require(schedule.revocable, "Vesting schedule is not revocable");
        require(!schedule.revoked, "Vesting schedule already revoked");

        uint256 vestedAmount = computeReleasableAmount(scheduleId);
        uint256 unvestedAmount = schedule.amountTotal - (schedule.released + vestedAmount);

        schedule.revoked = true;
        totalVestingSchedulesAmount -= unvestedAmount;

        // Return unvested tokens to owner
        token.transfer(owner, unvestedAmount);

        emit VestingScheduleRevoked(scheduleId);
    }

    /**
     * @notice Computes the total releasable (vested) tokens for a schedule at current block time.
     */
    function computeReleasableAmount(bytes32 scheduleId) public view returns (uint256) {
        VestingSchedule memory schedule = vestingSchedules[scheduleId];
        
        if (block.timestamp < schedule.cliff || schedule.revoked) {
            return 0;
        }

        if (block.timestamp >= schedule.start + schedule.duration) {
            return schedule.amountTotal - schedule.released;
        }

        uint256 timeElapsed = block.timestamp - schedule.start;
        uint256 slices = timeElapsed / schedule.slicePeriodSeconds;
        uint256 vestedTime = slices * schedule.slicePeriodSeconds;

        uint256 vestedAmount = (schedule.amountTotal * vestedTime) / schedule.duration;
        return vestedAmount - schedule.released;
    }

    /**
     * @notice Returns details of a vesting schedule.
     */
    function getVestingSchedule(bytes32 scheduleId) external view returns (VestingSchedule memory) {
        return vestingSchedules[scheduleId];
    }

    /**
     * @notice Returns total number of vesting schedules created.
     */
    function getVestingSchedulesCount() external view returns (uint256) {
        return vestingScheduleIds.length;
    }
}

// End of Token Vesting contract module
