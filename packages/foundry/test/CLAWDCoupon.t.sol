// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDCoupon.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDCouponTest is Test {
    CLAWDCoupon public coupon;
    MockCLAWD public clawd;
    address merchant = address(0xBEEF);
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant COST = 1000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        coupon = new CLAWDCoupon(address(clawd));
        clawd.transfer(alice, 1e24);
        clawd.transfer(bob, 1e24);
        vm.prank(alice); clawd.approve(address(coupon), type(uint256).max);
        vm.prank(bob); clawd.approve(address(coupon), type(uint256).max);
    }

    function test_Create() public {
        vm.prank(merchant); uint256 id = coupon.createCoupon("10% off merch", COST, 100);
        assertEq(id, 0);
    }

    function test_Redeem() public {
        vm.prank(merchant); coupon.createCoupon("Deal", COST, 10);
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); coupon.redeem(0);
        assertEq(clawd.balanceOf(DEAD), deadBefore + COST);
        assertTrue(coupon.hasRedeemed(0, alice));
    }

    function test_RevertDoubleRedeem() public {
        vm.prank(merchant); coupon.createCoupon("Deal", COST, 10);
        vm.prank(alice); coupon.redeem(0);
        vm.prank(alice);
        vm.expectRevert(bytes("Already redeemed"));
        coupon.redeem(0);
    }

    function test_SoldOut() public {
        vm.prank(merchant); coupon.createCoupon("Deal", COST, 1);
        vm.prank(alice); coupon.redeem(0);
        vm.prank(bob);
        vm.expectRevert(bytes("Sold out"));
        coupon.redeem(0);
    }

    function test_Deactivate() public {
        vm.prank(merchant); coupon.createCoupon("Deal", COST, 10);
        vm.prank(merchant); coupon.deactivate(0);
        vm.prank(alice);
        vm.expectRevert(bytes("Inactive"));
        coupon.redeem(0);
    }

    function test_Stats() public {
        vm.prank(merchant); coupon.createCoupon("Deal", COST, 10);
        vm.prank(alice); coupon.redeem(0);
        assertEq(coupon.totalRedeemed(), 1);
        assertEq(coupon.totalBurned(), COST);
    }
}
