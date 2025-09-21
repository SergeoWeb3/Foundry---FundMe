// SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {FundMe} from "../../src/FundMe.sol";
import {DeployFundme} from "../../script/DeployFundMe.s.sol";

contract FundMeTest is Test {

    uint256 SEND_VALUE = 10e18;
    address USER = makeAddr("user"); // Cheatcode to make an address
    
    FundMe fundMe;
    function setUp() external {
       //fundMe = new FundMe(0x694AA1769357215DE4FAC081bf1f309aDC325306);
        DeployFundme deployFundme = new DeployFundme();
        fundMe = deployFundme.run();
        vm.deal(USER, SEND_VALUE);// Cheatcode Give the USER some ETH
    }
    function testMinimumDollarIsFive() public view {
        assertEq(fundMe.MINIMUM_USD(), 5 * 10 ** 18);
       
    }

    function testOwnerIsMsgSender() public view{
        console.logAddress(fundMe.i_Owner());
        console.logAddress(address(this));
        assertEq(fundMe.i_Owner(), msg.sender);
    }

    function testGetVersion() public view{
        uint256 version = fundMe.getVersion();
        assertEq(version, 4);
    }

    function testFundFailsWithoutEnoughEth() public {
        vm.expectRevert(); // (Cheatcode) We expect the next line to revert because we are not sending any value with this call
        fundMe.fund();// We are not sending any value with this call so it should fail it passes 0 which is less than minimumUSD
    }

    function testFundUpdatesFundedDataStructure() public {
        vm.prank(USER); // (Cheatcode) The next tx will be sent by this address
        fundMe.fund{value: 1e18}(); // We are sending 1 ETH to the fund function
        uint256 amountFunded = fundMe.getAddressToAmountFunded(USER);// the address(this) is the address of this contract
        assertEq(amountFunded, 1e18);// We are checking if the amount funded by this address is 1 ETH
    }

    function testAddsFunderToArrayOfFunders() public{
        vm.prank(USER);
        fundMe.fund{value : SEND_VALUE}();// We are sending 10 ETH to the fund function and {} is used to send value with the call and () is used to call the function so {} is not and can not be passed as an argument to the function 
        address funder = fundMe.getFunder(0);
        assertEq(funder, USER);
    }

    function testOnlyOwnerCanWithdraw() public {
        vm.prank(USER);
        vm.expectRevert();
        fundMe.withdraw();
    }

    modifier funded {
        vm.prank(USER);
        fundMe.fund{value: SEND_VALUE}();
        _;
    }

    function testWithdrawWithASingleFunder() public funded {
        // Arrange
        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        // Act
        vm.prank(fundMe.getOwner());
        fundMe.withdraw();

        // Assert
        uint256 endingOwnerBalance = fundMe.getOwner().balance;
        uint256 endingFundMeBalance = address(fundMe).balance;
        assertEq(endingFundMeBalance, 0);
        assertEq(
            startingOwnerBalance + startingFundMeBalance,
            endingOwnerBalance
        );
    }

    function testWithdrawFromMultipleFunders() public funded {
        // Arrange
        uint160 numberOfFunders = 10;
        uint160 startingFunderIndex = 1; // because 0 is the deployer
        for (uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            // vm.prank changes the msg.sender of the next tx to the address we want
            // vm.deal gives that address some ETH
            // We are using uint160 because addresses are 20 bytes long and uint160 is also 20 bytes long
            address funder = address(i);
            //vm.deal(funder, SEND_VALUE);
            //vm.prank(funder);
            hoax(funder, SEND_VALUE); // hoax is a combination of vm.deal and vm.prank and gives the address some ETH and also changes the msg.sender of the next tx to that address
            fundMe.fund{value: SEND_VALUE}();
        }
        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        // Act
        vm.startPrank(fundMe.getOwner());
        fundMe.withdraw();
        vm.stopPrank();
        // Assert
        uint256 endingOwnerBalance = fundMe.getOwner().balance;
        uint256 endingFundMeBalance = address(fundMe).balance;
        assertEq(endingFundMeBalance, 0);
        assertEq(
            startingOwnerBalance + startingFundMeBalance,
            endingOwnerBalance
        );
    }
}