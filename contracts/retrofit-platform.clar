;; Retrofit Platform for Building Electrification
;; Manages equipment assessment, conversion planning, incentive coordination, and implementation support

;; Constants
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))

;; Data Variables
(define-data-var building-counter uint u0)
(define-data-var equipment-counter uint u0)

;; Data Maps
(define-map buildings
  { building-id: uint }
  {
    owner: principal,
    building-name: (string-ascii 100),
    assessment-date: uint,
    consultant: principal,
    status: (string-ascii 20)
  }
)

(define-map equipment-assessments
  { equipment-id: uint }
  {
    building-id: uint,
    equipment-type: (string-ascii 50),
    current-fuel: (string-ascii 30),
    condition: (string-ascii 20),
    replacement-priority: uint,
    assessed-by: principal
  }
)

(define-map conversion-plans
  { building-id: uint }
  {
    plan-date: uint,
    total-cost: uint,
    estimated-savings: uint,
    timeline-months: uint,
    planner: principal,
    approved: bool
  }
)

(define-map incentives
  { building-id: uint, program-name: (string-ascii 50) }
  {
    incentive-amount: uint,
    application-date: uint,
    status: (string-ascii 20),
    coordinator: principal
  }
)

(define-map implementation-records
  { building-id: uint }
  {
    start-date: uint,
    completion-date: (optional uint),
    contractor: principal,
    equipment-installed: (string-ascii 200),
    status: (string-ascii 20)
  }
)

;; Public Functions

(define-public (register-building (building-name (string-ascii 100)))
  (let
    (
      (building-id (+ (var-get building-counter) u1))
    )
    (map-set buildings
      { building-id: building-id }
      {
        owner: tx-sender,
        building-name: building-name,
        assessment-date: stacks-block-height,
        consultant: tx-sender,
        status: "assessment"
      }
    )
    (var-set building-counter building-id)
    (ok building-id)
  )
)

(define-public (assess-equipment (building-id uint) (equipment-type (string-ascii 50)) (current-fuel (string-ascii 30)) (condition (string-ascii 20)) (replacement-priority uint))
  (let
    (
      (equipment-id (+ (var-get equipment-counter) u1))
      (building (map-get? buildings { building-id: building-id }))
    )
    (asserts! (is-some building) err-not-found)
    (map-set equipment-assessments
      { equipment-id: equipment-id }
      {
        building-id: building-id,
        equipment-type: equipment-type,
        current-fuel: current-fuel,
        condition: condition,
        replacement-priority: replacement-priority,
        assessed-by: tx-sender
      }
    )
    (var-set equipment-counter equipment-id)
    (ok equipment-id)
  )
)

(define-public (create-conversion-plan (building-id uint) (total-cost uint) (estimated-savings uint) (timeline-months uint))
  (let
    (
      (building (map-get? buildings { building-id: building-id }))
    )
    (asserts! (is-some building) err-not-found)
    (asserts! (is-eq (get owner (unwrap-panic building)) tx-sender) err-unauthorized)
    (map-set conversion-plans
      { building-id: building-id }
      {
        plan-date: stacks-block-height,
        total-cost: total-cost,
        estimated-savings: estimated-savings,
        timeline-months: timeline-months,
        planner: tx-sender,
        approved: false
      }
    )
    (map-set buildings
      { building-id: building-id }
      (merge (unwrap-panic building) { status: "planning" })
    )
    (ok true)
  )
)

(define-public (apply-for-incentive (building-id uint) (program-name (string-ascii 50)) (incentive-amount uint))
  (let
    (
      (building (map-get? buildings { building-id: building-id }))
    )
    (asserts! (is-some building) err-not-found)
    (map-set incentives
      { building-id: building-id, program-name: program-name }
      {
        incentive-amount: incentive-amount,
        application-date: stacks-block-height,
        status: "pending",
        coordinator: tx-sender
      }
    )
    (ok true)
  )
)

(define-public (start-implementation (building-id uint) (equipment-installed (string-ascii 200)))
  (let
    (
      (building (map-get? buildings { building-id: building-id }))
    )
    (asserts! (is-some building) err-not-found)
    (map-set implementation-records
      { building-id: building-id }
      {
        start-date: stacks-block-height,
        completion-date: none,
        contractor: tx-sender,
        equipment-installed: equipment-installed,
        status: "in-progress"
      }
    )
    (map-set buildings
      { building-id: building-id }
      (merge (unwrap-panic building) { status: "implementation" })
    )
    (ok true)
  )
)

(define-public (complete-implementation (building-id uint))
  (let
    (
      (building (map-get? buildings { building-id: building-id }))
      (implementation (map-get? implementation-records { building-id: building-id }))
    )
    (asserts! (is-some building) err-not-found)
    (asserts! (is-some implementation) err-not-found)
    (asserts! (is-eq (get contractor (unwrap-panic implementation)) tx-sender) err-unauthorized)
    (map-set implementation-records
      { building-id: building-id }
      (merge (unwrap-panic implementation) 
        { 
          completion-date: (some stacks-block-height),
          status: "completed"
        }
      )
    )
    (map-set buildings
      { building-id: building-id }
      (merge (unwrap-panic building) { status: "electrified" })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-building (building-id uint))
  (ok (map-get? buildings { building-id: building-id }))
)

(define-read-only (get-equipment-assessment (equipment-id uint))
  (ok (map-get? equipment-assessments { equipment-id: equipment-id }))
)

(define-read-only (get-conversion-plan (building-id uint))
  (ok (map-get? conversion-plans { building-id: building-id }))
)

(define-read-only (get-incentive (building-id uint) (program-name (string-ascii 50)))
  (ok (map-get? incentives { building-id: building-id, program-name: program-name }))
)

(define-read-only (get-implementation (building-id uint))
  (ok (map-get? implementation-records { building-id: building-id }))
)

(define-read-only (get-building-count)
  (ok (var-get building-counter))
)

(define-read-only (get-equipment-count)
  (ok (var-get equipment-counter))
)
