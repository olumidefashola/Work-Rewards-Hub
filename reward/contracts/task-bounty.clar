;; Work Rewards Hub - Remote Work Incentive Platform
;; A smart contract for managing remote work tasks with milestone-based payments and performance tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u1400))
(define-constant err-not-found (err u1401))
(define-constant err-already-claimed (err u1402))
(define-constant err-not-assigned (err u1403))
(define-constant err-milestone-incomplete (err u1404))
(define-constant err-already-approved (err u1405))
(define-constant err-invalid-parameters (err u1406))
(define-constant err-deadline-passed (err u1407))
(define-constant err-insufficient-funds (err u1408))

;; Data Variables
(define-data-var task-nonce uint u0)
(define-data-var milestone-nonce uint u0)

;; Task Status
(define-constant status-open u1)
(define-constant status-assigned u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-paid u5)

;; Milestone Status
(define-constant milestone-pending u1)
(define-constant milestone-submitted u2)
(define-constant milestone-approved u3)
(define-constant milestone-rejected u4)

;; Data Maps
(define-map tasks
    uint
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
)

(define-map milestones
    uint
    {
        task-id: uint,
        description: (string-ascii 256),
        reward-percentage: uint,
        status: uint,
        submitted-at: (optional uint),
        approved-at: (optional uint),
        deliverable-url: (optional (string-ascii 256))
    }
)

(define-map task-milestones
    uint
    (list 10 uint)
)

(define-map worker-tasks
    principal
    (list 50 uint)
)

(define-map employer-tasks
    principal
    (list 100 uint)
)

(define-map worker-earnings
    principal
    {
        total-earned: uint,
        tasks-completed: uint,
        current-tasks: uint,
        rating-sum: uint,
        rating-count: uint
    }
)

;; Private Functions
(define-private (calculate-average-rating (sum uint) (count uint))
    (if (> count u0)
        (/ sum count)
        u0
    )
)

;; Public Functions
(define-public (create-task
    (title (string-ascii 128))
    (description (string-ascii 512))
    (total-reward uint)
    (deadline uint)
)
    (let
        (
            (task-id (var-get task-nonce))
            (employer-task-list (default-to (list) (map-get? employer-tasks tx-sender)))
        )
        (asserts! (> total-reward u0) err-invalid-parameters)
        (asserts! (> deadline stacks-block-height) err-invalid-parameters)
        
        (map-set tasks task-id
            {
                employer: tx-sender,
                worker: none,
                title: title,
                description: description,
                total-reward: total-reward,
                deadline: deadline,
                created-at: stacks-block-height,
                status: status-open,
                milestone-count: u0
            }
        )
        
        (map-set employer-tasks tx-sender (unwrap-panic (as-max-len? (append employer-task-list task-id) u100)))
        (var-set task-nonce (+ task-id u1))
        (ok task-id)
    )
)

(define-public (add-milestone (task-id uint) (description (string-ascii 256)) (reward-percentage uint))
    (let
        (
            (task (unwrap! (map-get? tasks task-id) err-not-found))
            (milestone-id (var-get milestone-nonce))
            (task-milestone-list (default-to (list) (map-get? task-milestones task-id)))
        )
        (asserts! (is-eq tx-sender (get employer task)) err-owner-only)
        (asserts! (is-eq (get status task) status-open) err-already-approved)
        
        (map-set milestones milestone-id
            {
                task-id: task-id,
                description: description,
                reward-percentage: reward-percentage,
                status: milestone-pending,
                submitted-at: none,
                approved-at: none,
                deliverable-url: none
            }
        )
        
        (map-set tasks task-id (merge task { milestone-count: (+ (get milestone-count task) u1) }))
        (map-set task-milestones task-id (unwrap-panic (as-max-len? (append task-milestone-list milestone-id) u10)))
        (var-set milestone-nonce (+ milestone-id u1))
        (ok milestone-id)
    )
)

(define-public (assign-worker (task-id uint) (worker principal))
    (let
        (
            (task (unwrap! (map-get? tasks task-id) err-not-found))
            (worker-task-list (default-to (list) (map-get? worker-tasks worker)))
            (worker-stats (default-to { total-earned: u0, tasks-completed: u0, current-tasks: u0, rating-sum: u0, rating-count: u0 }
                                      (map-get? worker-earnings worker)))
        )
        (asserts! (is-eq tx-sender (get employer task)) err-owner-only)
        (asserts! (is-eq (get status task) status-open) err-already-approved)
        
        (map-set tasks task-id (merge task { worker: (some worker), status: status-assigned }))
        (map-set worker-tasks worker (unwrap-panic (as-max-len? (append worker-task-list task-id) u50)))
        (map-set worker-earnings worker (merge worker-stats { current-tasks: (+ (get current-tasks worker-stats) u1) }))
        (ok true)
    )
)

(define-public (submit-milestone (milestone-id uint) (deliverable-url (string-ascii 256)))
    (let
        (
            (milestone (unwrap! (map-get? milestones milestone-id) err-not-found))
            (task (unwrap! (map-get? tasks (get task-id milestone)) err-not-found))
        )
        (asserts! (is-eq (some tx-sender) (get worker task)) err-not-assigned)
        (asserts! (is-eq (get status milestone) milestone-pending) err-already-approved)
        
        (map-set milestones milestone-id
            (merge milestone 
                {
                    status: milestone-submitted,
                    submitted-at: (some stacks-block-height),
                    deliverable-url: (some deliverable-url)
                }
            )
        )
        (ok true)
    )
)

(define-public (approve-milestone (milestone-id uint))
    (let
        (
            (milestone (unwrap! (map-get? milestones milestone-id) err-not-found))
            (task (unwrap! (map-get? tasks (get task-id milestone)) err-not-found))
            (worker (unwrap! (get worker task) err-not-assigned))
            (reward-amount (/ (* (get total-reward task) (get reward-percentage milestone)) u100))
            (worker-stats (unwrap! (map-get? worker-earnings worker) err-not-found))
        )
        (asserts! (is-eq tx-sender (get employer task)) err-owner-only)
        (asserts! (is-eq (get status milestone) milestone-submitted) err-milestone-incomplete)
        
        (map-set milestones milestone-id
            (merge milestone { status: milestone-approved, approved-at: (some stacks-block-height) })
        )
        
        (map-set worker-earnings worker
            (merge worker-stats { total-earned: (+ (get total-earned worker-stats) reward-amount) })
        )
        (ok reward-amount)
    )
)

(define-public (complete-task (task-id uint) (worker-rating uint))
    (let
        (
            (task (unwrap! (map-get? tasks task-id) err-not-found))
            (worker (unwrap! (get worker task) err-not-assigned))
            (worker-stats (unwrap! (map-get? worker-earnings worker) err-not-found))
        )
        (asserts! (is-eq tx-sender (get employer task)) err-owner-only)
        (asserts! (is-eq (get status task) status-assigned) err-already-approved)
        
        (map-set tasks task-id (merge task { status: status-completed }))
        (map-set worker-earnings worker
            (merge worker-stats
                {
                    tasks-completed: (+ (get tasks-completed worker-stats) u1),
                    current-tasks: (- (get current-tasks worker-stats) u1),
                    rating-sum: (+ (get rating-sum worker-stats) worker-rating),
                    rating-count: (+ (get rating-count worker-stats) u1)
                }
            )
        )
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-task-info (task-id uint))
    (map-get? tasks task-id)
)

(define-read-only (get-milestone-info (milestone-id uint))
    (map-get? milestones milestone-id)
)

(define-read-only (get-task-milestones (task-id uint))
    (map-get? task-milestones task-id)
)

(define-read-only (get-worker-tasks (worker principal))
    (map-get? worker-tasks worker)
)

(define-read-only (get-worker-stats (worker principal))
    (map-get? worker-earnings worker)
)

(define-read-only (get-worker-rating (worker principal))
    (match (map-get? worker-earnings worker)
        stats (ok (calculate-average-rating (get rating-sum stats) (get rating-count stats)))
        (ok u0)
    )
)

(define-read-only (get-employer-tasks (employer principal))
    (map-get? employer-tasks employer)
)
