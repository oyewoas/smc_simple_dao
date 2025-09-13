// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {DaoToken} from "./DaoToken.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract SimpleDao is ReentrancyGuard {
    using SafeERC20 for IERC20;

    enum ProposalState {
        NONE,
        VOTE_FOR,
        VOTE_AGAINST
    }

    struct Proposal {
        uint256 id;
        string description;
        address recipient;
        uint256 amount;
        uint256 deadline;
        address[] voters;
        mapping(address => ProposalState) votes;
        mapping(address => string) comments;
        bool executed;
    }

    // state variables
    uint256 constant PROPOSAL_DURATION = 21600; // 6 hours

    mapping(uint256 => Proposal) public proposals;
    mapping(address => bool) public isMember;
    uint256 public proposalCount;

    IERC20 public immutable daoToken;
    address public immutable admin;

    event ProposalCreated(uint256 id, string description, uint256 deadline);
    event Voted(uint256 id, address indexed voter, ProposalState state, string comment);
    event ProposalFulfilled(uint256 id, string description, address recipient, uint256 amount);
    event MemberAdded(address member);

    // Error

    error InsufficientBalance(uint256 available, uint256 required);
    error TransferFailed(address to, uint256 amount);
    error NotAdmin(address caller);
    error NotMember(address caller);
    error AlreadyMember(address member);
    error ProposalNotFound(uint256 id);
    error ProposalAlreadyExecuted(uint256 id);
    error ProposalDeadlinePassed(uint256 deadline);
    error ProposalDeadlineNotPassed(uint256 deadline);
    error ProposalRejected(uint256 id);
    error AlreadyVoted(address voter, uint256 proposalId);
    error InvalidProposalState(ProposalState state);

    constructor(address _tokenAddress) {
        daoToken = IERC20(_tokenAddress);
        admin = msg.sender;
    }

    function addMember(address _member) external {
        if (msg.sender != admin) revert NotAdmin(msg.sender);
        if (isMember[_member]) revert AlreadyMember(_member);
        isMember[_member] = true;
        emit MemberAdded(_member);
    }

    function createProposal(address _recipient, uint256 amount, string memory _description) external {
        if (!isMember[msg.sender]) revert NotMember(msg.sender);

        proposalCount++;
        Proposal storage _newProposal = proposals[proposalCount];

        _newProposal.id = proposalCount;
        _newProposal.description = _description;
        _newProposal.amount = amount;
        _newProposal.recipient = _recipient;
        _newProposal.deadline = block.timestamp + PROPOSAL_DURATION;

        emit ProposalCreated(proposalCount, _description, _newProposal.deadline);
    }

    function getProposal(uint256 id)
        external
        view
        returns (address, uint256, string memory, uint256, bool, address[] memory)
    {
        Proposal storage _proposal = proposals[id];
        return (
            _proposal.recipient,
            _proposal.amount,
            _proposal.description,
            _proposal.deadline,
            _proposal.executed,
            _proposal.voters
        );
    }

    function getUserVoteInProposal(uint256 id, address voter)
        external
        view
        returns (ProposalState state, string memory comment)
    {
        Proposal storage _proposal = proposals[id];
        return (_proposal.votes[voter], _proposal.comments[voter]);
    }

    function vote(uint256 id, ProposalState state, string memory comment) external nonReentrant {
        if (!isMember[msg.sender]) revert NotMember(msg.sender);
        if (block.timestamp >= proposals[id].deadline) {
            revert ProposalDeadlinePassed(proposals[id].deadline);
        }
        if (proposals[id].votes[msg.sender] != ProposalState.NONE) {
            revert AlreadyVoted(msg.sender, id);
        }
        if (state != ProposalState.VOTE_FOR && state != ProposalState.VOTE_AGAINST) revert InvalidProposalState(state);

        proposals[id].votes[msg.sender] = state;
        proposals[id].comments[msg.sender] = comment;
        proposals[id].voters.push(msg.sender);

        emit Voted(id, msg.sender, state, comment);
    }

    function fulfillProposal(uint256 id) external nonReentrant {
        Proposal storage pr = proposals[id];
        if (pr.id == 0) revert ProposalNotFound(id);
        if (block.timestamp <= pr.deadline) {
            revert ProposalDeadlineNotPassed(pr.deadline);
        }
        if (pr.executed) revert ProposalAlreadyExecuted(id);

        uint256 forVotes = 0;
        uint256 againstVotes = 0;
        for (uint256 i = 0; i < pr.voters.length; i++) {
            if (pr.votes[pr.voters[i]] == ProposalState.VOTE_FOR) {
                forVotes++;
            } else if (pr.votes[pr.voters[i]] == ProposalState.VOTE_AGAINST) {
                againstVotes++;
            }
        }
        require(forVotes > againstVotes, "Proposal rejected");
        if (daoToken.balanceOf(address(this)) < pr.amount) {
            revert InsufficientBalance(daoToken.balanceOf(address(this)), pr.amount);
        }
        pr.executed = true;

        daoToken.safeTransfer(pr.recipient, pr.amount);

        emit ProposalFulfilled(id, pr.description, pr.recipient, pr.amount);
    }
}
