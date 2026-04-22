//SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {OurToken} from "../src/OurToken.sol";
import {DeployOurToken} from "../script/DeployOurToken.s.sol";

contract OurTokenTest is Test {
    OurToken public ourToken;
    DeployOurToken public deployer;

    address bob = makeAddr("bob");
    address alice = makeAddr("alice");

    uint256 public constant STARTING_BALANCE = 150 ether;

    function setUp() public {
        deployer = new DeployOurToken();
        ourToken = deployer.run();

        vm.prank(msg.sender);
        ourToken.transfer(bob, STARTING_BALANCE);
    }

    function testBobBalance() public view {
        assertEq(STARTING_BALANCE, ourToken.balanceOf(bob));
    }

    function testAllowanceWork() public {
        uint256 initialAllowance = 1000;

        //Bob approves ALice to spend 1000 tokens on his behalf
        vm.prank(bob);
        ourToken.approve(alice, initialAllowance);

        uint256 transferAmount = 500;

        vm.prank(alice);
        ourToken.transferFrom(bob, alice, transferAmount);

        assertEq(ourToken.balanceOf(alice), transferAmount);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE - transferAmount);
    }

    function testTransferWorks() public {
        uint256 amount = 10 ether;

        vm.prank(bob);
        ourToken.transfer(alice, amount);

        assertEq(ourToken.balanceOf(alice), amount);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE - amount);
    }

    function testTransferFailsIfInsufficientBalance() public {
        uint256 amount = STARTING_BALANCE + 1;

        vm.prank(bob);
        vm.expectRevert();
        ourToken.transfer(alice, amount);
    }

    function testAllowanceDecreasesAfterTransferFrom() public {
        uint256 allowanceAmount = 1000;
        uint256 transferAmount = 400;

        vm.prank(bob);
        ourToken.approve(alice, allowanceAmount);

        vm.prank(alice);
        ourToken.transferFrom(bob, alice, transferAmount);

        assertEq(
            ourToken.allowance(bob, alice),
            allowanceAmount - transferAmount
        );
    }

    function testTransferFromFailsIfAllowanceTooLow() public {
        vm.prank(bob);
        ourToken.approve(alice, 100);

        vm.prank(alice);
        vm.expectRevert();
        ourToken.transferFrom(bob, alice, 200);
    }

    function testTransferFromFailsIfBalanceTooLow() public {
        uint256 allowanceAmount = 1000;

        vm.prank(bob);
        ourToken.approve(alice, allowanceAmount);

        vm.prank(alice);
        vm.expectRevert();
        ourToken.transferFrom(bob, alice, STARTING_BALANCE + 1);
    }

    function testApproveOverwrite() public {
        vm.prank(bob);
        ourToken.approve(alice, 100);

        vm.prank(bob);
        ourToken.approve(alice, 50);

        assertEq(ourToken.allowance(bob, alice), 50);
    }

    function testApproveZero() public {
        vm.prank(bob);
        ourToken.approve(alice, 0);

        assertEq(ourToken.allowance(bob, alice), 0);
    }

    function testApproveRaceCondition() public {
        uint256 initialAllowance = 100 ether;

        // Bob approves Alice
        vm.prank(bob);
        ourToken.approve(alice, initialAllowance);

        // Alice front-runs and spends full 100
        vm.prank(alice);
        ourToken.transferFrom(bob, alice, initialAllowance);

        // Bob tries to reduce allowance to 50
        vm.prank(bob);
        ourToken.approve(alice, 50 ether);

        // Alice can STILL spend another 50
        vm.prank(alice);
        ourToken.transferFrom(bob, alice, 50 ether);

        assertEq(ourToken.balanceOf(alice), 150 ether);
    }
}
