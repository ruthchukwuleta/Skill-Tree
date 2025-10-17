;; Educational Credential Platform Smart Contract
;; A blockchain-based system for managing educational courses, student enrollments, 
;; achievement tracking, and verifiable digital certifications with instructor oversight

;; Error codes for system-wide error handling
(define-constant ERR-UNAUTHORIZED-ACCESS (err u1000))
(define-constant ERR-RESOURCE-NOT-FOUND (err u1001))
(define-constant ERR-DUPLICATE-ENTRY-EXISTS (err u1002))
(define-constant ERR-INVALID-INPUT-DATA (err u1003))
(define-constant ERR-INSUFFICIENT-BALANCE (err u1004))
(define-constant ERR-COURSE-INACTIVE (err u1005))
(define-constant ERR-PREREQUISITES-NOT-MET (err u1006))
(define-constant ERR-ACHIEVEMENT-DISABLED (err u1007))
(define-constant ERR-SCORE-OUT-OF-RANGE (err u1008))
(define-constant ERR-ENROLLMENT-CAPACITY-REACHED (err u1009))

;; Platform configuration constants
(define-constant contract-owner tx-sender)
(define-constant max-title-length u100)
(define-constant max-description-length u500)
(define-constant passing-score-threshold u60)
(define-constant max-score-value u100)

;; System state tracking variables
(define-data-var course-id-counter uint u0)
(define-data-var achievement-id-counter uint u0)
(define-data-var certificate-id-counter uint u0)
(define-data-var system-maintenance-enabled bool false)
(define-data-var enrollment-fee-amount uint u1000000)

;; Course data storage map - stores all course information
(define-map course-registry
  { course-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    instructor: principal,
    credits: uint,
    difficulty-level: (string-ascii 20),
    prerequisites: (list 10 uint),
    max-capacity: uint,
    enrolled-count: uint,
    is-active: bool,
    created-at: uint,
    updated-at: uint
  }
)

;; Student enrollment data - tracks individual course enrollments
(define-map enrollment-records
  { student: principal, course-id: uint }
  {
    enrolled-at: uint,
    progress: uint,
    status: (string-ascii 20),
    final-score: (optional uint),
    completed-at: (optional uint)
  }
)

;; Achievement templates - defines available achievements
(define-map achievement-definitions
  { achievement-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    points: uint,
    requirements: (string-ascii 300),
    is-active: bool,
    creator: principal,
    created-at: uint
  }
)

;; Student achievement records - tracks earned achievements
(define-map student-achievements
  { student: principal, achievement-id: uint }
  {
    earned-at: uint,
    verified-by: principal,
    score: uint,
    additional-notes: (optional (string-ascii 200))
  }
)

;; Certificate issuance records - stores all issued certificates
(define-map certificate-records
  { certificate-id: uint }
  {
    recipient: principal,
    course-id: uint,
    achievement-id: (optional uint),
    issuer: principal,
    issued-at: uint,
    grade: (string-ascii 10),
    score: uint,
    verification-hash: (string-ascii 64),
    is-revoked: bool
  }
)

;; Student profile data - comprehensive student information
(define-map student-profiles
  { student: principal }
  {
    total-credits: uint,
    achievement-count: uint,
    total-points: uint,
    level: uint,
    registered-at: uint,
    last-activity: uint,
    reputation: uint
  }
)

;; Instructor profile data - instructor credentials and statistics
(define-map instructor-profiles
  { instructor: principal }
  {
    courses-created: uint,
    students-taught: uint,
    average-rating: uint,
    registered-at: uint,
    is-verified: bool,
    expertise-areas: (list 5 (string-ascii 50))
  }
)

;; Course review data - student feedback and ratings
(define-map course-reviews
  { student: principal, course-id: uint }
  {
    rating: uint,
    feedback: (optional (string-ascii 300)),
    submitted-at: uint
  }
)

;; Authorization check - verifies contract owner privileges
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Authorization check - verifies instructor authority for a course
(define-private (is-course-instructor (course-id uint))
  (match (map-get? course-registry { course-id: course-id })
    course (is-eq tx-sender (get instructor course))
    false
  )
)

;; System status check - verifies platform is operational
(define-private (is-system-operational)
  (not (var-get system-maintenance-enabled))
)

;; Input validation - checks string length constraints
(define-private (is-valid-description (text (string-ascii 500)))
  (and (> (len text) u0) (<= (len text) u500))
)

(define-private (is-valid-title (text (string-ascii 100)))
  (and (> (len text) u0) (<= (len text) u100))
)

(define-private (is-valid-category (text (string-ascii 50)))
  (and (> (len text) u0) (<= (len text) u50))
)

(define-private (is-valid-difficulty (text (string-ascii 20)))
  (and (> (len text) u0) (<= (len text) u20))
)

(define-private (is-valid-requirements (text (string-ascii 300)))
  (and (> (len text) u0) (<= (len text) u300))
)

(define-private (is-valid-grade (text (string-ascii 10)))
  (and (> (len text) u0) (<= (len text) u10))
)

;; Range validation functions
(define-private (is-valid-course-id (id uint))
  (and (> id u0) (<= id (var-get course-id-counter)))
)

(define-private (is-valid-achievement-id (id uint))
  (and (> id u0) (<= id (var-get achievement-id-counter)))
)

(define-private (is-valid-certificate-id (id uint))
  (and (> id u0) (<= id (var-get certificate-id-counter)))
)

(define-private (is-valid-rating (value uint))
  (and (>= value u1) (<= value u5))
)

(define-private (is-valid-progress (value uint))
  (<= value u100)
)

(define-private (is-valid-fee (amount uint))
  (>= amount u0)
)

(define-private (is-valid-principal (user principal))
  (not (is-eq user 'ST000000000000000000002AMW42H))
)

(define-private (is-valid-prerequisite-list (prereqs (list 10 uint)))
  (<= (len prereqs) u10)
)

(define-private (is-valid-optional-feedback (text (optional (string-ascii 300))))
  (match text
    content (and (> (len content) u0) (<= (len content) u300))
    true
  )
)

(define-private (is-valid-optional-notes (text (optional (string-ascii 200))))
  (match text
    content (and (> (len content) u0) (<= (len content) u200))
    true
  )
)

;; Utility function - retrieves current blockchain height as timestamp
(define-private (get-block-timestamp)
  block-height
)

;; Level calculation - determines academic level based on points
(define-private (calculate-level-from-points (points uint))
  (if (>= points u10000)
    u5
    (if (>= points u5000)
      u4
      (if (>= points u2000)
        u3
        (if (>= points u500)
          u2
          u1
        )
      )
    )
  )
)

;; Hash generation - creates verification hash for certificates
(define-private (generate-verification-hash (recipient principal) (course-id uint) (score uint))
  (int-to-ascii (+ (+ course-id score) (get-block-timestamp)))
)

;; Score validation - ensures score is within acceptable range
(define-private (is-score-valid (score uint))
  (and (>= score u0) (<= score max-score-value))
)

;; Prerequisites check - verifies all required courses are completed
(define-private (check-prerequisites-completed (student principal) (prereq-list (list 10 uint)))
  (fold check-single-prerequisite prereq-list true)
)

;; Single prerequisite check - validates individual course completion
(define-private (check-single-prerequisite (course-id uint) (result bool))
  (and result
    (match (map-get? enrollment-records { student: tx-sender, course-id: course-id })
      enrollment (is-eq (get status enrollment) "completed")
      false
    )
  )
)

;; Course creation - establishes new course with instructor as owner
(define-public (create-course 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (credits uint)
  (difficulty (string-ascii 20))
  (prereqs (list 10 uint))
  (capacity uint)
)
  (let
    (
      (new-course-id (+ (var-get course-id-counter) u1))
      (timestamp (get-block-timestamp))
    )
    ;; Validate system status and inputs
    (asserts! (is-system-operational) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-title title) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-description description) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-difficulty difficulty) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-prerequisite-list prereqs) ERR-INVALID-INPUT-DATA)
    (asserts! (> credits u0) ERR-INVALID-INPUT-DATA)
    (asserts! (> capacity u0) ERR-INVALID-INPUT-DATA)

    ;; Store course information
    (map-set course-registry
      { course-id: new-course-id }
      {
        title: title,
        description: description,
        instructor: tx-sender,
        credits: credits,
        difficulty-level: difficulty,
        prerequisites: prereqs,
        max-capacity: capacity,
        enrolled-count: u0,
        is-active: true,
        created-at: timestamp,
        updated-at: timestamp
      }
    )

    ;; Update instructor profile
    (map-set instructor-profiles
      { instructor: tx-sender }
      (merge
        (default-to 
          {
            courses-created: u0,
            students-taught: u0,
            average-rating: u0,
            registered-at: timestamp,
            is-verified: false,
            expertise-areas: (list)
          }
          (map-get? instructor-profiles { instructor: tx-sender })
        )
        { 
          courses-created: (+ (default-to u0 (get courses-created (map-get? instructor-profiles { instructor: tx-sender }))) u1)
        }
      )
    )

    (var-set course-id-counter new-course-id)
    (ok new-course-id)
  )
)

;; Course update - modifies existing course details
(define-public (update-course
  (course-id uint)
  (new-title (string-ascii 100))
  (new-description (string-ascii 500))
  (active bool)
)
  (let
    (
      (course (unwrap! (map-get? course-registry { course-id: course-id }) ERR-RESOURCE-NOT-FOUND))
    )
    ;; Validate permissions and inputs
    (asserts! (is-valid-course-id course-id) ERR-INVALID-INPUT-DATA)
    (asserts! (is-course-instructor course-id) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-title new-title) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-description new-description) ERR-INVALID-INPUT-DATA)

    ;; Update course data
    (map-set course-registry
      { course-id: course-id }
      (merge course {
        title: new-title,
        description: new-description,
        is-active: active,
        updated-at: (get-block-timestamp)
      })
    )
    (ok true)
  )
)

;; Student enrollment - registers student for a course
(define-public (enroll-in-course (course-id uint))
  (let
    (
      (course (unwrap! (map-get? course-registry { course-id: course-id }) ERR-RESOURCE-NOT-FOUND))
      (timestamp (get-block-timestamp))
      (balance (stx-get-balance tx-sender))
    )
    ;; Validate enrollment conditions
    (asserts! (is-valid-course-id course-id) ERR-INVALID-INPUT-DATA)
    (asserts! (is-system-operational) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get is-active course) ERR-COURSE-INACTIVE)
    (asserts! (< (get enrolled-count course) (get max-capacity course)) ERR-ENROLLMENT-CAPACITY-REACHED)
    (asserts! (>= balance (var-get enrollment-fee-amount)) ERR-INSUFFICIENT-BALANCE)
    (asserts! (is-none (map-get? enrollment-records { student: tx-sender, course-id: course-id })) ERR-DUPLICATE-ENTRY-EXISTS)
    (asserts! (check-prerequisites-completed tx-sender (get prerequisites course)) ERR-PREREQUISITES-NOT-MET)

    ;; Process enrollment fee
    (try! (stx-transfer? (var-get enrollment-fee-amount) tx-sender contract-owner))

    ;; Create enrollment record
    (map-set enrollment-records
      { student: tx-sender, course-id: course-id }
      {
        enrolled-at: timestamp,
        progress: u0,
        status: "enrolled",
        final-score: none,
        completed-at: none
      }
    )

    ;; Update course enrollment count
    (map-set course-registry
      { course-id: course-id }
      (merge course {
        enrolled-count: (+ (get enrolled-count course) u1)
      })
    )

    ;; Update student profile
    (map-set student-profiles
      { student: tx-sender }
      (merge
        (default-to 
          {
            total-credits: u0,
            achievement-count: u0,
            total-points: u0,
            level: u1,
            registered-at: timestamp,
            last-activity: timestamp,
            reputation: u100
          }
          (map-get? student-profiles { student: tx-sender })
        )
        { last-activity: timestamp }
      )
    )

    (ok true)
  )
)

;; Progress update - instructor updates student progress
(define-public (update-progress (student principal) (course-id uint) (progress uint))
  (let
    (
      (enrollment (unwrap! (map-get? enrollment-records { student: student, course-id: course-id }) ERR-RESOURCE-NOT-FOUND))
    )
    ;; Validate inputs and permissions
    (asserts! (is-valid-principal student) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-course-id course-id) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-progress progress) ERR-INVALID-INPUT-DATA)
    (asserts! (is-course-instructor course-id) ERR-UNAUTHORIZED-ACCESS)

    ;; Update enrollment progress
    (map-set enrollment-records
      { student: student, course-id: course-id }
      (merge enrollment {
        progress: progress,
        status: (if (>= progress u100) "completed" "in-progress")
      })
    )
    (ok true)
  )
)

;; Achievement creation - defines new achievement type
(define-public (create-achievement
  (title (string-ascii 100))
  (description (string-ascii 500))
  (category (string-ascii 50))
  (points uint)
  (requirements (string-ascii 300))
)
  (let
    (
      (new-achievement-id (+ (var-get achievement-id-counter) u1))
      (timestamp (get-block-timestamp))
    )
    ;; Validate permissions and inputs
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-title title) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-description description) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-category category) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-requirements requirements) ERR-INVALID-INPUT-DATA)
    (asserts! (> points u0) ERR-INVALID-INPUT-DATA)

    ;; Store achievement definition
    (map-set achievement-definitions
      { achievement-id: new-achievement-id }
      {
        title: title,
        description: description,
        category: category,
        points: points,
        requirements: requirements,
        is-active: true,
        creator: tx-sender,
        created-at: timestamp
      }
    )

    (var-set achievement-id-counter new-achievement-id)
    (ok new-achievement-id)
  )
)

;; Award achievement - grants achievement to student
(define-public (award-achievement (student principal) (achievement-id uint) (score uint) (notes (optional (string-ascii 200))))
  (let
    (
      (achievement (unwrap! (map-get? achievement-definitions { achievement-id: achievement-id }) ERR-RESOURCE-NOT-FOUND))
      (timestamp (get-block-timestamp))
      (profile (default-to 
        {
          total-credits: u0,
          achievement-count: u0,
          total-points: u0,
          level: u1,
          registered-at: timestamp,
          last-activity: timestamp,
          reputation: u100
        }
        (map-get? student-profiles { student: student })
      ))
    )
    ;; Validate inputs and permissions
    (asserts! (is-valid-principal student) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-achievement-id achievement-id) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-optional-notes notes) ERR-INVALID-INPUT-DATA)
    (asserts! (or (is-contract-owner) (is-eq tx-sender (get creator achievement))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get is-active achievement) ERR-ACHIEVEMENT-DISABLED)
    (asserts! (is-score-valid score) ERR-SCORE-OUT-OF-RANGE)
    (asserts! (is-none (map-get? student-achievements { student: student, achievement-id: achievement-id })) ERR-DUPLICATE-ENTRY-EXISTS)

    ;; Record achievement
    (map-set student-achievements
      { student: student, achievement-id: achievement-id }
      {
        earned-at: timestamp,
        verified-by: tx-sender,
        score: score,
        additional-notes: notes
      }
    )

    ;; Update student profile with new points and level
    (let
      (
        (new-points (+ (get total-points profile) (get points achievement)))
        (new-count (+ (get achievement-count profile) u1))
      )
      (map-set student-profiles
        { student: student }
        (merge profile {
          achievement-count: new-count,
          total-points: new-points,
          level: (calculate-level-from-points new-points),
          last-activity: timestamp
        })
      )
    )

    (ok true)
  )
)

;; Certificate issuance - creates verifiable certificate for completed course
(define-public (issue-certificate 
  (student principal) 
  (course-id uint) 
  (score uint)
  (grade (string-ascii 10))
)
  (let
    (
      (enrollment (unwrap! (map-get? enrollment-records { student: student, course-id: course-id }) ERR-RESOURCE-NOT-FOUND))
      (course (unwrap! (map-get? course-registry { course-id: course-id }) ERR-RESOURCE-NOT-FOUND))
      (new-certificate-id (+ (var-get certificate-id-counter) u1))
      (timestamp (get-block-timestamp))
      (hash (generate-verification-hash student course-id score))
    )
    ;; Validate permissions and score requirements
    (asserts! (is-valid-principal student) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-course-id course-id) ERR-INVALID-INPUT-DATA)
    (asserts! (is-course-instructor course-id) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-score-valid score) ERR-SCORE-OUT-OF-RANGE)
    (asserts! (>= score passing-score-threshold) ERR-SCORE-OUT-OF-RANGE)
    (asserts! (is-valid-grade grade) ERR-INVALID-INPUT-DATA)

    ;; Create certificate record
    (map-set certificate-records
      { certificate-id: new-certificate-id }
      {
        recipient: student,
        course-id: course-id,
        achievement-id: none,
        issuer: tx-sender,
        issued-at: timestamp,
        grade: grade,
        score: score,
        verification-hash: hash,
        is-revoked: false
      }
    )

    ;; Update enrollment status
    (map-set enrollment-records
      { student: student, course-id: course-id }
      (merge enrollment {
        status: "completed",
        final-score: (some score),
        completed-at: (some timestamp)
      })
    )

    ;; Update student credits
    (let
      (
        (profile (default-to 
          {
            total-credits: u0,
            achievement-count: u0,
            total-points: u0,
            level: u1,
            registered-at: timestamp,
            last-activity: timestamp,
            reputation: u100
          }
          (map-get? student-profiles { student: student })
        ))
      )
      (map-set student-profiles
        { student: student }
        (merge profile {
          total-credits: (+ (get total-credits profile) (get credits course)),
          last-activity: timestamp
        })
      )
    )

    (var-set certificate-id-counter new-certificate-id)
    (ok new-certificate-id)
  )
)

;; Certificate revocation - invalidates previously issued certificate
(define-public (revoke-certificate (certificate-id uint))
  (let
    (
      (certificate (unwrap! (map-get? certificate-records { certificate-id: certificate-id }) ERR-RESOURCE-NOT-FOUND))
    )
    ;; Validate permissions
    (asserts! (is-valid-certificate-id certificate-id) ERR-INVALID-INPUT-DATA)
    (asserts! (or (is-contract-owner) (is-eq tx-sender (get issuer certificate))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (get is-revoked certificate)) ERR-RESOURCE-NOT-FOUND)

    ;; Mark certificate as revoked
    (map-set certificate-records
      { certificate-id: certificate-id }
      (merge certificate { is-revoked: true })
    )
    (ok true)
  )
)

;; Review submission - allows students to rate completed courses
(define-public (submit-review (course-id uint) (rating uint) (feedback (optional (string-ascii 300))))
  (let
    (
      (enrollment (unwrap! (map-get? enrollment-records { student: tx-sender, course-id: course-id }) ERR-RESOURCE-NOT-FOUND))
      (timestamp (get-block-timestamp))
    )
    ;; Validate inputs and completion status
    (asserts! (is-valid-course-id course-id) ERR-INVALID-INPUT-DATA)
    (asserts! (is-system-operational) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-rating rating) ERR-INVALID-INPUT-DATA)
    (asserts! (is-valid-optional-feedback feedback) ERR-INVALID-INPUT-DATA)
    (asserts! (is-eq (get status enrollment) "completed") ERR-UNAUTHORIZED-ACCESS)

    ;; Store review
    (map-set course-reviews
      { student: tx-sender, course-id: course-id }
      {
        rating: rating,
        feedback: feedback,
        submitted-at: timestamp
      }
    )
    (ok true)
  )
)

;; Enable maintenance mode - restricts platform access
(define-public (enable-maintenance)
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (var-set system-maintenance-enabled true)
    (ok true)
  )
)

;; Disable maintenance mode - restores platform access
(define-public (disable-maintenance)
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (var-set system-maintenance-enabled false)
    (ok true)
  )
)

;; Update enrollment fee - modifies course enrollment cost
(define-public (update-enrollment-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-fee new-fee) ERR-INVALID-INPUT-DATA)
    (var-set enrollment-fee-amount new-fee)
    (ok true)
  )
)

;; Verify instructor - marks instructor as verified
(define-public (verify-instructor (instructor principal))
  (let
    (
      (profile (unwrap! (map-get? instructor-profiles { instructor: instructor }) ERR-RESOURCE-NOT-FOUND))
    )
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal instructor) ERR-INVALID-INPUT-DATA)
    
    (map-set instructor-profiles
      { instructor: instructor }
      (merge profile { is-verified: true })
    )
    (ok true)
  )
)

;; Query course details
(define-read-only (get-course (course-id uint))
  (map-get? course-registry { course-id: course-id })
)

;; Query enrollment details
(define-read-only (get-enrollment (student principal) (course-id uint))
  (map-get? enrollment-records { student: student, course-id: course-id })
)

;; Query achievement definition
(define-read-only (get-achievement (achievement-id uint))
  (map-get? achievement-definitions { achievement-id: achievement-id })
)

;; Query student achievement record
(define-read-only (get-student-achievement (student principal) (achievement-id uint))
  (map-get? student-achievements { student: student, achievement-id: achievement-id })
)

;; Query certificate details
(define-read-only (get-certificate (certificate-id uint))
  (map-get? certificate-records { certificate-id: certificate-id })
)

;; Query student profile
(define-read-only (get-student-profile (student principal))
  (map-get? student-profiles { student: student })
)

;; Query instructor profile
(define-read-only (get-instructor-profile (instructor principal))
  (map-get? instructor-profiles { instructor: instructor })
)

;; Query course review
(define-read-only (get-course-review (student principal) (course-id uint))
  (map-get? course-reviews { student: student, course-id: course-id })
)

;; Query platform configuration
(define-read-only (get-platform-info)
  {
    owner: contract-owner,
    maintenance-mode: (var-get system-maintenance-enabled),
    enrollment-fee: (var-get enrollment-fee-amount),
    total-courses: (var-get course-id-counter),
    total-achievements: (var-get achievement-id-counter),
    total-certificates: (var-get certificate-id-counter)
  }
)

;; Verify certificate authenticity
(define-read-only (verify-certificate (certificate-id uint))
  (match (map-get? certificate-records { certificate-id: certificate-id })
    certificate 
      (ok {
        is-valid: (not (get is-revoked certificate)),
        recipient: (get recipient certificate),
        course-id: (get course-id certificate),
        score: (get score certificate),
        issued-at: (get issued-at certificate),
        verification-hash: (get verification-hash certificate)
      })
    ERR-RESOURCE-NOT-FOUND
  )
)