;; CAVE - AI-Powered Web3 Wallet Extension
;; A comprehensive smart contract for wallet management, security, and DeFi insights

;; Constants
(define-constant contract-owner tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-WALLET-EXISTS (err u101))
(define-constant ERR-WALLET-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-TRANSACTION-FAILED (err u105))
(define-constant ERR-RATE-LIMIT-EXCEEDED (err u106))
(define-constant ERR-PAUSED (err u107))
(define-constant ERR-INVALID-THRESHOLD (err u108))
(define-constant ERR-SIGNER-EXISTS (err u109))
(define-constant ERR-SIGNER-NOT-FOUND (err u110))
(define-constant ERR-INSUFFICIENT-SIGNATURES (err u111))
(define-constant ERR-INVALID-RISK-SCORE (err u112))
(define-constant ERR-BLACKLISTED (err u113))
(define-constant ERR-INVALID-INPUT (err u114))

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var total-wallets uint u0)
(define-data-var total-transactions uint u0)
(define-data-var platform-fee-rate uint u25) ;; 0.25% = 25 basis points

;; Data Maps
(define-map wallets
    principal
    {
        wallet-id: uint,
        created-at: uint,
        last-activity: uint,
        transaction-count: uint,
        total-volume: uint,
        risk-score: uint,
        ai-insights-enabled: bool,
        auto-approve-limit: uint,
        multi-sig-enabled: bool,
        signature-threshold: uint,
        is-active: bool
    }
)

(define-map wallet-balances
    { owner: principal, asset: (string-ascii 12) }
    { balance: uint, last-updated: uint }
)

(define-map authorized-signers
    { wallet: principal, signer: principal }
    { authorized: bool, added-at: uint }
)

(define-map transaction-history
    { wallet: principal, tx-id: uint }
    {
        recipient: principal,
        amount: uint,
        asset: (string-ascii 12),
        timestamp: uint,
        tx-type: (string-ascii 20),
        status: (string-ascii 10),
        gas-used: uint,
        ai-recommended: bool
    }
)

(define-map ai-insights
    { wallet: principal, insight-id: uint }
    {
        insight-type: (string-ascii 30),
        risk-level: uint,
        recommendation: (string-utf8 256),
        confidence-score: uint,
        created-at: uint,
        acted-upon: bool
    }
)

(define-map rate-limits
    principal
    { requests: uint, window-start: uint }
)

(define-map trusted-contracts
    principal
    { trusted: bool, added-at: uint }
)

(define-map blacklisted-addresses
    principal
    { blacklisted: bool, reason: (string-utf8 128) }
)

(define-map pending-transactions
    { wallet: principal, tx-id: uint }
    {
        recipient: principal,
        amount: uint,
        signatures: (list 10 principal),
        signature-count: uint,
        created-at: uint,
        executed: bool
    }
)

(define-map nft-holdings
    { wallet: principal, nft-contract: principal, token-id: uint }
    { acquired-at: uint, last-valuation: uint }
)

(define-map gas-optimization-settings
    principal
    { max-gas-price: uint, auto-optimize: bool, batch-enabled: bool }
)

;; Read-Only Functions
(define-read-only (get-wallet-info (wallet principal))
    (ok (map-get? wallets wallet))
)

(define-read-only (get-wallet-balance (owner principal) (asset (string-ascii 12)))
    (ok (map-get? wallet-balances { owner: owner, asset: asset }))
)

(define-read-only (get-transaction (wallet principal) (tx-id uint))
    (ok (map-get? transaction-history { wallet: wallet, tx-id: tx-id }))
)

(define-read-only (get-ai-insight (wallet principal) (insight-id uint))
    (ok (map-get? ai-insights { wallet: wallet, insight-id: insight-id }))
)

(define-read-only (is-signer-authorized (wallet principal) (signer principal))
    (match (map-get? authorized-signers { wallet: wallet, signer: signer })
        signer-data (ok (get authorized signer-data))
        (ok false)
    )
)

(define-read-only (is-contract-paused)
    (ok (var-get contract-paused))
)

(define-read-only (is-address-blacklisted (address principal))
    (match (map-get? blacklisted-addresses address)
        blacklist-data (ok (get blacklisted blacklist-data))
        (ok false)
    )
)

(define-read-only (get-total-wallets)
    (ok (var-get total-wallets))
)

(define-read-only (get-total-transactions)
    (ok (var-get total-transactions))
)

(define-read-only (calculate-platform-fee (amount uint))
    (ok (/ (* amount (var-get platform-fee-rate)) u10000))
)

(define-read-only (get-pending-transaction (wallet principal) (tx-id uint))
    (ok (map-get? pending-transactions { wallet: wallet, tx-id: tx-id }))
)

(define-read-only (get-nft-holding (wallet principal) (nft-contract principal) (token-id uint))
    (ok (map-get? nft-holdings { wallet: wallet, nft-contract: nft-contract, token-id: token-id }))
)

;; Private Helper Functions
(define-private (is-wallet-owner (wallet principal))
    (is-eq tx-sender wallet)
)

(define-private (check-rate-limit (user principal))
    (let (
        (current-time stacks-block-height)
        (limit-data (default-to { requests: u0, window-start: current-time } (map-get? rate-limits user)))
        (window-duration u144) ;; ~24 hours in blocks
    )
        (if (> (- current-time (get window-start limit-data)) window-duration)
            (begin
                (map-set rate-limits user { requests: u1, window-start: current-time })
                (ok true)
            )
            (if (< (get requests limit-data) u1000)
                (begin
                    (map-set rate-limits user { requests: (+ (get requests limit-data) u1), window-start: (get window-start limit-data) })
                    (ok true)
                )
                ERR-RATE-LIMIT-EXCEEDED
            )
        )
    )
)

(define-private (validate-principal (address principal))
    (ok (not (is-eq address contract-owner)))
)

(define-private (validate-amount (amount uint))
    (if (> amount u0)
        (ok true)
        ERR-INVALID-AMOUNT
    )
)

(define-private (validate-risk-score (score uint))
    (if (<= score u100)
        (ok true)
        ERR-INVALID-RISK-SCORE
    )
)

(define-private (validate-string-ascii (str (string-ascii 30)))
    (ok (> (len str) u0))
)

(define-private (validate-string-utf8 (str (string-utf8 256)))
    (ok (> (len str) u0))
)

;; Public Functions
(define-public (register-wallet (ai-insights-enabled bool) (auto-approve-limit uint))
    (let (
        (caller tx-sender)
        (wallet-exists (map-get? wallets caller))
        (new-wallet-id (+ (var-get total-wallets) u1))
    )
        (asserts! (is-none wallet-exists) ERR-WALLET-EXISTS)
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (> auto-approve-limit u0) ERR-INVALID-AMOUNT)
        (try! (check-rate-limit caller))
        
        (map-set wallets caller {
            wallet-id: new-wallet-id,
            created-at: stacks-block-height,
            last-activity: stacks-block-height,
            transaction-count: u0,
            total-volume: u0,
            risk-score: u50,
            ai-insights-enabled: ai-insights-enabled,
            auto-approve-limit: auto-approve-limit,
            multi-sig-enabled: false,
            signature-threshold: u1,
            is-active: true
        })
        (var-set total-wallets new-wallet-id)
        (ok new-wallet-id)
    )
)

(define-public (update-wallet-settings (ai-insights-enabled bool) (auto-approve-limit uint))
    (let (
        (caller tx-sender)
        (wallet-data (unwrap! (map-get? wallets caller) ERR-WALLET-NOT-FOUND))
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (> auto-approve-limit u0) ERR-INVALID-AMOUNT)
        
        (map-set wallets caller (merge wallet-data {
            ai-insights-enabled: ai-insights-enabled,
            auto-approve-limit: auto-approve-limit,
            last-activity: stacks-block-height
        }))
        (ok true)
    )
)

(define-public (enable-multi-sig (threshold uint))
    (let (
        (caller tx-sender)
        (wallet-data (unwrap! (map-get? wallets caller) ERR-WALLET-NOT-FOUND))
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (and (> threshold u0) (<= threshold u10)) ERR-INVALID-THRESHOLD)
        
        (map-set wallets caller (merge wallet-data {
            multi-sig-enabled: true,
            signature-threshold: threshold,
            last-activity: stacks-block-height
        }))
        (ok true)
    )
)

(define-public (add-authorized-signer (wallet principal) (signer principal))
    (let (
        (caller tx-sender)
        (wallet-data (unwrap! (map-get? wallets wallet) ERR-WALLET-NOT-FOUND))
        (signer-exists (map-get? authorized-signers { wallet: wallet, signer: signer }))
        (validated-signer signer)
    )
        (asserts! (is-eq caller wallet) ERR-NOT-AUTHORIZED)
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (is-none signer-exists) ERR-SIGNER-EXISTS)
        (asserts! (not (is-eq validated-signer contract-owner)) ERR-INVALID-INPUT)
        
        (map-set authorized-signers { wallet: wallet, signer: validated-signer } {
            authorized: true,
            added-at: stacks-block-height
        })
        (ok true)
    )
)

(define-public (remove-authorized-signer (wallet principal) (signer principal))
    (let (
        (caller tx-sender)
        (validated-signer signer)
        (signer-data (unwrap! (map-get? authorized-signers { wallet: wallet, signer: validated-signer }) ERR-SIGNER-NOT-FOUND))
    )
        (asserts! (is-eq caller wallet) ERR-NOT-AUTHORIZED)
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (not (is-eq validated-signer contract-owner)) ERR-INVALID-INPUT)
        
        (map-delete authorized-signers { wallet: wallet, signer: validated-signer })
        (ok true)
    )
)

(define-public (deposit-funds (asset (string-ascii 12)) (amount uint))
    (let (
        (caller tx-sender)
        (wallet-data (unwrap! (map-get? wallets caller) ERR-WALLET-NOT-FOUND))
        (validated-asset asset)
        (current-balance (default-to { balance: u0, last-updated: stacks-block-height } (map-get? wallet-balances { owner: caller, asset: validated-asset })))
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len validated-asset) u0) ERR-INVALID-INPUT)
        (try! (check-rate-limit caller))
        
        (map-set wallet-balances { owner: caller, asset: validated-asset } {
            balance: (+ (get balance current-balance) amount),
            last-updated: stacks-block-height
        })
        (map-set wallets caller (merge wallet-data {
            last-activity: stacks-block-height,
            total-volume: (+ (get total-volume wallet-data) amount)
        }))
        (ok true)
    )
)

(define-public (withdraw-funds (asset (string-ascii 12)) (amount uint))
    (let (
        (caller tx-sender)
        (wallet-data (unwrap! (map-get? wallets caller) ERR-WALLET-NOT-FOUND))
        (validated-asset asset)
        (balance-data (unwrap! (map-get? wallet-balances { owner: caller, asset: validated-asset }) ERR-INSUFFICIENT-BALANCE))
        (current-balance (get balance balance-data))
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (>= current-balance amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len validated-asset) u0) ERR-INVALID-INPUT)
        
        (map-set wallet-balances { owner: caller, asset: validated-asset } {
            balance: (- current-balance amount),
            last-updated: stacks-block-height
        })
        (map-set wallets caller (merge wallet-data {
            last-activity: stacks-block-height
        }))
        (ok true)
    )
)

(define-public (execute-transaction (recipient principal) (amount uint) (asset (string-ascii 12)) (tx-type (string-ascii 20)))
    (let (
        (caller tx-sender)
        (wallet-data (unwrap! (map-get? wallets caller) ERR-WALLET-NOT-FOUND))
        (validated-asset asset)
        (validated-tx-type tx-type)
        (balance-data (unwrap! (map-get? wallet-balances { owner: caller, asset: validated-asset }) ERR-INSUFFICIENT-BALANCE))
        (current-balance (get balance balance-data))
        (tx-count (get transaction-count wallet-data))
        (new-tx-id (+ tx-count u1))
        (platform-fee (unwrap! (calculate-platform-fee amount) ERR-TRANSACTION-FAILED))
        (total-amount (+ amount platform-fee))
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (>= current-balance total-amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len validated-asset) u0) ERR-INVALID-INPUT)
        (asserts! (> (len validated-tx-type) u0) ERR-INVALID-INPUT)
        (asserts! (not (is-eq recipient contract-owner)) ERR-INVALID-INPUT)
        (asserts! (not (unwrap! (is-address-blacklisted recipient) ERR-TRANSACTION-FAILED)) ERR-BLACKLISTED)
        
        (map-set wallet-balances { owner: caller, asset: validated-asset } {
            balance: (- current-balance total-amount),
            last-updated: stacks-block-height
        })
        
        (map-set transaction-history { wallet: caller, tx-id: new-tx-id } {
            recipient: recipient,
            amount: amount,
            asset: validated-asset,
            timestamp: stacks-block-height,
            tx-type: validated-tx-type,
            status: "completed",
            gas-used: u0,
            ai-recommended: false
        })
        
        (map-set wallets caller (merge wallet-data {
            transaction-count: new-tx-id,
            last-activity: stacks-block-height,
            total-volume: (+ (get total-volume wallet-data) amount)
        }))
        
        (var-set total-transactions (+ (var-get total-transactions) u1))
        (ok new-tx-id)
    )
)

(define-public (create-multi-sig-transaction (recipient principal) (amount uint))
    (let (
        (caller tx-sender)
        (wallet-data (unwrap! (map-get? wallets caller) ERR-WALLET-NOT-FOUND))
        (tx-count (get transaction-count wallet-data))
        (new-tx-id (+ tx-count u1))
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (get multi-sig-enabled wallet-data) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq recipient contract-owner)) ERR-INVALID-INPUT)
        
        (map-set pending-transactions { wallet: caller, tx-id: new-tx-id } {
            recipient: recipient,
            amount: amount,
            signatures: (list caller),
            signature-count: u1,
            created-at: stacks-block-height,
            executed: false
        })
        (ok new-tx-id)
    )
)

(define-public (sign-multi-sig-transaction (wallet principal) (tx-id uint))
    (let (
        (caller tx-sender)
        (validated-wallet wallet)
        (wallet-data (unwrap! (map-get? wallets validated-wallet) ERR-WALLET-NOT-FOUND))
        (signer-auth (unwrap! (map-get? authorized-signers { wallet: validated-wallet, signer: caller }) ERR-NOT-AUTHORIZED))
        (pending-tx (unwrap! (map-get? pending-transactions { wallet: validated-wallet, tx-id: tx-id }) ERR-TRANSACTION-FAILED))
        (current-sigs (get signatures pending-tx))
        (sig-count (get signature-count pending-tx))
        (threshold (get signature-threshold wallet-data))
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (get authorized signer-auth) ERR-NOT-AUTHORIZED)
        (asserts! (not (get executed pending-tx)) ERR-TRANSACTION-FAILED)
        (asserts! (> tx-id u0) ERR-INVALID-INPUT)
        (asserts! (not (is-eq validated-wallet contract-owner)) ERR-INVALID-INPUT)
        
        (map-set pending-transactions { wallet: validated-wallet, tx-id: tx-id } (merge pending-tx {
            signatures: (unwrap! (as-max-len? (append current-sigs caller) u10) ERR-TRANSACTION-FAILED),
            signature-count: (+ sig-count u1)
        }))
        
        (if (>= (+ sig-count u1) threshold)
            (ok true)
            (ok false)
        )
    )
)

(define-public (record-ai-insight (insight-type (string-ascii 30)) (risk-level uint) (recommendation (string-utf8 256)) (confidence-score uint))
    (let (
        (caller tx-sender)
        (wallet-data (unwrap! (map-get? wallets caller) ERR-WALLET-NOT-FOUND))
        (insight-id (+ (get transaction-count wallet-data) u1))
        (validated-insight-type insight-type)
        (validated-recommendation recommendation)
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (get ai-insights-enabled wallet-data) ERR-NOT-AUTHORIZED)
        (asserts! (<= risk-level u100) ERR-INVALID-RISK-SCORE)
        (asserts! (<= confidence-score u100) ERR-INVALID-RISK-SCORE)
        (asserts! (> (len validated-insight-type) u0) ERR-INVALID-INPUT)
        (asserts! (> (len validated-recommendation) u0) ERR-INVALID-INPUT)
        
        (map-set ai-insights { wallet: caller, insight-id: insight-id } {
            insight-type: validated-insight-type,
            risk-level: risk-level,
            recommendation: validated-recommendation,
            confidence-score: confidence-score,
            created-at: stacks-block-height,
            acted-upon: false
        })
        (ok insight-id)
    )
)

(define-public (update-risk-score (new-score uint))
    (let (
        (caller tx-sender)
        (wallet-data (unwrap! (map-get? wallets caller) ERR-WALLET-NOT-FOUND))
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (<= new-score u100) ERR-INVALID-RISK-SCORE)
        
        (map-set wallets caller (merge wallet-data {
            risk-score: new-score,
            last-activity: stacks-block-height
        }))
        (ok true)
    )
)

(define-public (register-nft (nft-contract principal) (token-id uint) (valuation uint))
    (let (
        (caller tx-sender)
        (wallet-data (unwrap! (map-get? wallets caller) ERR-WALLET-NOT-FOUND))
        (validated-nft-contract nft-contract)
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (> token-id u0) ERR-INVALID-AMOUNT)
        (asserts! (> valuation u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq validated-nft-contract contract-owner)) ERR-INVALID-INPUT)
        
        (map-set nft-holdings { wallet: caller, nft-contract: validated-nft-contract, token-id: token-id } {
            acquired-at: stacks-block-height,
            last-valuation: valuation
        })
        (ok true)
    )
)

(define-public (set-gas-optimization (max-gas-price uint) (auto-optimize bool) (batch-enabled bool))
    (let (
        (caller tx-sender)
    )
        (asserts! (not (var-get contract-paused)) ERR-PAUSED)
        (asserts! (> max-gas-price u0) ERR-INVALID-AMOUNT)
        
        (map-set gas-optimization-settings caller {
            max-gas-price: max-gas-price,
            auto-optimize: auto-optimize,
            batch-enabled: batch-enabled
        })
        (ok true)
    )
)

;; Admin Functions
(define-public (toggle-contract-pause)
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-paused (not (var-get contract-paused)))
        (ok (var-get contract-paused))
    )
)

(define-public (update-platform-fee (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-rate u1000) ERR-INVALID-AMOUNT)
        (var-set platform-fee-rate new-rate)
        (ok true)
    )
)

(define-public (add-trusted-contract (contract-address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq contract-address contract-owner)) ERR-INVALID-INPUT)
        (map-set trusted-contracts contract-address { trusted: true, added-at: stacks-block-height })
        (ok true)
    )
)

(define-public (blacklist-address (address principal) (reason (string-utf8 128)))
    (let (
        (validated-reason reason)
    )
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq address contract-owner)) ERR-INVALID-INPUT)
        (asserts! (> (len validated-reason) u0) ERR-INVALID-INPUT)
        (map-set blacklisted-addresses address { blacklisted: true, reason: validated-reason })
        (ok true)
    )
)

(define-public (remove-from-blacklist (address principal))
    (let (
        (validated-address address)
    )
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq validated-address contract-owner)) ERR-INVALID-INPUT)
        (map-delete blacklisted-addresses validated-address)
        (ok true)
    )
)