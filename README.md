# SkillShare - Freelancer Credential Verification Platform

SkillShare is a decentralized platform built on Clarity that enables freelancers to establish verified credentials through peer review and skill endorsement. Professionals showcase portfolio work, receive community validation, and earn tokens for contributing to the ecosystem.

## Features

- **Professional Registration**: Freelancers register with specialized skills across design, development, and marketing
- **Portfolio Submission**: Upload work samples secured with cryptographic hashes
- **Peer Review System**: Community members review portfolio pieces and provide feedback
- **Skill Endorsements**: Verified professionals endorse work quality at different levels
- **Quality Ratings**: 1-5 star rating system with aggregated scores
- **Token Incentives**: Earn SHR tokens for reviews, endorsements, and excellence achievements
- **Reputation Tracking**: Build verifiable professional reputation on-chain

## Smart Contract Functions

### Public Functions
- `register-freelancer`: Create freelancer profile
- `update-freelancer`: Modify profile information
- `submit-portfolio`: Add new work to portfolio
- `review-portfolio`: Evaluate peer portfolio submissions
- `endorse-skill`: Confirm skill mastery
- `rate-work-quality`: Provide quality assessment

### Read-Only Functions
- `get-freelancer-info`: Retrieve professional profile
- `get-portfolio`: View portfolio project details
- `get-portfolio-review`: Check review status
- `get-skill-endorsement`: View endorsement records
- `get-quality-rating`: Retrieve rating data
- `get-total-portfolios`: Count all submissions

## Rewards Structure

- Review Completion: 5 SHR tokens
- Skill Endorsement: 15 SHR × endorsement level
- Excellence Achievement: 30 SHR tokens
- Mastery Certification: 50 SHR tokens