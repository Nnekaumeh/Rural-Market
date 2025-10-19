# Decentralized Agricultural Cooperative Smart Contract

## Overview

The Decentralized Agricultural Cooperative Smart Contract is a blockchain-based system designed to facilitate collaborative urban farming initiatives. This contract enables members to pool resources, create and manage farming projects, track individual contributions, distribute profits proportionally based on investment, and participate in democratic governance through proposals and voting mechanisms.

## Contract Purpose

This smart contract addresses the need for transparent, trustless coordination among agricultural cooperatives by providing:

- Member enrollment and management with equity tracking
- Farming project creation with funding goal management
- Individual investment recording and profit sharing calculations
- Revenue tracking and automated profit distribution
- Democratic governance through proposal creation and weighted voting
- Treasury management for cooperative funds

## Key Features

### Member Management

Members can be enrolled into the cooperative with an initial equity stake. The system tracks member contributions, membership dates, and active status. Members maintain voting power proportional to their equity shares, with a maximum individual share percentage limit of 40% to prevent concentration of power.

### Project Management

Active members can initiate new farming projects by specifying investment targets, projected returns, and project duration. Projects progress through funding phases where members contribute capital. Once the required investment amount is collected, projects transition to active status where managers can report revenue from farming operations.

### Investment and Contribution Tracking

The contract records each member's investments in specific projects, enabling accurate calculation of profit shares. Member contributions are tracked both individually per project and as cumulative totals across all projects.

### Revenue and Profit Distribution

Project managers can report revenue from farming operations. The contract maintains a revenue tracking system that records total accumulated revenue and distribution history. Profits can be distributed to contributors based on their proportional investment in each project.

### Governance System

The cooperative employs a proposal-based governance model where active members can create proposals for various governance decisions including member additions, member removals, fund allocations, and policy changes. Voting is weighted by member equity shares, and voting periods last approximately one week (1008 blocks). Members cannot vote multiple times on the same proposal.

## Contract Architecture

### Data Structures

The contract uses five primary data mappings to maintain state:

Member profiles store equity shares, total contribution amounts, membership dates, and active status for each member. Farming projects contain project metadata including title, description, investment requirements, funding status, and manager information. Project revenue tracking records accumulated revenue, distribution history, and last distribution dates. Member project investments record individual contribution amounts and timestamps. Governance proposals track proposal details, vote counts, voting deadlines, and execution status. Voting registry prevents duplicate voting and tracks member voting preferences.

### Global Variables

Five data variables track cooperative-wide metrics: upcoming project identifier for new project assignments, upcoming proposal identifier for new proposal assignments, current total active members, current total equity shares across all members, and cooperative treasury balance.

### Constants

The contract defines error constants for validation failures, system configuration constants for operational limits, and the maximum uint value for overflow prevention calculations.

## Function Categories

### Member Functions

enroll-member-in-cooperative: Adds a new member with initial equity shares
deactivate-member-from-cooperative: Removes an active member from cooperative operations

### Project Functions

initiate-new-farming-project: Creates a new project with funding goals
contribute-funds-to-farming-project: Records member investments in projects

### Revenue and Distribution Functions

record-farming-project-revenue: Logs revenue from project operations
execute-project-profit-distribution: Calculates and marks profits for distribution
compute-member-profit-entitlement-percentage: Calculates profit share percentages

### Governance Functions

create-governance-proposal: Creates proposals for cooperative decisions
cast-member-vote-on-proposal: Records member votes on proposals

### Query Functions

query-member-profile-details: Retrieves member information
query-farming-project-details: Retrieves project information
query-project-revenue-tracking-details: Retrieves revenue history
query-member-investment-in-project: Retrieves specific investment records
query-governance-proposal-details: Retrieves proposal information
query-cooperative-system-statistics: Retrieves aggregate cooperative metrics
check-member-has-active-voting-rights: Verifies member voting eligibility
query-proposal-total-voting-participation: Calculates total votes on proposals

## System Parameters

- Minimum cooperative members required: 3
- Maximum individual share percentage: 40%
- Voting period duration: 1008 blocks (approximately 1 week)
- Maximum project duration: 52560 blocks (approximately 1 year)

## Security Considerations

The contract implements several security measures including input validation for string lengths, integer overflow prevention through explicit boundary checks, member authorization verification, voting period enforcement, and duplicate voting prevention.

Only the contract deployer can deactivate members. Only project managers can record revenue and initiate distributions. Only active members can create proposals, vote, or contribute to projects. All monetary operations include overflow prevention checks against the maximum uint value.

## Error Handling

The contract defines 15 distinct error states covering unauthorized access, member existence issues, invalid amounts, project status problems, invalid voting states, and input validation failures. Each operation validates prerequisites and returns appropriate error codes when operations cannot be completed.

## Usage Workflow

1. Cooperative deployer enrolls initial members with equity stakes
2. Active members create farming projects with investment targets
3. Members contribute funds to projects during the funding phase
4. Once fully funded, projects transition to active status
5. Project managers report revenue from farming operations
6. Managers can distribute accumulated profits to project contributors
7. Members participate in governance through proposals and voting
8. Governance outcomes can result in membership changes or fund allocations

## Technical Specifications

Language: Clarity
Blockchain: Stacks
Variable Naming: kebab-case for all variables and functions
Error Constants: ERR- prefix with kebab-case format
Data Type Safety: All operations include overflow prevention
Access Control: Role-based authorization on sensitive operations