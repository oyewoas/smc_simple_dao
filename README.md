
# Simple DAO Project

This project implements a basic Decentralized Autonomous Organization (DAO) using Solidity smart contracts and the Foundry development toolkit.

## What is this project about?

The Simple DAO allows members to create proposals, vote on them, and execute decisions collectively. It uses a custom ERC20 token (`DaoToken`) for membership and voting rights. The DAO contract (`SimpleDao`) manages proposals, voting, and fund distribution based on the outcome of votes.


### Main Features

- **DAO Governance:** Members can create proposals to transfer funds, vote for or against, and add comments.
- **Voting System:** Each proposal has a deadline and tracks votes and comments from members.
- **Token-Based Membership:** Only holders of the DAO token can participate in governance.
- **Security:** Uses OpenZeppelin's ReentrancyGuard and SafeERC20 for secure token operations.

## Smart Contracts

- `DaoToken.sol`: ERC20 token contract for DAO membership and voting.
- `SimpleDao.sol`: Main DAO contract for proposals, voting, and execution.

## Getting Started

This project uses [Foundry](https://book.getfoundry.sh/) for development, testing, and deployment.


## Usage


### Build

```shell
forge build
```


### Test

```shell
forge test
```


### Format

```shell
forge fmt
```


### Gas Snapshots

```shell
forge snapshot
```



### Anvil (Local Node)

```shell
anvil
```


### Deploy Example

```shell
forge script script/DeploySimpleDao.s.sol --rpc-url <your_rpc_url> --private-key <your_private_key>
```


### Cast (Interact with Contracts)

```shell
cast <subcommand>
```


### Help

```shell
forge --help
anvil --help
cast --help
```
