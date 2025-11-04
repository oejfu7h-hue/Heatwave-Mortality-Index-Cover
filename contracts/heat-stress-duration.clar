;; Heat Stress Duration Contract
;; Tracks consecutive high-WBGT days and applies weighting based on night-time temperature minima
;; Calculates cumulative heat stress exposure for risk assessment

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-unauthorized (err u201))
(define-constant err-invalid-temperature (err u202))
(define-constant err-invalid-duration (err u203))
(define-constant err-event-exists (err u204))
(define-constant err-no-event (err u205))
(define-constant err-invalid-dates (err u206))

;; Heat stress thresholds (in tenths of degrees Celsius)
(define-constant critical-wbgt u320)  ;; 32.0C - Extreme danger threshold
(define-constant high-wbgt u280)      ;; 28.0C - High concern threshold
(define-constant moderate-wbgt u250)  ;; 25.0C - Moderate concern threshold

;; Night-time recovery thresholds (minimum temperature)
(define-constant poor-recovery-min u250)   ;; 25.0C - Poor overnight recovery
(define-constant fair-recovery-min u220)   ;; 22.0C - Fair overnight recovery

;; Weighting multipliers (stored as percentages: 150 = 1.5x)
(define-constant poor-recovery-weight u150)   ;; 1.5x multiplier
(define-constant fair-recovery-weight u120)   ;; 1.2x multiplier
(define-constant good-recovery-weight u100)   ;; 1.0x multiplier

;; Data Variables
(define-data-var admin principal contract-owner)
(define-data-var total-events uint u0)
(define-data-var active-events uint u0)

;; Data Maps
;; Track heat stress events
(define-map heat-events
  { location: (string-ascii 50), event-id: uint }
  {
    start-date: uint,
    end-date: uint,
    duration-days: uint,
    consecutive-critical-days: uint,
    consecutive-high-days: uint,
    weighted-duration: uint,
    max-wbgt-recorded: uint,
    avg-night-min: uint,
    severity-score: uint,
    active: bool,
    recorded-at: uint
  }
)

;; Track daily heat stress data
(define-map daily-heat-data
  { location: (string-ascii 50), date: uint }
  {
    max-wbgt: uint,
    night-min-temp: uint,
    recovery-weight: uint,
    is-critical: bool,
    is-high: bool,
    event-id: (optional uint)
  }
)

;; Location event counters
(define-map location-event-count
  (string-ascii 50)
  uint
)

;; Current active event per location
(define-map active-location-events
  (string-ascii 50)
  uint
)

;; Read-only functions

(define-read-only (get-heat-event (location (string-ascii 50)) (event-id uint))
  (map-get? heat-events { location: location, event-id: event-id })
)

(define-read-only (get-daily-data (location (string-ascii 50)) (date uint))
  (map-get? daily-heat-data { location: location, date: date })
)

(define-read-only (get-location-event-count (location (string-ascii 50)))
  (default-to u0 (map-get? location-event-count location))
)

(define-read-only (get-active-event (location (string-ascii 50)))
  (map-get? active-location-events location)
)

(define-read-only (get-admin)
  (var-get admin)
)

(define-read-only (get-total-events)
  (var-get total-events)
)

(define-read-only (get-active-events)
  (var-get active-events)
)

;; Calculate recovery weight based on night minimum temperature
(define-read-only (calculate-recovery-weight (night-min uint))
  (if (>= night-min poor-recovery-min)
    poor-recovery-weight
    (if (>= night-min fair-recovery-min)
      fair-recovery-weight
      good-recovery-weight
    )
  )
)

;; Determine severity level
(define-read-only (get-severity-level (max-wbgt uint))
  (if (>= max-wbgt critical-wbgt)
    "critical"
    (if (>= max-wbgt high-wbgt)
      "high"
      (if (>= max-wbgt moderate-wbgt)
        "moderate"
        "normal"
      )
    )
  )
)

;; Calculate severity score
(define-read-only (calculate-severity-score (duration uint) (weighted-duration uint) (max-temp uint))
  (let
    (
      (temp-factor (if (>= max-temp critical-wbgt) u300
                     (if (>= max-temp high-wbgt) u200 u100)))
      (duration-factor (* duration u10))
      (weight-factor weighted-duration)
    )
    (+ temp-factor (+ duration-factor weight-factor))
  )
)

;; Check if temperature exceeds threshold
(define-read-only (is-heat-stress-day (max-wbgt uint))
  (>= max-wbgt moderate-wbgt)
)

;; Public functions

;; Record daily heat data
(define-public (record-daily-heat 
  (location (string-ascii 50))
  (date uint)
  (max-wbgt uint)
  (night-min-temp uint)
)
  (let
    (
      (recovery-weight (calculate-recovery-weight night-min-temp))
      (is-critical (>= max-wbgt critical-wbgt))
      (is-high (>= max-wbgt high-wbgt))
      (is-stress-day (is-heat-stress-day max-wbgt))
    )
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (> date u0) err-invalid-dates)
    
    ;; Store daily data
    (map-set daily-heat-data { location: location, date: date } {
      max-wbgt: max-wbgt,
      night-min-temp: night-min-temp,
      recovery-weight: recovery-weight,
      is-critical: is-critical,
      is-high: is-high,
      event-id: none
    })
    
    (ok true)
  )
)

;; Start new heat event
(define-public (start-heat-event
  (location (string-ascii 50))
  (start-date uint)
  (max-wbgt uint)
  (night-min uint)
)
  (let
    (
      (event-count (get-location-event-count location))
      (new-event-id (+ event-count u1))
      (recovery-weight (calculate-recovery-weight night-min))
    )
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (is-heat-stress-day max-wbgt) err-invalid-temperature)
    (asserts! (is-none (map-get? active-location-events location)) err-event-exists)
    
    ;; Create new event
    (map-set heat-events { location: location, event-id: new-event-id } {
      start-date: start-date,
      end-date: start-date,
      duration-days: u1,
      consecutive-critical-days: (if (>= max-wbgt critical-wbgt) u1 u0),
      consecutive-high-days: (if (>= max-wbgt high-wbgt) u1 u0),
      weighted-duration: recovery-weight,
      max-wbgt-recorded: max-wbgt,
      avg-night-min: night-min,
      severity-score: u0,
      active: true,
      recorded-at: stacks-block-height
    })
    
    ;; Update counters
    (map-set location-event-count location new-event-id)
    (map-set active-location-events location new-event-id)
    (var-set total-events (+ (var-get total-events) u1))
    (var-set active-events (+ (var-get active-events) u1))
    
    (ok new-event-id)
  )
)

;; Continue existing heat event
(define-public (continue-heat-event
  (location (string-ascii 50))
  (date uint)
  (max-wbgt uint)
  (night-min uint)
)
  (let
    (
      (event-id (unwrap! (map-get? active-location-events location) err-no-event))
      (event (unwrap! (map-get? heat-events { location: location, event-id: event-id }) err-no-event))
      (recovery-weight (calculate-recovery-weight night-min))
      (new-duration (+ (get duration-days event) u1))
      (new-weighted (+ (get weighted-duration event) recovery-weight))
      (new-max (if (> max-wbgt (get max-wbgt-recorded event)) max-wbgt (get max-wbgt-recorded event)))
      (new-avg-min (/ (+ (* (get avg-night-min event) (get duration-days event)) night-min) new-duration))
    )
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (is-heat-stress-day max-wbgt) err-invalid-temperature)
    (asserts! (get active event) err-no-event)
    
    ;; Update event
    (map-set heat-events { location: location, event-id: event-id } {
      start-date: (get start-date event),
      end-date: date,
      duration-days: new-duration,
      consecutive-critical-days: (if (>= max-wbgt critical-wbgt) 
                                    (+ (get consecutive-critical-days event) u1)
                                    (get consecutive-critical-days event)),
      consecutive-high-days: (if (>= max-wbgt high-wbgt)
                               (+ (get consecutive-high-days event) u1)
                               (get consecutive-high-days event)),
      weighted-duration: new-weighted,
      max-wbgt-recorded: new-max,
      avg-night-min: new-avg-min,
      severity-score: (get severity-score event),
      active: true,
      recorded-at: (get recorded-at event)
    })
    
    (ok true)
  )
)

;; End heat event and calculate final severity
(define-public (end-heat-event (location (string-ascii 50)))
  (let
    (
      (event-id (unwrap! (map-get? active-location-events location) err-no-event))
      (event (unwrap! (map-get? heat-events { location: location, event-id: event-id }) err-no-event))
      (severity (calculate-severity-score 
                  (get duration-days event)
                  (get weighted-duration event)
                  (get max-wbgt-recorded event)))
    )
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (get active event) err-no-event)
    
    ;; Finalize event
    (map-set heat-events { location: location, event-id: event-id }
      (merge event { active: false, severity-score: severity })
    )
    
    ;; Clear active event
    (map-delete active-location-events location)
    (var-set active-events (- (var-get active-events) u1))
    
    (ok severity)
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

;; title: heat-stress-duration
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;


