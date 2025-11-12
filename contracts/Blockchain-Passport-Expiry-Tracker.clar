(define-constant CONTRACT_OWNER tx-sender)

(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PASSPORT_NOT_FOUND (err u101))
(define-constant ERR_INVALID_EXPIRY_DATE (err u102))
(define-constant ERR_PASSPORT_ALREADY_EXISTS (err u103))
(define-constant ERR_INVALID_PASSPORT_NUMBER (err u104))
(define-constant ERR_TOO_MANY_PASSPORTS (err u105))

(define-constant ERR_INVALID_NOTIFICATION_DAYS (err u106))

(define-constant ERR_INVALID_TRAVEL_DATES (err u108))
(define-constant ERR_INVALID_COUNTRY_CODE (err u109))

(define-map passports
    { owner: principal, passport-number: (string-ascii 20) }
    {
        country: (string-ascii 3),
        issue-date: uint,
        expiry-date: uint,
        status: (string-ascii 10),
        last-updated: uint
    }
)

(define-map user-passports
    principal
    (list 5 (string-ascii 20))
)

(define-data-var total-passports uint u0)
(define-data-var current-block uint u0)

(define-private (get-current-block)
    (var-get current-block)
)

(define-private (increment-block)
    (var-set current-block (+ (var-get current-block) u1))
)

(define-read-only (get-passport (owner principal) (passport-number (string-ascii 20)))
    (ok (map-get? passports { owner: owner, passport-number: passport-number }))
)

(define-read-only (is-passport-expired (owner principal) (passport-number (string-ascii 20)))
    (let ((passport-data (map-get? passports { owner: owner, passport-number: passport-number })))
        (match passport-data
            passport-info
            (let ((expiry-date (get expiry-date passport-info))
                  (current-time (get-current-block)))
                (ok (>= current-time expiry-date)))
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-read-only (get-passport-status (owner principal) (passport-number (string-ascii 20)))
    (let ((passport-data (map-get? passports { owner: owner, passport-number: passport-number })))
        (match passport-data
            passport-info
            (let ((expiry-date (get expiry-date passport-info))
                  (current-time (get-current-block)))
                (if (>= current-time expiry-date)
                    (ok "expired")
                    (ok (get status passport-info))
                )
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-read-only (get-user-passports (owner principal))
    (ok (default-to (list) (map-get? user-passports owner)))
)

(define-read-only (get-total-passports)
    (ok (var-get total-passports))
)

(define-read-only (get-days-until-expiry (owner principal) (passport-number (string-ascii 20)))
    (let ((passport-data (map-get? passports { owner: owner, passport-number: passport-number })))
        (match passport-data
            passport-info
            (let ((expiry-date (get expiry-date passport-info))
                  (current-time (get-current-block)))
                (if (>= current-time expiry-date)
                    (ok u0)
                    (ok (- expiry-date current-time))
                )
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-public (register-passport 
    (passport-number (string-ascii 20))
    (country (string-ascii 3))
    (issue-date uint)
    (expiry-date uint)
)
    (let ((current-time (get-current-block))
          (user-passport-list (default-to (list) (map-get? user-passports tx-sender))))
        (asserts! (> (len passport-number) u0) ERR_INVALID_PASSPORT_NUMBER)
        (asserts! (> expiry-date current-time) ERR_INVALID_EXPIRY_DATE)
        (asserts! (is-none (map-get? passports { owner: tx-sender, passport-number: passport-number })) 
                  ERR_PASSPORT_ALREADY_EXISTS)
        (asserts! (< (len user-passport-list) u5) ERR_TOO_MANY_PASSPORTS)
        
        (map-set passports
            { owner: tx-sender, passport-number: passport-number }
            {
                country: country,
                issue-date: issue-date,
                expiry-date: expiry-date,
                status: "active",
                last-updated: current-time
            }
        )
        
        (match (as-max-len? (append user-passport-list passport-number) u5)
            updated-list (map-set user-passports tx-sender updated-list)
            false
        )
        
        (var-set total-passports (+ (var-get total-passports) u1))
        (increment-block)
        (ok true)
    )
)

(define-public (update-passport-expiry 
    (passport-number (string-ascii 20))
    (new-expiry-date uint)
)
    (let ((passport-data (map-get? passports { owner: tx-sender, passport-number: passport-number }))
          (current-time (get-current-block)))
        (asserts! (is-some passport-data) ERR_PASSPORT_NOT_FOUND)
        (asserts! (> new-expiry-date current-time) ERR_INVALID_EXPIRY_DATE)
        
        (match passport-data
            passport-info
            (begin
                (map-set passports
                    { owner: tx-sender, passport-number: passport-number }
                    (merge passport-info { 
                        expiry-date: new-expiry-date,
                        status: "active",
                        last-updated: current-time 
                    })
                )
                (increment-block)
                (ok true)
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-public (renew-passport 
    (passport-number (string-ascii 20))
    (new-issue-date uint)
    (new-expiry-date uint)
)
    (let ((passport-data (map-get? passports { owner: tx-sender, passport-number: passport-number }))
          (current-time (get-current-block)))
        (asserts! (is-some passport-data) ERR_PASSPORT_NOT_FOUND)
        (asserts! (> new-expiry-date current-time) ERR_INVALID_EXPIRY_DATE)
        (asserts! (<= new-issue-date current-time) ERR_INVALID_EXPIRY_DATE)
        
        (match passport-data
            passport-info
            (begin
                (map-set passports
                    { owner: tx-sender, passport-number: passport-number }
                    (merge passport-info { 
                        issue-date: new-issue-date,
                        expiry-date: new-expiry-date,
                        status: "active",
                        last-updated: current-time 
                    })
                )
                (increment-block)
                (ok true)
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-public (mark-passport-lost (passport-number (string-ascii 20)))
    (let ((passport-data (map-get? passports { owner: tx-sender, passport-number: passport-number }))
          (current-time (get-current-block)))
        (asserts! (is-some passport-data) ERR_PASSPORT_NOT_FOUND)
        
        (match passport-data
            passport-info
            (begin
                (map-set passports
                    { owner: tx-sender, passport-number: passport-number }
                    (merge passport-info { 
                        status: "lost",
                        last-updated: current-time
                    })
                )
                (increment-block)
                (ok true)
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-public (advance-time (blocks uint))
    (begin
        (var-set current-block (+ (var-get current-block) blocks))
        (ok true)
    )
)



(define-map notification-preferences
    { owner: principal, passport-number: (string-ascii 20) }
    { alert-days-before: uint, enabled: bool }
)

(define-public (set-notification-preference 
    (passport-number (string-ascii 20))
    (alert-days-before uint)
)
    (let ((passport-exists (is-some (map-get? passports { owner: tx-sender, passport-number: passport-number }))))
        (asserts! passport-exists ERR_PASSPORT_NOT_FOUND)
        (asserts! (> alert-days-before u0) ERR_INVALID_NOTIFICATION_DAYS)
        (asserts! (<= alert-days-before u365) ERR_INVALID_NOTIFICATION_DAYS)
        
        (map-set notification-preferences
            { owner: tx-sender, passport-number: passport-number }
            { alert-days-before: alert-days-before, enabled: true }
        )
        (ok true)
    )
)

(define-public (toggle-notification 
    (passport-number (string-ascii 20))
    (enabled bool)
)
    (let ((notification-data (map-get? notification-preferences { owner: tx-sender, passport-number: passport-number })))
        (asserts! (is-some notification-data) ERR_PASSPORT_NOT_FOUND)
        
        (match notification-data
            notification-info
            (begin
                (map-set notification-preferences
                    { owner: tx-sender, passport-number: passport-number }
                    (merge notification-info { enabled: enabled })
                )
                (ok true)
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-read-only (get-notification-preference (owner principal) (passport-number (string-ascii 20)))
    (ok (map-get? notification-preferences { owner: owner, passport-number: passport-number }))
)

(define-read-only (check-notification-alerts (owner principal) (passport-number (string-ascii 20)))
    (let ((passport-data (map-get? passports { owner: owner, passport-number: passport-number }))
          (notification-data (map-get? notification-preferences { owner: owner, passport-number: passport-number }))
          (current-time (get-current-block)))
        (match passport-data
            passport-info
            (match notification-data
                notification-info
                (let ((expiry-date (get expiry-date passport-info))
                      (alert-threshold (get alert-days-before notification-info))
                      (is-enabled (get enabled notification-info))
                      (alert-time (- expiry-date alert-threshold)))
                    (if (and is-enabled (>= current-time alert-time) (< current-time expiry-date))
                        (ok { alert: true, days-remaining: (- expiry-date current-time) })
                        (ok { alert: false, days-remaining: (- expiry-date current-time) })
                    )
                )
                (ok { alert: false, days-remaining: (- (get expiry-date passport-info) current-time) })
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-read-only (get-all-notifications (owner principal))
    (let ((passport-list (default-to (list) (map-get? user-passports owner))))
        (ok (map get-notification-data-for-passport passport-list))
    )
)

(define-private (get-notification-data-for-passport (passport-number (string-ascii 20)))
    (let ((alert-result (check-notification-alerts tx-sender passport-number)))
        (match alert-result
            alert-info { passport-number: passport-number, notification-data: alert-info }
            error-code { passport-number: passport-number, notification-data: { alert: false, days-remaining: u0 } }
        )
    )
)


(define-constant ERR_ACCESS_DENIED (err u107))

(define-map passport-authorizations
    { owner: principal, passport-number: (string-ascii 20), authorized-viewer: principal }
    { granted-at: uint, expires-at: uint, is-active: bool }
)

(define-data-var total-authorizations uint u0)

(define-public (grant-access
    (passport-number (string-ascii 20))
    (authorized-viewer principal)
    (duration uint)
)
    (let ((passport-exists (is-some (map-get? passports { owner: tx-sender, passport-number: passport-number })))
          (current-time (get-current-block))
          (expiry-time (+ current-time duration)))
        (asserts! passport-exists ERR_PASSPORT_NOT_FOUND)
        (asserts! (> duration u0) ERR_INVALID_EXPIRY_DATE)
        (asserts! (not (is-eq tx-sender authorized-viewer)) ERR_UNAUTHORIZED)
        
        (map-set passport-authorizations
            { owner: tx-sender, passport-number: passport-number, authorized-viewer: authorized-viewer }
            { granted-at: current-time, expires-at: expiry-time, is-active: true }
        )
        (var-set total-authorizations (+ (var-get total-authorizations) u1))
        (ok true)
    )
)

(define-public (revoke-access
    (passport-number (string-ascii 20))
    (authorized-viewer principal)
)
    (let ((auth-data (map-get? passport-authorizations 
                      { owner: tx-sender, passport-number: passport-number, authorized-viewer: authorized-viewer })))
        (asserts! (is-some auth-data) ERR_PASSPORT_NOT_FOUND)
        
        (match auth-data
            auth-info
            (begin
                (map-set passport-authorizations
                    { owner: tx-sender, passport-number: passport-number, authorized-viewer: authorized-viewer }
                    (merge auth-info { is-active: false })
                )
                (ok true)
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-read-only (check-access-permission
    (owner principal)
    (passport-number (string-ascii 20))
    (viewer principal)
)
    (if (is-eq owner viewer)
        (ok true)
        (let ((auth-data (map-get? passport-authorizations 
                          { owner: owner, passport-number: passport-number, authorized-viewer: viewer }))
              (current-time (get-current-block)))
            (match auth-data
                auth-info
                (ok (and (get is-active auth-info) (< current-time (get expires-at auth-info))))
                (ok false)
            )
        )
    )
)

(define-read-only (get-passport-with-auth
    (owner principal)
    (passport-number (string-ascii 20))
)
    (let ((has-permission (unwrap! (check-access-permission owner passport-number tx-sender) ERR_ACCESS_DENIED)))
        (asserts! has-permission ERR_ACCESS_DENIED)
        (ok (map-get? passports { owner: owner, passport-number: passport-number }))
    )
)


(define-map travel-history
    { owner: principal, passport-number: (string-ascii 20), trip-id: uint }
    {
        destination-country: (string-ascii 3),
        departure-date: uint,
        arrival-date: uint,
        purpose: (string-ascii 50),
        logged-at: uint
    }
)

(define-map passport-trip-count
    { owner: principal, passport-number: (string-ascii 20) }
    uint
)

(define-public (log-travel
    (passport-number (string-ascii 20))
    (destination-country (string-ascii 3))
    (departure-date uint)
    (arrival-date uint)
    (purpose (string-ascii 50))
)
    (let ((passport-exists (is-some (map-get? passports { owner: tx-sender, passport-number: passport-number })))
          (current-time (get-current-block))
          (current-trip-count (default-to u0 (map-get? passport-trip-count 
                                { owner: tx-sender, passport-number: passport-number })))
          (new-trip-id (+ current-trip-count u1)))
        (asserts! passport-exists ERR_PASSPORT_NOT_FOUND)
        (asserts! (> (len destination-country) u0) ERR_INVALID_COUNTRY_CODE)
        (asserts! (> arrival-date departure-date) ERR_INVALID_TRAVEL_DATES)
        (asserts! (<= departure-date current-time) ERR_INVALID_TRAVEL_DATES)
        
        (map-set travel-history
            { owner: tx-sender, passport-number: passport-number, trip-id: new-trip-id }
            {
                destination-country: destination-country,
                departure-date: departure-date,
                arrival-date: arrival-date,
                purpose: purpose,
                logged-at: current-time
            }
        )
        
        (map-set passport-trip-count
            { owner: tx-sender, passport-number: passport-number }
            new-trip-id
        )
        
        (ok new-trip-id)
    )
)

(define-read-only (get-travel-record
    (owner principal)
    (passport-number (string-ascii 20))
    (trip-id uint)
)
    (ok (map-get? travel-history { owner: owner, passport-number: passport-number, trip-id: trip-id }))
)

(define-read-only (get-trip-count
    (owner principal)
    (passport-number (string-ascii 20))
)
    (ok (default-to u0 (map-get? passport-trip-count { owner: owner, passport-number: passport-number })))
)