// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test, console} from "forge-std/Test.sol";
import {SimpleDao} from "../src/SimpleDao.sol";
import {DeploySimpleDao} from "../script/DeploySimpleDao.s.sol";
import {TestToken} from "./mocks/TestToken.sol";

contract SimpleDaoTest is Test {
    SimpleDao public simpleDao;
    TestToken public token;
    DeploySimpleDao public deployer;

    address public admin = makeAddr("admin");
    address public member1 = makeAddr("member1");
    address public member2 = makeAddr("member2");
    address public nonMember = makeAddr("nonMember");

    function setUp() public {
        vm.startPrank(admin);
        token = new TestToken(1_000_000 ether);
        vm.warp(1_000_000); // set consistent start time
        simpleDao = new SimpleDao(address(token));
        vm.stopPrank();
    }

    function test_InitialState() public view {
        assertEq(simpleDao.admin(), admin);
        assertEq(simpleDao.proposalCount(), 0);
        assertEq(address(simpleDao.daoToken()), address(token));
    }

    function test_AddMember() public {
        vm.startPrank(admin);
        vm.expectEmit(true, true, true, true);
        emit SimpleDao.MemberAdded(member1);
        simpleDao.addMember(member1);
        assertEq(simpleDao.isMember(member1), true);
        vm.stopPrank();

        vm.prank(nonMember);
        vm.expectRevert(abi.encodeWithSelector(SimpleDao.NotAdmin.selector, nonMember));
        simpleDao.addMember(member2);
    }

    function test_CreateProposal() public {
        vm.startPrank(nonMember);
        vm.expectRevert(abi.encodeWithSelector(SimpleDao.NotMember.selector, nonMember));
        simpleDao.createProposal(member1, 100 ether, "First proposal");
        assertEq(simpleDao.proposalCount(), 0);
        vm.stopPrank();

        vm.startPrank(admin);
        simpleDao.addMember(member1);
        vm.stopPrank();

        vm.startPrank(member1);
        vm.expectEmit(true, true, true, true);
        emit SimpleDao.ProposalCreated(1, "First proposal", block.timestamp + 21600);
        simpleDao.createProposal(member1, 100 ether, "First proposal");
        assertEq(simpleDao.proposalCount(), 1);
        vm.stopPrank();
    }

    function test_VoteOnProposal() public {
        vm.startPrank(admin);
        simpleDao.addMember(member1);
        simpleDao.addMember(member2);
        vm.stopPrank();

        vm.startPrank(member1);
        simpleDao.createProposal(member1, 100 ether, "First proposal");
        vm.stopPrank();

        vm.startPrank(nonMember);
        vm.expectRevert(abi.encodeWithSelector(SimpleDao.NotMember.selector, nonMember));
        simpleDao.vote(1, SimpleDao.ProposalState.VOTE_FOR, "I like this");
        vm.stopPrank();

        vm.startPrank(member1);
        vm.expectEmit(true, true, true, true);
        emit SimpleDao.Voted(1, member1, SimpleDao.ProposalState.VOTE_FOR, "I like this");
        simpleDao.vote(1, SimpleDao.ProposalState.VOTE_FOR, "I like this");

        vm.expectRevert(abi.encodeWithSelector(SimpleDao.AlreadyVoted.selector, member1, 1));
        simpleDao.vote(1, SimpleDao.ProposalState.VOTE_FOR, "I like this");
        vm.stopPrank();

        vm.startPrank(member2);
        simpleDao.vote(1, SimpleDao.ProposalState.VOTE_AGAINST, "I don't like this");
        SimpleDao.ProposalState state;
        string memory comment;
        (state, comment) = simpleDao.getUserVoteInProposal(1, member2);
        assertEq(uint8(state), uint8(SimpleDao.ProposalState.VOTE_AGAINST));
        assertEq(keccak256(bytes(comment)), keccak256(bytes("I don't like this")));
        vm.stopPrank();

        vm.warp(block.timestamp + 22000); // move time forward to pass proposal deadline
        vm.prank(member2);
        vm.expectRevert(
            abi.encodeWithSelector(SimpleDao.ProposalDeadlinePassed.selector, block.timestamp - 22000 + 21600)
        );
        simpleDao.vote(1, SimpleDao.ProposalState.VOTE_FOR, "Too late now");
    }

    function test_FulfillProposal() public {
        vm.startPrank(admin);
        simpleDao.addMember(member1);
        simpleDao.addMember(member2);
        vm.stopPrank();

        vm.startPrank(member1);
        simpleDao.createProposal(member1, 100 ether, "First proposal");
        vm.stopPrank();

        vm.startPrank(member1);
        simpleDao.vote(1, SimpleDao.ProposalState.VOTE_FOR, "I like this");
        vm.stopPrank();

        vm.startPrank(member2);
        simpleDao.vote(1, SimpleDao.ProposalState.VOTE_FOR, "I also like this");
        vm.stopPrank();

        vm.warp(block.timestamp + 22000); // move time forward to pass proposal deadline

        uint256 member1InitialBalance = token.balanceOf(member1);
        vm.prank(member2);
        // test for error based on insufficient balance
        vm.expectRevert(abi.encodeWithSelector(SimpleDao.InsufficientBalance.selector, 0, 100 ether));
        simpleDao.fulfillProposal(1);
        // fund the DAO contract with some tokens
        vm.prank(admin);
        token.transfer(address(simpleDao), 500_000 ether);

        vm.expectEmit(true, true, true, true);
        emit SimpleDao.ProposalFulfilled(1, "First proposal", member1, 100 ether);

        simpleDao.fulfillProposal(1);
        uint256 member1FinalBalance = token.balanceOf(member1);
        assertEq(member1FinalBalance - member1InitialBalance, 100 ether);

        vm.prank(member2);
        vm.expectRevert(abi.encodeWithSelector(SimpleDao.ProposalAlreadyExecuted.selector, 1));
        simpleDao.fulfillProposal(1);
    }
}
