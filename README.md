# Scalable Multiplayer Game Platform- AWS DevOps

Scalable game backend built with microservices & deployed on AWS ECS Fargate.

### Microservices (4)
1. Auth Service - JWT Authentication (bcrypt, jsonwebtoken)
2. Wallet Service - User balance & funds
3. Transaction Service - Deposits, withdrawals
4. Game Service - Core game logic

### Architecture
![Architecture Diagram](architecture.png)

# Game Microservices API
- API Gateway as entry point
- Dockerized services deployed on AWS ECS Fargate
- Load Balanced with ALB (Application Load Balancer)
- Infrastructure as Code with Terraform (main.tf)
- Auto Scaling, Health Checks, Service Discovery
- DynamoDB for data storage

### Tech Stack
Node.js, Express, Docker, AWS ECS Fargate, ALB, API Gateway, DynamoDB, Terraform, JWT

### How to Run Locally
npm start in each service
API runs at http://localhost:3000

### API Endpoints
POST /api/auth/register
POST /api/auth/login
GET /api/wallet/balance
POST /api/transaction/deposit
GET /api/game/play

### Author
Junimose - github.com/Junimose