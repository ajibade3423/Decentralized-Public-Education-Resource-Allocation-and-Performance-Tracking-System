;; School Resource Utilization Contract
;; Tracks how schools spend their budgets and allocate resources

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-INVALID-SCHOOL (err u301))
(define-constant ERR-INVALID-AMOUNT (err u302))
(define-constant ERR-INSUFFICIENT-BUDGET (err u303))
(define-constant ERR-INVALID-CATEGORY (err u304))

;; Resource Categories
(define-constant CATEGORY-INSTRUCTION u1)
(define-constant CATEGORY-FACILITIES u2)
(define-constant CATEGORY-TECHNOLOGY u3)
(define-constant CATEGORY-SUPPLIES u4)
(define-constant CATEGORY-TRANSPORTATION u5)
(define-constant CATEGORY-FOOD-SERVICE u6)
(define-constant CATEGORY-ADMINISTRATION u7)

;; Data Variables
(define-data-var fiscal-year uint u2024)

;; Data Maps
(define-map school-budgets
  { school-id: uint, fiscal-year: uint }
  {
    total-budget: uint,
    allocated-budget: uint,
    spent-budget: uint,
    remaining-budget: uint,
    last-updated: uint
  }
)

(define-map budget-allocations
  { school-id: uint, category: uint, fiscal-year: uint }
  {
    allocated-amount: uint,
    spent-amount: uint,
    remaining-amount: uint,
    utilization-rate: uint
  }
)

(define-map expenditures
  { school-id: uint, expenditure-id: uint }
  {
    category: uint,
    amount: uint,
    description: (string-ascii 100),
    vendor: (string-ascii 50),
    approved-by: principal,
    transaction-date: uint,
    fiscal-year: uint
  }
)

(define-map resource-requests
  { school-id: uint, request-id: uint }
  {
    category: uint,
    requested-amount: uint,
    justification: (string-ascii 200),
    status: uint, ;; 1=pending, 2=approved, 3=denied
    requested-by: principal,
    reviewed-by: (optional principal),
    request-date: uint
  }
)

(define-map authorized-principals
  { principal: principal }
  { school-id: uint, authorized: bool }
)

(define-map authorized-administrators
  { admin: principal }
  { authorized: bool }
)

;; Authorization Functions
(define-private (is-school-principal (user principal) (school-id uint))
  (let ((principal-data (map-get? authorized-principals { principal: user })))
    (match principal-data
      data (and (get authorized data) (is-eq (get school-id data) school-id))
      false
    )
  )
)

(define-private (is-system-admin (user principal))
  (or
    (is-eq user CONTRACT-OWNER)
    (default-to false (get authorized (map-get? authorized-administrators { admin: user })))
  )
)

;; Admin Functions
(define-public (add-principal (principal-addr principal) (school-id uint))
  (begin
    (asserts! (is-system-admin tx-sender) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-principals
      { principal: principal-addr }
      { school-id: school-id, authorized: true }
    ))
  )
)

(define-public (add-administrator (admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-administrators { admin: admin } { authorized: true }))
  )
)

;; Budget Management
(define-public (set-school-budget (school-id uint) (total-budget uint))
  (let ((current-year (var-get fiscal-year)))
    (asserts! (is-system-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> total-budget u0) ERR-INVALID-AMOUNT)

    (ok (map-set school-budgets
      { school-id: school-id, fiscal-year: current-year }
      {
        total-budget: total-budget,
        allocated-budget: u0,
        spent-budget: u0,
        remaining-budget: total-budget,
        last-updated: block-height
      }
    ))
  )
)

(define-public (allocate-budget (school-id uint) (category uint) (amount uint))
  (let (
    (current-year (var-get fiscal-year))
    (school-budget (unwrap! (map-get? school-budgets { school-id: school-id, fiscal-year: current-year }) ERR-INVALID-SCHOOL))
    (current-allocation (default-to
      { allocated-amount: u0, spent-amount: u0, remaining-amount: u0, utilization-rate: u0 }
      (map-get? budget-allocations { school-id: school-id, category: category, fiscal-year: current-year })
    ))
  )
    (asserts! (is-system-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= (+ (get allocated-budget school-budget) amount) (get total-budget school-budget)) ERR-INSUFFICIENT-BUDGET)

    ;; Update category allocation
    (map-set budget-allocations
      { school-id: school-id, category: category, fiscal-year: current-year }
      {
        allocated-amount: (+ (get allocated-amount current-allocation) amount),
        spent-amount: (get spent-amount current-allocation),
        remaining-amount: (+ (get remaining-amount current-allocation) amount),
        utilization-rate: u0
      }
    )

    ;; Update school budget totals
    (map-set school-budgets
      { school-id: school-id, fiscal-year: current-year }
      {
        total-budget: (get total-budget school-budget),
        allocated-budget: (+ (get allocated-budget school-budget) amount),
        spent-budget: (get spent-budget school-budget),
        remaining-budget: (- (get remaining-budget school-budget) amount),
        last-updated: block-height
      }
    )

    (ok true)
  )
)

;; Expenditure Tracking
(define-public (record-expenditure
  (school-id uint)
  (expenditure-id uint)
  (category uint)
  (amount uint)
  (description (string-ascii 100))
  (vendor (string-ascii 50))
)
  (let (
    (current-year (var-get fiscal-year))
    (category-allocation (unwrap! (map-get? budget-allocations { school-id: school-id, category: category, fiscal-year: current-year }) ERR-INVALID-CATEGORY))
    (school-budget (unwrap! (map-get? school-budgets { school-id: school-id, fiscal-year: current-year }) ERR-INVALID-SCHOOL))
  )
    (asserts! (is-school-principal tx-sender school-id) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= amount (get remaining-amount category-allocation)) ERR-INSUFFICIENT-BUDGET)

    ;; Record expenditure
    (map-set expenditures
      { school-id: school-id, expenditure-id: expenditure-id }
      {
        category: category,
        amount: amount,
        description: description,
        vendor: vendor,
        approved-by: tx-sender,
        transaction-date: block-height,
        fiscal-year: current-year
      }
    )

    ;; Update category allocation
    (map-set budget-allocations
      { school-id: school-id, category: category, fiscal-year: current-year }
      {
        allocated-amount: (get allocated-amount category-allocation),
        spent-amount: (+ (get spent-amount category-allocation) amount),
        remaining-amount: (- (get remaining-amount category-allocation) amount),
        utilization-rate: (calculate-utilization-rate
          (+ (get spent-amount category-allocation) amount)
          (get allocated-amount category-allocation)
        )
      }
    )

    ;; Update school budget
    (map-set school-budgets
      { school-id: school-id, fiscal-year: current-year }
      {
        total-budget: (get total-budget school-budget),
        allocated-budget: (get allocated-budget school-budget),
        spent-budget: (+ (get spent-budget school-budget) amount),
        remaining-budget: (get remaining-budget school-budget),
        last-updated: block-height
      }
    )

    (ok true)
  )
)

;; Resource Requests
(define-public (submit-resource-request
  (school-id uint)
  (request-id uint)
  (category uint)
  (requested-amount uint)
  (justification (string-ascii 200))
)
  (begin
    (asserts! (is-school-principal tx-sender school-id) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    (asserts! (> requested-amount u0) ERR-INVALID-AMOUNT)

    (ok (map-set resource-requests
      { school-id: school-id, request-id: request-id }
      {
        category: category,
        requested-amount: requested-amount,
        justification: justification,
        status: u1, ;; pending
        requested-by: tx-sender,
        reviewed-by: none,
        request-date: block-height
      }
    ))
  )
)

;; Private Functions
(define-private (is-valid-category (category uint))
  (and (>= category u1) (<= category u7))
)

(define-private (calculate-utilization-rate (spent uint) (allocated uint))
  (if (is-eq allocated u0)
    u0
    (/ (* spent u100) allocated)
  )
)

;; Read-only Functions
(define-read-only (get-school-budget (school-id uint))
  (map-get? school-budgets { school-id: school-id, fiscal-year: (var-get fiscal-year) })
)

(define-read-only (get-category-allocation (school-id uint) (category uint))
  (map-get? budget-allocations { school-id: school-id, category: category, fiscal-year: (var-get fiscal-year) })
)

(define-read-only (get-expenditure (school-id uint) (expenditure-id uint))
  (map-get? expenditures { school-id: school-id, expenditure-id: expenditure-id })
)

(define-read-only (get-resource-request (school-id uint) (request-id uint))
  (map-get? resource-requests { school-id: school-id, request-id: request-id })
)

(define-read-only (get-utilization-rate (school-id uint) (category uint))
  (let ((allocation (map-get? budget-allocations { school-id: school-id, category: category, fiscal-year: (var-get fiscal-year) })))
    (match allocation
      data (get utilization-rate data)
      u0
    )
  )
)
