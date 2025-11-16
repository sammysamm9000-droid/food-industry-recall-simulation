
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u1))
(define-constant ERR-INVALID-SCENARIO (err u2))
(define-constant ERR-INVALID-EXERCISE (err u3))
(define-constant ERR-ALREADY-EXISTS (err u4))

(define-map recall-scenarios
  { scenario-id: uint }
  {
    title: (string-ascii 100),
    product-type: (string-ascii 50),
    contamination-type: (string-ascii 50),
    severity-level: uint,
    created-by: principal,
    created-at: uint,
    status: (string-ascii 20)
  }
)

(define-map exercises
  { exercise-id: uint }
  {
    scenario-id: uint,
    organization: (string-ascii 100),
    start-time: uint,
    duration-minutes: uint,
    participants-count: uint,
    status: (string-ascii 20)
  }
)

(define-map exercise-evaluations
  { evaluation-id: uint }
  {
    exercise-id: uint,
    response-time-minutes: uint,
    containment-effectiveness: uint,
    communication-score: uint,
    remediation-score: uint,
    lessons-learned: (string-ascii 500)
  }
)

(define-data-var scenario-counter uint u0)
(define-data-var exercise-counter uint u0)
(define-data-var evaluation-counter uint u0)
(define-data-var total-exercises uint u0)

(define-public (create-recall-scenario
  (title (string-ascii 100))
  (product-type (string-ascii 50))
  (contamination-type (string-ascii 50))
  (severity uint)
)
  (begin
    (asserts! (<= severity u10) ERR-INVALID-SCENARIO)
    (let (
      (scenario-id (var-get scenario-counter))
    )
      (map-insert recall-scenarios
        { scenario-id: scenario-id }
        {
          title: title,
          product-type: product-type,
          contamination-type: contamination-type,
          severity-level: severity,
          created-by: tx-sender,
          created-at: u0,
          status: "draft"
        }
      )
      (var-set scenario-counter (+ scenario-id u1))
      (ok scenario-id)
    )
  )
)

(define-public (publish-scenario (scenario-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (let ((scenario (map-get? recall-scenarios { scenario-id: scenario-id })))
      (asserts! (is-some scenario) ERR-INVALID-SCENARIO)
      (map-set recall-scenarios
        { scenario-id: scenario-id }
        (merge (unwrap! scenario ERR-INVALID-SCENARIO)
          { status: "published" }
        )
      )
      (ok true)
    )
  )
)

(define-public (run-exercise
  (scenario-id uint)
  (organization (string-ascii 100))
  (duration-minutes uint)
  (participants uint)
)
  (begin
    (asserts! (is-some (map-get? recall-scenarios { scenario-id: scenario-id })) ERR-INVALID-SCENARIO)
    (asserts! (> duration-minutes u0) ERR-INVALID-EXERCISE)
    (let (
      (exercise-id (var-get exercise-counter))
    )
      (map-insert exercises
        { exercise-id: exercise-id }
        {
          scenario-id: scenario-id,
          organization: organization,
          start-time: u0,
          duration-minutes: duration-minutes,
          participants-count: participants,
          status: "in-progress"
        }
      )
      (var-set exercise-counter (+ exercise-id u1))
      (var-set total-exercises (+ (var-get total-exercises) u1))
      (ok exercise-id)
    )
  )
)

(define-public (submit-exercise-evaluation
  (exercise-id uint)
  (response-time uint)
  (containment uint)
  (communication uint)
  (remediation uint)
  (lessons (string-ascii 500))
)
  (begin
    (asserts! (is-some (map-get? exercises { exercise-id: exercise-id })) ERR-INVALID-EXERCISE)
    (asserts! (<= containment u100) ERR-INVALID-EXERCISE)
    (let (
      (evaluation-id (var-get evaluation-counter))
    )
      (map-insert exercise-evaluations
        { evaluation-id: evaluation-id }
        {
          exercise-id: exercise-id,
          response-time-minutes: response-time,
          containment-effectiveness: containment,
          communication-score: communication,
          remediation-score: remediation,
          lessons-learned: lessons
        }
      )
      (var-set evaluation-counter (+ evaluation-id u1))
      (ok evaluation-id)
    )
  )
)

(define-read-only (get-scenario (scenario-id uint))
  (map-get? recall-scenarios { scenario-id: scenario-id })
)

(define-read-only (get-exercise (exercise-id uint))
  (map-get? exercises { exercise-id: exercise-id })
)

(define-read-only (get-evaluation (evaluation-id uint))
  (map-get? exercise-evaluations { evaluation-id: evaluation-id })
)

(define-read-only (get-scenario-count)
  (ok (var-get scenario-counter))
)

(define-read-only (get-exercise-count)
  (ok (var-get total-exercises))
)

