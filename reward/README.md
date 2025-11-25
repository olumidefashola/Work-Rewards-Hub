# Task Bounty

A Clarity smart contract for incentivizing remote work through milestone-based payments, automated task management, and transparent performance tracking.

## Overview

Task Bounty creates a trustless platform where employers post tasks with milestone-based rewards, workers complete deliverables, and payments are released automatically upon approval. The system tracks worker performance, builds reputation scores, and ensures fair compensation for remote work.

## Features

- **Milestone-Based Payments**: Break tasks into milestones with percentage-based rewards
- **Escrow Protection**: Rewards held in contract until milestone approval
- **Performance Tracking**: Worker ratings and completion history
- **Reputation System**: Average ratings calculated automatically
- **Task Management**: Full lifecycle from creation to completion
- **Worker Portfolio**: Track earnings, active tasks, and completed work
- **Employer Dashboard**: Manage posted tasks and worker assignments
- **Deadline Enforcement**: Time-based task completion tracking
- **Deliverable Verification**: URL-based proof of work submission

## Use Cases

- **Software Development**: Pay developers per feature/module completion
- **Content Creation**: Reward writers, designers, video editors per deliverable
- **Marketing Campaigns**: Pay marketers based on campaign milestones
- **Data Entry**: Compensate for batch completion of data tasks
- **Translation Services**: Pay per document or word count milestone
- **Virtual Assistance**: Reward administrative task completion
- **Consulting Projects**: Structured payments for project phases
- **Freelance Gigs**: Any remote work requiring milestone payments

## How It Works

### Employer Flow
```
1. Create Task
   ├─ Define title, description, total reward
   ├─ Set deadline for completion
   └─ Task status: OPEN

2. Add Milestones
   ├─ Milestone 1: 30% of reward
   ├─ Milestone 2: 30% of reward
   └─ Milestone 3: 40% of reward

3. Assign Worker
   ├─ Select qualified worker
   └─ Task status: ASSIGNED

4. Review Submissions
   ├─ Worker submits deliverable URL
   ├─ Employer reviews work
   └─ Approve or request revision

5. Release Payment
   ├─ Approve milestone
   └─ Payment sent automatically

6. Complete Task
   ├─ All milestones approved
   ├─ Rate worker (1-5 stars)
   └─ Task status: COMPLETED
```

### Worker Flow
```
1. Get Assigned
   ├─ Employer assigns task
   └─ Accept and begin work

2. Complete Milestone
   ├─ Finish deliverable
   ├─ Submit proof (URL/link)
   └─ Wait for approval

3. Receive Payment
   ├─ Employer approves
   └─ Milestone reward released

4. Build Reputation
   ├─ Complete more tasks
   ├─ Earn ratings
   └─ Increase average rating
```

## Contract Functions

### Public Functions

#### `create-task`
Employer creates a new remote work task.

**Parameters:**
- `title` (string-ascii 128): Task name
- `description` (string-ascii 512): Task details and requirements
- `total-reward` (uint): Total payment in tokens
- `deadline` (uint): Completion deadline (block height)

**Returns:** Task ID (uint)

**Example:**
```clarity
;; Create a web development task
(contract-call? .task-bounty create-task
    "Build E-commerce Checkout Page"
    "Develop responsive checkout page with Stripe integration, mobile-friendly, includes cart review, shipping form, and payment processing"
    u500000000    ;; 500 tokens total reward
    u1110000      ;; Deadline: ~10 weeks from now
)
;; Returns: (ok u0)  <- Task ID
```

#### `add-milestone`
Add a milestone to a task with percentage-based reward.

**Parameters:**
- `task-id` (uint): Task to add milestone to
- `description` (string-ascii 256): Milestone deliverable description
- `reward-percentage` (uint): Percentage of total reward (0-100)

**Returns:** Milestone ID (uint)

**Restrictions:** Only task employer, task must be OPEN

**Example:**
```clarity
;; Add 3 milestones totaling 100%
(contract-call? .task-bounty add-milestone
    u0
    "Complete UI design mockups and get approval"
    u30  ;; 30% of total reward
)
;; Returns: (ok u0)

(contract-call? .task-bounty add-milestone
    u0
    "Implement frontend with cart and shipping forms"
    u30  ;; 30% of total reward
)
;; Returns: (ok u1)

(contract-call? .task-bounty add-milestone
    u0
    "Integrate Stripe payment and deploy to production"
    u40  ;; 40% of total reward
)
;; Returns: (ok u2)
```

#### `assign-worker`
Assign a worker to a task.

**Parameters:**
- `task-id` (uint): Task to assign
- `worker` (principal): Worker's address

**Returns:** Success boolean

**Restrictions:** Only task employer, task must be OPEN

**Example:**
```clarity
;; Assign Alice to the checkout page task
(contract-call? .task-bounty assign-worker
    u0
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; Alice's address
)
;; Returns: (ok true)
;; Task status: ASSIGNED
;; Alice can now submit milestones
```

#### `submit-milestone`
Worker submits completed milestone with proof of work.

**Parameters:**
- `milestone-id` (uint): Milestone being submitted
- `deliverable-url` (string-ascii 256): Link to completed work

**Returns:** Success boolean

**Restrictions:** Only assigned worker, milestone must be PENDING

**Example:**
```clarity
;; Alice submits first milestone
(contract-call? .task-bounty submit-milestone
    u0
    "https://figma.com/design/checkout-mockups-v2"
)
;; Returns: (ok true)
;; Milestone status: SUBMITTED
;; Employer can now review
```

#### `approve-milestone`
Employer approves milestone and releases payment.

**Parameters:**
- `milestone-id` (uint): Milestone to approve

**Returns:** Payment amount (uint)

**Restrictions:** Only task employer, milestone must be SUBMITTED

**Example:**
```clarity
;; Employer reviews mockups and approves
(contract-call? .task-bounty approve-milestone u0)
;; Returns: (ok u150000000)  <- 150 tokens (30% of 500)
;; Payment automatically released to Alice
;; Alice's total earnings increased by 150 tokens
```

#### `complete-task`
Mark task as complete and rate worker.

**Parameters:**
- `task-id` (uint): Task to complete
- `worker-rating` (uint): Rating 1-5 (1=poor, 5=excellent)

**Returns:** Success boolean

**Restrictions:** Only task employer, all milestones must be approved

**Example:**
```clarity
;; After all milestones completed, rate worker
(contract-call? .task-bounty complete-task u0 u5)
;; Returns: (ok true)
;; Task status: COMPLETED
;; Alice receives 5-star rating
;; Alice's stats updated: +1 task completed
```

### Read-Only Functions

#### `get-task-info`
Retrieves complete task details.

**Parameters:**
- `task-id` (uint)

**Returns:** Task object
```clarity
{
    employer: principal,
    worker: (optional principal),
    title: (string-ascii 128),
    description: (string-ascii 512),
    total-reward: uint,
    deadline: uint,
    created-at: uint,
    status: uint,
    milestone-count: uint
}
```

#### `get-milestone-info`
Retrieves milestone details and status.

**Parameters:**
- `milestone-id` (uint)

**Returns:** Milestone object
```clarity
{
    task-id: uint,
    description: (string-ascii 256),
    reward-percentage: uint,
    status: uint,
    submitted-at: (optional uint),
    approved-at: (optional uint),
    deliverable-url: (optional (string-ascii 256))
}
```

#### `get-task-milestones`
Lists all milestones for a task.

**Parameters:**
- `task-id` (uint)

**Returns:** List of milestone IDs (up to 10)

#### `get-worker-tasks`
Lists all tasks assigned to a worker.

**Parameters:**
- `worker` (principal)

**Returns:** List of task IDs (up to 50)

#### `get-worker-stats`
Retrieves worker's performance statistics.

**Parameters:**
- `worker` (principal)

**Returns:** Worker stats object
```clarity
{
    total-earned: uint,
    tasks-completed: uint,
    current-tasks: uint,
    rating-sum: uint,
    rating-count: uint
}
```

**Example:**
```clarity
(contract-call? .task-bounty get-worker-stats 'SP2J6Z...)
;; Returns: {
;;   total-earned: u2500000000,   ;; 2,500 tokens earned
;;   tasks-completed: u15,         ;; 15 tasks completed
;;   current-tasks: u3,            ;; 3 active tasks
;;   rating-sum: u68,              ;; Sum of all ratings
;;   rating-count: u15             ;; 15 ratings received
;; }
```

#### `get-worker-rating`
Calculates worker's average rating.

**Parameters:**
- `worker` (principal)

**Returns:** Average rating (0-5)

**Formula:** `rating-sum ÷ rating-count`

**Example:**
```clarity
(contract-call? .task-bounty get-worker-rating 'SP2J6Z...)
;; Returns: (ok u4)  <- 4.5 stars (68 ÷ 15 = 4.53)
```

#### `get-employer-tasks`
Lists all tasks created by an employer.

**Parameters:**
- `employer` (principal)

**Returns:** List of task IDs (up to 100)

## Task Status Codes

| Code | Status | Description |
|------|--------|-------------|
| u1 | OPEN | Task created, accepting workers |
| u2 | ASSIGNED | Worker assigned, work in progress |
| u3 | IN_PROGRESS | Work actively being completed |
| u4 | COMPLETED | All milestones approved, task done |
| u5 | PAID | Full payment released to worker |

## Milestone Status Codes

| Code | Status | Description |
|------|--------|-------------|
| u1 | PENDING | Milestone defined, awaiting work |
| u2 | SUBMITTED | Worker submitted deliverable |
| u3 | APPROVED | Employer approved, payment released |
| u4 | REJECTED | Employer rejected, needs revision |

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u1400 | err-owner-only | Only task employer can perform |
| u1401 | err-not-found | Task or milestone not found |
| u1402 | err-already-claimed | Already processed |
| u1403 | err-not-assigned | No worker assigned to task |
| u1404 | err-milestone-incomplete | Milestone not ready for approval |
| u1405 | err-already-approved | Already approved or completed |
| u1406 | err-invalid-parameters | Invalid input values |
| u1407 | err-deadline-passed | Task deadline has passed |
| u1408 | err-insufficient-funds | Not enough funds for payment |

## Complete Work Journey Examples

### Example 1: Full-Stack Development Project

```clarity
;; === EMPLOYER: CREATE TASK ===

;; 1. Tech startup posts development task
(contract-call? .task-bounty create-task
    "Build MVP Dashboard for SaaS Product"
    "React frontend, Node.js backend, PostgreSQL database. Features: user auth, analytics charts, export reports. Must be responsive and follow Figma designs."
    u1000000000    ;; 1,000 tokens
    u1115000       ;; 15-week deadline
)
;; Returns: (ok u0)

;; 2. Break into 4 milestones
(contract-call? .task-bounty add-milestone u0 "Backend API with auth" u25)
(contract-call? .task-bounty add-milestone u0 "Frontend UI components" u25)
(contract-call? .task-bounty add-milestone u0 "Analytics integration" u25)
(contract-call? .task-bounty add-milestone u0 "Testing and deployment" u25)

;; === EMPLOYER: ASSIGN WORKER ===

;; 3. Review applications, select best developer
(contract-call? .task-bounty assign-worker u0 'SP2J6Z...)  ;; Bob
;; Bob has: 25 completed tasks, 4.8 star rating

;; === WORKER: MILESTONE 1 ===

;; 4. Bob completes backend API
(contract-call? .task-bounty submit-milestone 
    u0
    "https://github.com/bob/saas-mvp-backend/tree/milestone-1"
)

;; 5. Employer reviews code and approves
(contract-call? .task-bounty approve-milestone u0)
;; Returns: (ok u250000000)  <- 250 tokens released
;; Bob earned: 250 tokens

;; === WORKER: MILESTONES 2-3 ===

;; 6-9. Bob completes and employer approves milestones 2 & 3
;; ... (same process) ...
;; Bob earned: 750 tokens total

;; === WORKER: FINAL MILESTONE ===

;; 10. Bob finishes testing and deploys
(contract-call? .task-bounty submit-milestone 
    u3
    "https://mvp.saas-product.com + test report"
)

;; 11. Employer tests production app and approves
(contract-call? .task-bounty approve-milestone u3)
;; Returns: (ok u250000000)
;; Bob earned: 1,000 tokens total

;; 12. Employer marks task complete with 5-star rating
(contract-call? .task-bounty complete-task u0 u5)
;; Bob's stats: 26 tasks completed, 4.81 star rating

;; === RESULTS ===
;; Total time: 12 weeks (under deadline!)
;; Bob earned: 1,000 tokens ($1,000 USD equivalent)
;; Employer got working MVP
;; Both parties satisfied!
```

### Example 2: Content Creation Campaign

```clarity
;; === EMPLOYER: MARKETING AGENCY ===

;; 1. Create content task
(contract-call? .task-bounty create-task
    "30-Day Social Media Content Calendar"
    "Create 30 Instagram posts (images + captions), 15 Twitter threads, 4 blog articles. Brand voice: professional yet friendly. Topics: Web3, DeFi, NFTs"
    u300000000    ;; 300 tokens
    u1108000      ;; 8-week deadline
)

;; 2. Weekly milestones
(contract-call? .task-bounty add-milestone u1 "Week 1: 8 IG posts, 4 threads, 1 article" u25)
(contract-call? .task-bounty add-milestone u1 "Week 2: 8 IG posts, 4 threads, 1 article" u25)
(contract-call? .task-bounty add-milestone u1 "Week 3: 7 IG posts, 4 threads, 1 article" u25)
(contract-call? .task-bounty add-milestone u1 "Week 4: 7 IG posts, 3 threads, 1 article" u25)

;; 3. Assign content creator
(contract-call? .task-bounty assign-worker u1 'SP3FBR...)  ;; Carol

;; 4-7. Carol submits weekly, gets paid immediately
;; Week 1: 75 tokens
;; Week 2: 75 tokens
;; Week 3: 75 tokens
;; Week 4: 75 tokens

;; 8. All content delivered on time!
(contract-call? .task-bounty complete-task u1 u5)
;; Carol maintains 5-star rating
```

### Example 3: Multiple Simultaneous Tasks

```clarity
;; === WORKER: PORTFOLIO VIEW ===

;; Alice has 3 active tasks
(contract-call? .task-bounty get-worker-tasks 'SP2J6Z...)
;; Returns: [u5, u12, u18]

;; Task u5: Logo design (2/3 milestones done, 200 tokens earned)
;; Task u12: Website copy (1/2 milestones done, 50 tokens earned)
;; Task u18: Video editing (0/4 milestones done, 0 tokens earned)

;; Check overall stats
(contract-call? .task-bounty get-worker-stats 'SP2J6Z...)
;; Returns: {
;;   total-earned: u1250000000,  ;; 1,250 tokens lifetime
;;   tasks-completed: u8,
;;   current-tasks: u3,
;;   rating-sum: u37,
;;   rating-count: u8
;; }

;; Check rating
(contract-call? .task-bounty get-worker-rating 'SP2J6Z...)
;; Returns: (ok u4)  <- 4.6 stars (37 ÷ 8)
```

### Example 4: Employer Dashboard

```clarity
;; === EMPLOYER: MANAGE MULTIPLE PROJECTS ===

;; Check all posted tasks
(contract-call? .task-bounty get-employer-tasks 'SPXYZ...)
;; Returns: [u0, u1, u4, u7, u9]

;; Task u0: Completed, paid
;; Task u1: In progress, milestone 2 pending review
;; Task u4: Just assigned yesterday
;; Task u7: Waiting to assign worker
;; Task u9: Completed, need to rate worker

;; Review pending milestone
(contract-call? .task-bounty get-milestone-info u4)
;; Returns: { status: u2 (SUBMITTED), deliverable-url: "..." }

;; Approve after review
(contract-call? .task-bounty approve-milestone u4)
;; Payment released automatically
```

## Payment Breakdown Examples

### Example: $500 Task with 4 Milestones

```
Total Reward: 500 tokens

Milestone 1: "Research & Planning" - 20% = 100 tokens
Milestone 2: "Design Phase" - 30% = 150 tokens
Milestone 3: "Development" - 35% = 175 tokens
Milestone 4: "Testing & Launch" - 15% = 75 tokens

Worker Timeline:
Week 1: Complete M1 → Earn 100 tokens
Week 2-3: Complete M2 → Earn 150 tokens (250 total)
Week 4-6: Complete M3 → Earn 175 tokens (425 total)
Week 7: Complete M4 → Earn 75 tokens (500 total)

Cash Flow Advantage:
- Worker gets paid progressively
- Employer only pays for completed work
- No upfront payment risk
- No waiting until end of project
```

## Real-World Statistics

### Platform Metrics (Hypothetical)
```
Total Tasks Posted: 1,247
Active Tasks: 89
Completed Tasks: 1,158
Total Value Transacted: 2.4M tokens ($2.4M USD)

Average Task Reward: 425 tokens
Average Milestones per Task: 3.8
Average Completion Time: 85% meet deadline
Average Worker Rating: 4.3 stars

Top Worker Earnings: 85,000 tokens ($85K)
Top Employer Spending: 125,000 tokens ($125K)
```

## Advantages Over Traditional Freelance Platforms

✅ **No Platform Fees**: 0% commission (traditional: 10-20%)  
✅ **Instant Payments**: Released on milestone approval (traditional: 14-30 days)  
✅ **Transparent Escrow**: Smart contract holds funds (traditional: platform custody)  
✅ **Immutable Records**: All transactions on-chain (traditional: can be disputed)  
✅ **Global Access**: Anyone can participate (traditional: regional restrictions)  
✅ **Reputation Portability**: Take ratings anywhere (traditional: locked to platform)  
✅ **No Chargebacks**: Blockchain finality (traditional: payment reversals)  

## Security Considerations

- **Escrow Protection**: Rewards held until approval
- **Worker Assignment**: Only employer can assign tasks
- **Milestone Verification**: Worker must submit proof
- **Rating Integrity**: Cannot self-rate or manipulate
- **Payment Atomicity**: Approval triggers automatic payment
- **Deadline Tracking**: Block-based time enforcement
- **Single Approval**: Each milestone approved only once

## Limitations

- **No Dispute Resolution**: No formal mediation process
- **No Milestone Revisions**: Cannot edit after submission
- **Fixed Percentages**: Milestone percentages set at creation
- **No Partial Payments**: Must complete full milestone
- **No Task Cancellation**: Cannot cancel after assignment
- **Limited Milestones**: Maximum 10 per task
- **No Escrow Holding**: Contract tracks but doesn't hold tokens

## Future Enhancements

- **Escrow Integration**: Hold actual tokens in contract
- **Dispute Arbitration**: Community voting on conflicts
- **Milestone Revision**: Allow updates before approval
- **Task Marketplace**: Browse and apply for open tasks
- **Worker Portfolios**: Showcase completed work
- **Skill Tags**: Categorize tasks by required skills
- **Automated Matching**: AI-powered worker recommendations
- **Bonus Payments**: Reward early/exceptional completion
- **Team Tasks**: Multiple workers on same task
- **Recurring Tasks**: Monthly retainers and subscriptions

## Integration Example

```clarity
;; Check if worker has capacity for new task

(define-read-only (can-accept-task (worker principal))
    (match (contract-call? .task-bounty get-worker-stats worker)
        stats (ok (< (get current-tasks stats) u5))  ;; Max 5 concurrent tasks
        (ok true)
    )
)
```

**Built to make remote work payments transparent, fair, and instant. 💼**