;; Wet Bulb Temperature Oracle Contract
;; Manages reanalysis and station data for daily maximum WBGT
;; Provides the data foundation for heat risk assessment

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-invalid-temperature (err u102))
(define-constant err-invalid-date (err u103))
(define-constant err-data-exists (err u104))
(define-constant err-no-data (err u105))
(define-constant err-source-exists (err u106))
(define-constant err-invalid-location (err u107))

;; Temperature is stored in tenths of degrees Celsius (e.g., 285 = 28.5C)
(define-constant min-valid-wbgt u100)  ;; 10.0C
(define-constant max-valid-wbgt u500)  ;; 50.0C

;; Data Variables
(define-data-var admin principal contract-owner)
(define-data-var total-readings uint u0)
(define-data-var total-sources uint u0)

;; Data Maps
;; Store daily maximum WBGT readings
(define-map temperature-data
  { location: (string-ascii 50), date: uint }
  { 
    max-wbgt: uint,
    source: principal,
    station-id: (string-ascii 20),
    recorded-at: uint,
    verified: bool
  }
)

;; Track authorized data sources
(define-map authorized-sources
  principal
  {
    name: (string-ascii 100),
    authorized-at: uint,
    active: bool,
    readings-submitted: uint
  }
)

;; Location registry for tracking monitored areas
(define-map location-registry
  (string-ascii 50)
  {
    active: bool,
    first-reading: uint,
    last-reading: uint,
    total-readings: uint
  }
)

;; Historical statistics per location
(define-map location-stats
  (string-ascii 50)
  {
    max-recorded-wbgt: uint,
    min-recorded-wbgt: uint,
    avg-wbgt: uint,
    days-above-30c: uint
  }
)

;; Read-only functions

(define-read-only (get-temperature-reading (location (string-ascii 50)) (date uint))
  (map-get? temperature-data { location: location, date: date })
)

(define-read-only (get-location-info (location (string-ascii 50)))
  (map-get? location-registry location)
)

(define-read-only (get-location-statistics (location (string-ascii 50)))
  (map-get? location-stats location)
)

(define-read-only (is-authorized-source (source principal))
  (match (map-get? authorized-sources source)
    auth-info (get active auth-info)
    false
  )
)

(define-read-only (get-source-info (source principal))
  (map-get? authorized-sources source)
)

(define-read-only (get-admin)
  (var-get admin)
)

(define-read-only (get-total-readings)
  (var-get total-readings)
)

(define-read-only (get-total-sources)
  (var-get total-sources)
)

(define-read-only (is-valid-temperature (temp uint))
  (and (>= temp min-valid-wbgt) (<= temp max-valid-wbgt))
)

;; Check if reading exists for location and date
(define-read-only (has-reading (location (string-ascii 50)) (date uint))
  (is-some (map-get? temperature-data { location: location, date: date }))
)

;; Get readings for date range
(define-read-only (get-recent-max (location (string-ascii 50)) (end-date uint))
  (let
    (
      (day1 (get-temperature-reading location end-date))
      (day2 (get-temperature-reading location (- end-date u1)))
      (day3 (get-temperature-reading location (- end-date u2)))
    )
    (ok {
      current: day1,
      previous: day2,
      two-days-ago: day3
    })
  )
)

;; Public functions

;; Add authorized data source
(define-public (add-data-source (source principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (is-none (map-get? authorized-sources source)) err-source-exists)
    (map-set authorized-sources source {
      name: name,
      authorized-at: stacks-block-height,
      active: true,
      readings-submitted: u0
    })
    (var-set total-sources (+ (var-get total-sources) u1))
    (ok true)
  )
)

;; Deactivate data source
(define-public (deactivate-source (source principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (match (map-get? authorized-sources source)
      source-info
        (begin
          (map-set authorized-sources source (merge source-info { active: false }))
          (ok true)
        )
      err-unauthorized
    )
  )
)

;; Register new location for monitoring
(define-public (register-location (location (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (> (len location) u0) err-invalid-location)
    (map-set location-registry location {
      active: true,
      first-reading: u0,
      last-reading: u0,
      total-readings: u0
    })
    (map-set location-stats location {
      max-recorded-wbgt: u0,
      min-recorded-wbgt: max-valid-wbgt,
      avg-wbgt: u0,
      days-above-30c: u0
    })
    (ok true)
  )
)

;; Submit temperature reading
(define-public (submit-reading 
  (location (string-ascii 50))
  (date uint)
  (max-wbgt uint)
  (station-id (string-ascii 20))
)
  (let
    (
      (source-info (unwrap! (map-get? authorized-sources tx-sender) err-unauthorized))
      (loc-info (unwrap! (map-get? location-registry location) err-invalid-location))
    )
    (asserts! (get active source-info) err-unauthorized)
    (asserts! (get active loc-info) err-invalid-location)
    (asserts! (is-valid-temperature max-wbgt) err-invalid-temperature)
    (asserts! (> date u0) err-invalid-date)
    (asserts! (is-none (map-get? temperature-data { location: location, date: date })) err-data-exists)
    
    ;; Store temperature reading
    (map-set temperature-data { location: location, date: date } {
      max-wbgt: max-wbgt,
      source: tx-sender,
      station-id: station-id,
      recorded-at: stacks-block-height,
      verified: true
    })
    
    ;; Update source statistics
    (map-set authorized-sources tx-sender 
      (merge source-info { readings-submitted: (+ (get readings-submitted source-info) u1) })
    )
    
    ;; Update location info
    (let
      (
        (new-total (+ (get total-readings loc-info) u1))
        (first-read (if (is-eq (get first-reading loc-info) u0) stacks-block-height (get first-reading loc-info)))
      )
      (map-set location-registry location {
        active: true,
        first-reading: first-read,
        last-reading: stacks-block-height,
        total-readings: new-total
      })
    )
    
    ;; Update location statistics
    (match (map-get? location-stats location)
      stats
        (map-set location-stats location {
          max-recorded-wbgt: (if (> max-wbgt (get max-recorded-wbgt stats)) max-wbgt (get max-recorded-wbgt stats)),
          min-recorded-wbgt: (if (< max-wbgt (get min-recorded-wbgt stats)) max-wbgt (get min-recorded-wbgt stats)),
          avg-wbgt: (get avg-wbgt stats),  ;; Simplified, would need proper calculation
          days-above-30c: (if (>= max-wbgt u300) (+ (get days-above-30c stats) u1) (get days-above-30c stats))
        })
      true
    )
    
    ;; Increment global counter
    (var-set total-readings (+ (var-get total-readings) u1))
    (ok true)
  )
)

;; Update reading verification status
(define-public (verify-reading (location (string-ascii 50)) (date uint) (verified bool))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (match (map-get? temperature-data { location: location, date: date })
      reading
        (begin
          (map-set temperature-data { location: location, date: date }
            (merge reading { verified: verified })
          )
          (ok true)
        )
      err-no-data
    )
  )
)

;; Transfer admin rights
(define-public (transfer-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (var-set admin new-admin)
    (ok true)
  )
)

;; Initialize contract with default admin as first source
(begin
  (map-set authorized-sources contract-owner {
    name: "Contract Owner",
    authorized-at: stacks-block-height,
    active: true,
    readings-submitted: u0
  })
  (var-set total-sources u1)
)


