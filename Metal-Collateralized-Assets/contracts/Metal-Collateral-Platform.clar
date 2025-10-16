;; Tokenized Physical Metal Custody Contract
;; This smart contract enables the tokenization of physically stored precious metals (gold, silver, platinum, palladium)
;; Each token represents fractional ownership of audited physical reserves held in certified storage facilities
;; Features include multi-metal support, vault management, role-based access control, and comprehensive audit trails

;; Contract administrator with full governance privileges
(define-constant contract-administrator tx-sender)

;; Permission and authorization error codes
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u101))
(define-constant ERR-MINTER-PERMISSION-REQUIRED (err u102))
(define-constant ERR-AUDITOR-PERMISSION-REQUIRED (err u103))
(define-constant ERR-VAULT-ACCESS-DENIED (err u104))

;; Token balance and transaction error codes
(define-constant ERR-INSUFFICIENT-TOKEN-BALANCE (err u200))
(define-constant ERR-INSUFFICIENT-VAULT-RESERVES (err u201))
(define-constant ERR-TRANSFER-TO-SELF-PROHIBITED (err u202))
(define-constant ERR-TRANSFER-OPERATION-FAILED (err u203))
(define-constant ERR-ALLOWANCE-EXCEEDED (err u204))

;; Input validation error codes
(define-constant ERR-INVALID-AMOUNT-SPECIFIED (err u300))
(define-constant ERR-INVALID-RECIPIENT-ADDRESS (err u301))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u302))
(define-constant ERR-INVALID-STRING-INPUT (err u303))
(define-constant ERR-INVALID-BUFFER-LENGTH (err u304))
(define-constant ERR-INVALID-PRICE-VALUE (err u305))
(define-constant ERR-INVALID-VAULT-IDENTIFIER (err u306))

;; Resource and state management error codes
(define-constant ERR-METAL-TYPE-NOT-FOUND (err u400))
(define-constant ERR-VAULT-NOT-FOUND (err u401))
(define-constant ERR-RESOURCE-ALREADY-EXISTS (err u402))
(define-constant ERR-METAL-TYPE-SUSPENDED (err u403))
(define-constant ERR-VAULT-INACTIVE-STATUS (err u404))
(define-constant ERR-CONTRACT-PAUSED-STATE (err u405))

;; Supported precious metal type identifiers
(define-constant metal-category-gold u1)
(define-constant metal-category-silver u2)
(define-constant metal-category-platinum u3)
(define-constant metal-category-palladium u4)

;; Platform operational parameters and limits
(define-constant maximum-platform-fee-bps u1000)
(define-constant minimum-purity-level-bps u5000)
(define-constant maximum-purity-level-bps u10000)
(define-constant maximum-token-decimals u8)
(define-constant basis-points-scale u10000)
(define-constant maximum-string-characters u100)
(define-constant certificate-hash-size u32)

;; Contract state management variables
(define-data-var is-contract-paused bool false)
(define-data-var total-metal-types-registered uint u0)
(define-data-var current-platform-fee-bps uint u250)

;; Registry storing all tokenized metal type configurations
(define-map registered-metal-types
  { asset-type-id: uint }
  {
    asset-name: (string-ascii 50),
    trading-symbol: (string-ascii 10),
    metal-category: uint,
    purity-percentage: uint,
    circulating-supply: uint,
    token-decimals: uint,
    spot-price-per-gram: uint,
    trading-enabled: bool
  }
)

;; Mapping of user addresses to their token balances for each metal type
(define-map account-balances
  { asset-type-id: uint, account-owner: principal }
  uint
)

;; Approved spending limits for delegated token transfers
(define-map spending-allowances
  { asset-type-id: uint, token-owner: principal, authorized-spender: principal }
  uint
)

;; Physical vault facility records with custody and audit information
(define-map registered-vaults
  { facility-id: uint }
  {
    stored-metal-type: uint,
    available-metal-grams: uint,
    vault-location: (string-ascii 100),
    custody-provider: (string-ascii 100),
    audit-certificate-hash: (buff 32),
    last-audit-block: uint,
    vault-active: bool
  }
)

;; Addresses authorized to mint new tokens backed by physical metal
(define-map authorized-minters
  principal
  bool
)

;; Addresses authorized to perform vault audits and certifications
(define-map authorized-auditors
  principal
  bool
)

;; User-specific access permissions for individual vault facilities
(define-map vault-access-permissions
  { user-principal: principal, facility-id: uint }
  bool
)

;; Retrieves complete configuration details for a specific metal type
(define-read-only (get-asset-details (asset-type-id uint))
  (map-get? registered-metal-types { asset-type-id: asset-type-id })
)

;; Returns the token balance for a specific account and metal type
(define-read-only (get-account-token-balance (asset-type-id uint) (account-owner principal))
  (default-to u0 (map-get? account-balances { asset-type-id: asset-type-id, account-owner: account-owner }))
)

;; Returns the approved spending allowance between owner and spender
(define-read-only (get-spending-allowance (asset-type-id uint) (token-owner principal) (authorized-spender principal))
  (default-to u0 (map-get? spending-allowances { asset-type-id: asset-type-id, token-owner: token-owner, authorized-spender: authorized-spender }))
)

;; Retrieves complete information about a specific vault facility
(define-read-only (get-vault-details (facility-id uint))
  (map-get? registered-vaults { facility-id: facility-id })
)

;; Returns the total circulating supply for a given metal type
(define-read-only (get-circulating-token-supply (asset-type-id uint))
  (match (map-get? registered-metal-types { asset-type-id: asset-type-id })
    asset-info (get circulating-supply asset-info)
    u0
  )
)

;; Checks if the contract is currently in emergency pause state
(define-read-only (check-if-paused)
  (var-get is-contract-paused)
)

;; Verifies if an address has minting privileges
(define-read-only (check-minting-authorization (user-principal principal))
  (default-to false (map-get? authorized-minters user-principal))
)

;; Verifies if an address has auditing privileges
(define-read-only (check-auditing-authorization (user-principal principal))
  (default-to false (map-get? authorized-auditors user-principal))
)

;; Returns the current platform fee rate in basis points
(define-read-only (get-current-fee-rate)
  (var-get current-platform-fee-bps)
)

;; Calculates the platform fee for a given token mint amount
(define-read-only (compute-minting-fee (mint-amount uint))
  (/ (* mint-amount (var-get current-platform-fee-bps)) basis-points-scale)
)

;; Checks if a user has access to a specific vault facility
(define-read-only (check-vault-access-permission (user-principal principal) (facility-id uint))
  (default-to false (map-get? vault-access-permissions { user-principal: user-principal, facility-id: facility-id }))
)

;; Returns the total number of registered metal types in the system
(define-read-only (get-registered-metal-count)
  (var-get total-metal-types-registered)
)

;; Validates if the provided category matches a supported metal type
(define-private (validate-metal-category (metal-category uint))
  (or (is-eq metal-category metal-category-gold)
      (or (is-eq metal-category metal-category-silver)
          (or (is-eq metal-category metal-category-platinum)
              (is-eq metal-category metal-category-palladium))))
)

;; Checks if the transaction sender is the contract administrator
(define-private (verify-admin-privileges)
  (is-eq tx-sender contract-administrator)
)

;; Verifies if a metal type has been registered in the system
(define-private (check-metal-exists (asset-type-id uint))
  (is-some (map-get? registered-metal-types { asset-type-id: asset-type-id }))
)

;; Checks if trading is currently enabled for a specific metal type
(define-private (check-trading-active (asset-type-id uint))
  (match (map-get? registered-metal-types { asset-type-id: asset-type-id })
    asset-info (get trading-enabled asset-info)
    false
  )
)

;; Updates the token balance for a specific account and metal type
(define-private (update-account-balance (asset-type-id uint) (account-owner principal) (updated-balance uint))
  (map-set account-balances { asset-type-id: asset-type-id, account-owner: account-owner } updated-balance)
)

;; Updates the total circulating supply for a metal type
(define-private (update-circulating-supply (asset-type-id uint) (updated-supply uint))
  (map-set registered-metal-types 
    { asset-type-id: asset-type-id }
    (merge 
      (unwrap-panic (map-get? registered-metal-types { asset-type-id: asset-type-id }))
      { circulating-supply: updated-supply }
    )
  )
)

;; Validates that a principal address is not the burn address
(define-private (validate-principal-address (user-principal principal))
  (not (is-eq user-principal 'SP000000000000000000002Q6VF78))
)

;; Checks if a string has non-zero length
(define-private (validate-string-not-empty (input-text (string-ascii 100)))
  (> (len input-text) u0)
)

;; Validates metal name length constraints
(define-private (validate-asset-name (asset-name (string-ascii 50)))
  (and (> (len asset-name) u0) (<= (len asset-name) u50))
)

;; Validates trading symbol length constraints
(define-private (validate-trading-symbol (trading-symbol (string-ascii 10)))
  (and (> (len trading-symbol) u0) (<= (len trading-symbol) u10))
)

;; Validates that a vault identifier is positive
(define-private (validate-vault-identifier (facility-id uint))
  (> facility-id u0)
)

;; Validates that an amount is greater than zero
(define-private (validate-positive-amount (quantity uint))
  (> quantity u0)
)

;; Validates certificate hash buffer size
(define-private (validate-certificate-hash (hash-buffer (buff 32)))
  (is-eq (len hash-buffer) certificate-hash-size)
)

;; Activates emergency pause to halt all contract operations
(define-public (activate-emergency-pause)
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (var-set is-contract-paused true)
    (print { event: "emergency-pause-activated", activated-by: tx-sender })
    (ok true)
  )
)

;; Deactivates emergency pause to resume normal operations
(define-public (deactivate-emergency-pause)
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (var-set is-contract-paused false)
    (print { event: "emergency-pause-deactivated", deactivated-by: tx-sender })
    (ok true)
  )
)

;; Updates the platform minting fee rate in basis points
(define-public (update-platform-fee (new-fee-bps uint))
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (<= new-fee-bps maximum-platform-fee-bps) ERR-INVALID-AMOUNT-SPECIFIED)
    (var-set current-platform-fee-bps new-fee-bps)
    (print { event: "platform-fee-updated", new-fee-bps: new-fee-bps })
    (ok true)
  )
)

;; Grants token minting privileges to a specified address
(define-public (authorize-minter (minter-principal principal))
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (validate-principal-address minter-principal) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-set authorized-minters minter-principal true)
    (print { event: "minter-authorized", minter-address: minter-principal })
    (ok true)
  )
)

;; Revokes token minting privileges from a specified address
(define-public (revoke-minter-authorization (minter-principal principal))
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (validate-principal-address minter-principal) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-delete authorized-minters minter-principal)
    (print { event: "minter-authorization-revoked", minter-address: minter-principal })
    (ok true)
  )
)

;; Grants vault auditing privileges to a specified address
(define-public (authorize-auditor (auditor-principal principal))
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (validate-principal-address auditor-principal) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-set authorized-auditors auditor-principal true)
    (print { event: "auditor-authorized", auditor-address: auditor-principal })
    (ok true)
  )
)

;; Revokes vault auditing privileges from a specified address
(define-public (revoke-auditor-authorization (auditor-principal principal))
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (validate-principal-address auditor-principal) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-delete authorized-auditors auditor-principal)
    (print { event: "auditor-authorization-revoked", auditor-address: auditor-principal })
    (ok true)
  )
)

;; Registers a new tokenized precious metal type in the platform
(define-public (register-metal-asset 
  (asset-name (string-ascii 50))
  (trading-symbol (string-ascii 10))
  (metal-category uint)
  (purity-percentage uint)
  (token-decimals uint)
  (initial-spot-price uint)
)
  (let
    (
      (new-asset-id (+ (var-get total-metal-types-registered) u1))
    )
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (not (var-get is-contract-paused)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (validate-asset-name asset-name) ERR-INVALID-STRING-INPUT)
    (asserts! (validate-trading-symbol trading-symbol) ERR-INVALID-STRING-INPUT)
    (asserts! (validate-metal-category metal-category) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (and (>= purity-percentage minimum-purity-level-bps) (<= purity-percentage maximum-purity-level-bps)) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (<= token-decimals maximum-token-decimals) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (> initial-spot-price u0) ERR-INVALID-PRICE-VALUE)
    
    (map-set registered-metal-types
      { asset-type-id: new-asset-id }
      {
        asset-name: asset-name,
        trading-symbol: trading-symbol,
        metal-category: metal-category,
        purity-percentage: purity-percentage,
        circulating-supply: u0,
        token-decimals: token-decimals,
        spot-price-per-gram: initial-spot-price,
        trading-enabled: true
      }
    )
    (var-set total-metal-types-registered new-asset-id)
    
    (print { 
      event: "metal-asset-registered", 
      asset-id: new-asset-id,
      name: asset-name,
      symbol: trading-symbol 
    })
    (ok new-asset-id)
  )
)

;; Updates the spot price per gram for a specific metal type
(define-public (update-spot-price (asset-type-id uint) (new-spot-price uint))
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (not (var-get is-contract-paused)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (check-metal-exists asset-type-id) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (> new-spot-price u0) ERR-INVALID-PRICE-VALUE)
    
    (map-set registered-metal-types
      { asset-type-id: asset-type-id }
      (merge 
        (unwrap-panic (map-get? registered-metal-types { asset-type-id: asset-type-id }))
        { spot-price-per-gram: new-spot-price }
      )
    )
    
    (print { 
      event: "spot-price-updated", 
      asset-id: asset-type-id, 
      new-price: new-spot-price 
    })
    (ok true)
  )
)

;; Suspends trading for a specific metal type
(define-public (suspend-metal-trading (asset-type-id uint))
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (check-metal-exists asset-type-id) ERR-METAL-TYPE-NOT-FOUND)
    
    (map-set registered-metal-types
      { asset-type-id: asset-type-id }
      (merge 
        (unwrap-panic (map-get? registered-metal-types { asset-type-id: asset-type-id }))
        { trading-enabled: false }
      )
    )
    
    (print { event: "trading-suspended", asset-id: asset-type-id })
    (ok true)
  )
)

;; Resumes trading for a specific metal type
(define-public (resume-metal-trading (asset-type-id uint))
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (check-metal-exists asset-type-id) ERR-METAL-TYPE-NOT-FOUND)
    
    (map-set registered-metal-types
      { asset-type-id: asset-type-id }
      (merge 
        (unwrap-panic (map-get? registered-metal-types { asset-type-id: asset-type-id }))
        { trading-enabled: true }
      )
    )
    
    (print { event: "trading-resumed", asset-id: asset-type-id })
    (ok true)
  )
)

;; Registers a new physical storage vault facility with custody details
(define-public (register-vault-facility
  (facility-id uint)
  (stored-metal-type uint)
  (available-metal-grams uint)
  (vault-location (string-ascii 100))
  (custody-provider (string-ascii 100))
  (audit-certificate-hash (buff 32))
)
  (begin
    (asserts! (or (verify-admin-privileges) (check-minting-authorization tx-sender)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (var-get is-contract-paused)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (validate-vault-identifier facility-id) ERR-INVALID-VAULT-IDENTIFIER)
    (asserts! (check-metal-exists stored-metal-type) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (check-trading-active stored-metal-type) ERR-METAL-TYPE-SUSPENDED)
    (asserts! (validate-positive-amount available-metal-grams) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (validate-string-not-empty vault-location) ERR-INVALID-STRING-INPUT)
    (asserts! (validate-string-not-empty custody-provider) ERR-INVALID-STRING-INPUT)
    (asserts! (validate-certificate-hash audit-certificate-hash) ERR-INVALID-BUFFER-LENGTH)
    (asserts! (is-none (map-get? registered-vaults { facility-id: facility-id })) ERR-RESOURCE-ALREADY-EXISTS)
    
    (map-set registered-vaults
      { facility-id: facility-id }
      {
        stored-metal-type: stored-metal-type,
        available-metal-grams: available-metal-grams,
        vault-location: vault-location,
        custody-provider: custody-provider,
        audit-certificate-hash: audit-certificate-hash,
        last-audit-block: block-height,
        vault-active: true
      }
    )
    
    (print { 
      event: "vault-facility-registered", 
      facility-id: facility-id,
      metal-type: stored-metal-type,
      metal-grams: available-metal-grams 
    })
    (ok true)
  )
)

;; Records completion of a vault audit by an authorized auditor
(define-public (record-vault-audit (facility-id uint))
  (begin
    (asserts! (check-auditing-authorization tx-sender) ERR-AUDITOR-PERMISSION-REQUIRED)
    (asserts! (not (var-get is-contract-paused)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (validate-vault-identifier facility-id) ERR-INVALID-VAULT-IDENTIFIER)
    (asserts! (is-some (map-get? registered-vaults { facility-id: facility-id })) ERR-VAULT-NOT-FOUND)
    
    (map-set registered-vaults
      { facility-id: facility-id }
      (merge 
        (unwrap-panic (map-get? registered-vaults { facility-id: facility-id }))
        { last-audit-block: block-height }
      )
    )
    
    (print { 
      event: "vault-audit-recorded", 
      facility-id: facility-id, 
      auditor: tx-sender,
      block-height: block-height 
    })
    (ok true)
  )
)

;; Grants a user access permissions to a specific vault facility
(define-public (grant-vault-access (user-principal principal) (facility-id uint))
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (validate-principal-address user-principal) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (validate-vault-identifier facility-id) ERR-INVALID-VAULT-IDENTIFIER)
    (asserts! (is-some (map-get? registered-vaults { facility-id: facility-id })) ERR-VAULT-NOT-FOUND)
    
    (map-set vault-access-permissions { user-principal: user-principal, facility-id: facility-id } true)
    
    (print { 
      event: "vault-access-granted", 
      user: user-principal, 
      facility-id: facility-id 
    })
    (ok true)
  )
)

;; Revokes a user's access permissions to a specific vault facility
(define-public (revoke-vault-access (user-principal principal) (facility-id uint))
  (begin
    (asserts! (verify-admin-privileges) ERR-OWNER-ONLY)
    (asserts! (validate-principal-address user-principal) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (validate-vault-identifier facility-id) ERR-INVALID-VAULT-IDENTIFIER)
    
    (map-delete vault-access-permissions { user-principal: user-principal, facility-id: facility-id })
    
    (print { 
      event: "vault-access-revoked", 
      user: user-principal, 
      facility-id: facility-id 
    })
    (ok true)
  )
)

;; Mints new tokens for a metal type with platform fee deduction
(define-public (mint-tokens (asset-type-id uint) (gross-mint-amount uint) (recipient-principal principal))
  (let
    (
      (current-balance (get-account-token-balance asset-type-id recipient-principal))
      (current-supply (get-circulating-token-supply asset-type-id))
      (platform-fee (compute-minting-fee gross-mint-amount))
      (net-mint-amount (- gross-mint-amount platform-fee))
    )
    (asserts! (or (verify-admin-privileges) (check-minting-authorization tx-sender)) ERR-MINTER-PERMISSION-REQUIRED)
    (asserts! (not (var-get is-contract-paused)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (check-metal-exists asset-type-id) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (check-trading-active asset-type-id) ERR-METAL-TYPE-SUSPENDED)
    (asserts! (validate-positive-amount gross-mint-amount) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (validate-principal-address recipient-principal) ERR-INVALID-RECIPIENT-ADDRESS)
    
    (update-account-balance asset-type-id recipient-principal (+ current-balance net-mint-amount))
    (update-circulating-supply asset-type-id (+ current-supply gross-mint-amount))
    
    (if (> platform-fee u0)
      (update-account-balance asset-type-id contract-administrator 
        (+ (get-account-token-balance asset-type-id contract-administrator) platform-fee))
      true
    )
    
    (print { 
      event: "tokens-minted", 
      asset-id: asset-type-id, 
      gross-amount: gross-mint-amount,
      net-amount: net-mint-amount, 
      platform-fee: platform-fee, 
      recipient: recipient-principal,
      minter: tx-sender
    })
    (ok net-mint-amount)
  )
)

;; Burns tokens by removing them from circulation permanently
(define-public (burn-tokens (asset-type-id uint) (burn-amount uint))
  (let
    (
      (current-balance (get-account-token-balance asset-type-id tx-sender))
      (current-supply (get-circulating-token-supply asset-type-id))
    )
    (asserts! (not (var-get is-contract-paused)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (check-metal-exists asset-type-id) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (validate-positive-amount burn-amount) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (>= current-balance burn-amount) ERR-INSUFFICIENT-TOKEN-BALANCE)
    
    (update-account-balance asset-type-id tx-sender (- current-balance burn-amount))
    (update-circulating-supply asset-type-id (- current-supply burn-amount))
    
    (print { 
      event: "tokens-burned", 
      asset-id: asset-type-id, 
      amount: burn-amount, 
      burner: tx-sender 
    })
    (ok true)
  )
)

;; Transfers tokens from sender to recipient address
(define-public (transfer-tokens (asset-type-id uint) (transfer-amount uint) (recipient-principal principal))
  (let
    (
      (sender-balance (get-account-token-balance asset-type-id tx-sender))
      (recipient-balance (get-account-token-balance asset-type-id recipient-principal))
    )
    (asserts! (not (var-get is-contract-paused)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (check-metal-exists asset-type-id) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (check-trading-active asset-type-id) ERR-METAL-TYPE-SUSPENDED)
    (asserts! (validate-positive-amount transfer-amount) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (>= sender-balance transfer-amount) ERR-INSUFFICIENT-TOKEN-BALANCE)
    (asserts! (not (is-eq recipient-principal tx-sender)) ERR-TRANSFER-TO-SELF-PROHIBITED)
    (asserts! (validate-principal-address recipient-principal) ERR-INVALID-RECIPIENT-ADDRESS)
    
    (update-account-balance asset-type-id tx-sender (- sender-balance transfer-amount))
    (update-account-balance asset-type-id recipient-principal (+ recipient-balance transfer-amount))
    
    (print { 
      event: "tokens-transferred", 
      asset-id: asset-type-id, 
      amount: transfer-amount, 
      sender: tx-sender, 
      recipient: recipient-principal 
    })
    (ok true)
  )
)

;; Approves a spender to transfer tokens on behalf of the owner
(define-public (approve-spending (asset-type-id uint) (authorized-spender principal) (approved-amount uint))
  (begin
    (asserts! (not (var-get is-contract-paused)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (check-metal-exists asset-type-id) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (not (is-eq authorized-spender tx-sender)) ERR-TRANSFER-TO-SELF-PROHIBITED)
    (asserts! (validate-principal-address authorized-spender) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (>= approved-amount u0) ERR-INVALID-AMOUNT-SPECIFIED)
    
    (map-set spending-allowances 
      { asset-type-id: asset-type-id, token-owner: tx-sender, authorized-spender: authorized-spender }
      approved-amount
    )
    
    (print { 
      event: "spending-approved", 
      asset-id: asset-type-id, 
      owner: tx-sender, 
      spender: authorized-spender, 
      amount: approved-amount 
    })
    (ok true)
  )
)

;; Transfers tokens using a previously approved allowance
(define-public (transfer-from-allowance (asset-type-id uint) (token-owner principal) (recipient-principal principal) (transfer-amount uint))
  (let
    (
      (owner-balance (get-account-token-balance asset-type-id token-owner))
      (recipient-balance (get-account-token-balance asset-type-id recipient-principal))
      (current-allowance (get-spending-allowance asset-type-id token-owner tx-sender))
    )
    (asserts! (not (var-get is-contract-paused)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (check-metal-exists asset-type-id) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (check-trading-active asset-type-id) ERR-METAL-TYPE-SUSPENDED)
    (asserts! (validate-positive-amount transfer-amount) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (>= owner-balance transfer-amount) ERR-INSUFFICIENT-TOKEN-BALANCE)
    (asserts! (>= current-allowance transfer-amount) ERR-ALLOWANCE-EXCEEDED)
    (asserts! (not (is-eq recipient-principal token-owner)) ERR-TRANSFER-TO-SELF-PROHIBITED)
    (asserts! (validate-principal-address token-owner) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (validate-principal-address recipient-principal) ERR-INVALID-RECIPIENT-ADDRESS)
    
    (update-account-balance asset-type-id token-owner (- owner-balance transfer-amount))
    (update-account-balance asset-type-id recipient-principal (+ recipient-balance transfer-amount))
    
    (map-set spending-allowances 
      { asset-type-id: asset-type-id, token-owner: token-owner, authorized-spender: tx-sender }
      (- current-allowance transfer-amount)
    )
    
    (print { 
      event: "tokens-transferred-from-allowance", 
      asset-id: asset-type-id, 
      amount: transfer-amount, 
      owner: token-owner, 
      recipient: recipient-principal, 
      spender: tx-sender 
    })
    (ok true)
  )
)

;; Mints tokens backed by physical metal reserves in a vault facility
(define-public (mint-vault-backed-tokens (facility-id uint) (mint-amount uint) (recipient-principal principal))
  (let
    (
      (vault-details (unwrap! (map-get? registered-vaults { facility-id: facility-id }) ERR-VAULT-NOT-FOUND))
      (stored-metal-type (get stored-metal-type vault-details))
      (available-reserves (get available-metal-grams vault-details))
    )
    (asserts! (or (verify-admin-privileges) (check-vault-access-permission tx-sender facility-id)) ERR-VAULT-ACCESS-DENIED)
    (asserts! (not (var-get is-contract-paused)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (validate-vault-identifier facility-id) ERR-INVALID-VAULT-IDENTIFIER)
    (asserts! (validate-positive-amount mint-amount) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (validate-principal-address recipient-principal) ERR-INVALID-RECIPIENT-ADDRESS)
    (asserts! (get vault-active vault-details) ERR-VAULT-INACTIVE-STATUS)
    (asserts! (>= available-reserves mint-amount) ERR-INSUFFICIENT-VAULT-RESERVES)
    
    (map-set registered-vaults
      { facility-id: facility-id }
      (merge vault-details { available-metal-grams: (- available-reserves mint-amount) })
    )
    
    (try! (mint-tokens stored-metal-type mint-amount recipient-principal))
    
    (print { 
      event: "vault-backed-tokens-minted", 
      facility-id: facility-id, 
      asset-id: stored-metal-type, 
      amount: mint-amount, 
      recipient: recipient-principal,
      operator: tx-sender
    })
    (ok true)
  )
)

;; Initialize contract with administrator permissions for minting and auditing
(map-set authorized-minters contract-administrator true)
(map-set authorized-auditors contract-administrator true)