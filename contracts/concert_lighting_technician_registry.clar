;; title: concert_lighting_technician_registry
;; version: 1.0.0
;; summary: Smart contract for Concert Lighting Technician Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-RATING u422)

(define-map technicians
  { tech-id: principal }
  { name: (string-ascii 100), specialization: (string-ascii 50), rating: uint, created-at: uint, verified: bool }
)

(define-map certifications
  { tech-id: principal, cert-name: (string-ascii 50) }
  { issued-at: uint, expires-at: uint }
)

(define-map gig-history
  { tech-id: principal, gig-id: uint }
  { venue: (string-ascii 100), date: uint, pay-amount: uint }
)

(define-data-var next-gig-id uint u0)
(define-data-var registry-owner principal tx-sender)

(define-public (register-technician (name (string-ascii 100)) (specialization (string-ascii 50)))
  (let ((caller tx-sender))
    (if (is-some (map-get? technicians { tech-id: caller }))
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set technicians
          { tech-id: caller }
          { name: name, specialization: specialization, rating: u0, created-at: burn-block-height, verified: false }
        )
        (ok true)
      )
    )
  )
)

(define-public (add-certification (tech-id principal) (cert-name (string-ascii 50)) (expires-at uint))
  (if (not (is-eq tx-sender (var-get registry-owner)))
    (err ERR-UNAUTHORIZED)
    (begin
      (map-set certifications
        { tech-id: tech-id, cert-name: cert-name }
        { issued-at: burn-block-height, expires-at: expires-at }
      )
      (ok true)
    )
  )
)

(define-public (log-gig-completion (venue (string-ascii 100)) (pay-amount uint))
  (let ((caller tx-sender) (gig-id (var-get next-gig-id)))
    (match (map-get? technicians { tech-id: caller })
      tech-data
      (begin
        (map-set gig-history
          { tech-id: caller, gig-id: gig-id }
          { venue: venue, date: burn-block-height, pay-amount: pay-amount }
        )
        (var-set next-gig-id (+ gig-id u1))
        (ok gig-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-rating (tech-id principal) (new-rating uint))
  (if (not (is-eq tx-sender (var-get registry-owner)))
    (err ERR-UNAUTHORIZED)
    (if (> new-rating u5)
      (err ERR-INVALID-RATING)
      (match (map-get? technicians { tech-id: tech-id })
        tech-data
        (begin
          (map-set technicians
            { tech-id: tech-id }
            { name: (get name tech-data), specialization: (get specialization tech-data), rating: new-rating, created-at: (get created-at tech-data), verified: (get verified tech-data) }
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
    )
  )
)

(define-public (verify-technician (tech-id principal))
  (if (not (is-eq tx-sender (var-get registry-owner)))
    (err ERR-UNAUTHORIZED)
    (match (map-get? technicians { tech-id: tech-id })
      tech-data
      (begin
        (map-set technicians
          { tech-id: tech-id }
          { name: (get name tech-data), specialization: (get specialization tech-data), rating: (get rating tech-data), created-at: (get created-at tech-data), verified: true }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-technician-profile (tech-id principal))
  (map-get? technicians { tech-id: tech-id })
)

(define-read-only (get-certification (tech-id principal) (cert-name (string-ascii 50)))
  (map-get? certifications { tech-id: tech-id, cert-name: cert-name })
)

(define-read-only (get-gig-record (tech-id principal) (gig-id uint))
  (map-get? gig-history { tech-id: tech-id, gig-id: gig-id })
)
