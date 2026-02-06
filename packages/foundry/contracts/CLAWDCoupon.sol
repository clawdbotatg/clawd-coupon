// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title CLAWDCoupon
 * @notice Redeemable onchain coupons. Create coupons with a CLAWD cost.
 *         100% of redemption cost is burned.
 */
contract CLAWDCoupon {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public nextCouponId;
    uint256 public totalBurned;
    uint256 public totalRedeemed;

    struct Coupon {
        address creator;
        string description;
        uint256 cost;
        uint256 maxRedemptions;
        uint256 redeemed;
        bool active;
    }

    mapping(uint256 => Coupon) public coupons;
    mapping(uint256 => mapping(address => bool)) public hasRedeemed;

    event CouponCreated(uint256 indexed id, address indexed creator, string description, uint256 cost, uint256 max);
    event Redeemed(uint256 indexed id, address indexed user, uint256 burned);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    function createCoupon(string calldata description, uint256 cost, uint256 maxRedemptions) external returns (uint256) {
        require(cost >= 10 * 1e18, "Min 10 CLAWD");
        require(maxRedemptions > 0 && maxRedemptions <= 10000, "1-10000");
        require(bytes(description).length > 0 && bytes(description).length <= 200, "Desc 1-200");

        uint256 id = nextCouponId++;
        coupons[id] = Coupon(msg.sender, description, cost, maxRedemptions, 0, true);
        emit CouponCreated(id, msg.sender, description, cost, maxRedemptions);
        return id;
    }

    function redeem(uint256 id) external {
        Coupon storage c = coupons[id];
        require(c.active, "Inactive");
        require(c.redeemed < c.maxRedemptions, "Sold out");
        require(!hasRedeemed[id][msg.sender], "Already redeemed");

        clawd.safeTransferFrom(msg.sender, DEAD, c.cost);
        totalBurned += c.cost;

        hasRedeemed[id][msg.sender] = true;
        c.redeemed++;
        totalRedeemed++;

        emit Redeemed(id, msg.sender, c.cost);
    }

    function deactivate(uint256 id) external {
        require(msg.sender == coupons[id].creator, "Not creator");
        coupons[id].active = false;
    }
}
