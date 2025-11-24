;; title: idProof
;; version: 1.0.0
;; summary: A non-transferable NFT for self-sovereign identity verification
;; description: Mints a unique, non-transferable token for self-sovereign identity,
;; serving as an on-chain zero-knowledge proof of government-issued document validity.

;; traits
;;

;; token definitions
;; Define a non-fungible token for identity proofs
(define-non-fungible-token id-proof uint)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-already-has-identity (err u101))
(define-constant err-not-token-owner (err u102))
(define-constant err-transfer-not-allowed (err u103))
(define-constant err-identity-not-found (err u104))
(define-constant err-invalid-hash (err u105))
(define-constant err-identity-revoked (err u106))

;; data vars
;;
(define-data-var token-id-nonce uint u0)
(define-data-var contract-paused bool false)

;; data maps
;;
;; Map to track which principals have an identity token
(define-map principal-to-token-id principal uint)

;; Map to store identity metadata (hash of verified document)
(define-map identity-metadata
  uint
  {
    document-hash: (buff 32),
    issued-at: uint,
    issuer: principal,
    revoked: bool
  }
)

;; Map to track authorized issuers (can mint tokens)
(define-map authorized-issuers principal bool)

;; public functions
;;

;; Initialize contract with owner as first authorized issuer
(map-set authorized-issuers contract-owner true)

;; Mint a new identity proof token
;; @param recipient: The principal receiving the identity token
;; @param document-hash: Hash of the verified government document (zero-knowledge proof)
(define-public (mint-identity (recipient principal) (document-hash (buff 32)))
  (let
    (
      (token-id (+ (var-get token-id-nonce) u1))
    )
    ;; Check if contract is not paused
    (asserts! (not (var-get contract-paused)) (err u107))

    ;; Check if caller is an authorized issuer
    (asserts! (is-authorized-issuer tx-sender) err-owner-only)

    ;; Check if recipient doesn't already have an identity
    (asserts! (is-none (map-get? principal-to-token-id recipient)) err-already-has-identity)

    ;; Check if document hash is not empty
    (asserts! (> (len document-hash) u0) err-invalid-hash)

    ;; Mint the NFT
    (try! (nft-mint? id-proof token-id recipient))

    ;; Store identity metadata
    (map-set identity-metadata token-id {
      document-hash: document-hash,
      issued-at: stacks-block-height,
      issuer: tx-sender,
      revoked: false
    })

    ;; Map principal to token ID
    (map-set principal-to-token-id recipient token-id)

    ;; Increment nonce
    (var-set token-id-nonce token-id)

    (ok token-id)
  )
)

;; Revoke an identity token (doesn't burn, just marks as revoked)
;; @param token-id: The token ID to revoke
(define-public (revoke-identity (token-id uint))
  (let
    (
      (metadata (unwrap! (map-get? identity-metadata token-id) err-identity-not-found))
    )
    ;; Only the issuer or contract owner can revoke
    (asserts! (or (is-eq tx-sender (get issuer metadata))
                  (is-eq tx-sender contract-owner))
              err-owner-only)

    ;; Mark as revoked
    (map-set identity-metadata token-id (merge metadata { revoked: true }))

    (ok true)
  )
)

;; Add an authorized issuer
;; @param issuer: The principal to authorize
(define-public (add-authorized-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-issuers issuer true))
  )
)

;; Remove an authorized issuer
;; @param issuer: The principal to deauthorize
(define-public (remove-authorized-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-issuers issuer))
  )
)

;; Pause contract (emergency stop)
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Unpause contract
(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Override transfer function to prevent transfers (non-transferable)
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  err-transfer-not-allowed
)

;; read only functions
;;

;; Get the token ID owned by a principal
;; @param owner: The principal to look up
(define-read-only (get-token-id-by-owner (owner principal))
  (map-get? principal-to-token-id owner)
)

;; Get identity metadata by token ID
;; @param token-id: The token ID to look up
(define-read-only (get-identity-metadata (token-id uint))
  (map-get? identity-metadata token-id)
)

;; Get the owner of a token
;; @param token-id: The token ID to look up
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? id-proof token-id))
)

;; Verify if an identity is valid (exists and not revoked)
;; @param owner: The principal to verify
(define-read-only (verify-identity (owner principal))
  (match (map-get? principal-to-token-id owner)
    token-id (match (map-get? identity-metadata token-id)
      metadata (ok (not (get revoked metadata)))
      (ok false)
    )
    (ok false)
  )
)

;; Check if a principal is an authorized issuer
;; @param issuer: The principal to check
(define-read-only (is-authorized-issuer (issuer principal))
  (default-to false (map-get? authorized-issuers issuer))
)

;; Get the current token ID nonce
(define-read-only (get-token-id-nonce)
  (ok (var-get token-id-nonce))
)

;; Check if contract is paused
(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

;; Verify document hash matches (zero-knowledge proof verification)
;; @param owner: The principal whose identity to verify
;; @param submitted-hash: The hash to verify against stored hash
(define-read-only (verify-document-hash (owner principal) (submitted-hash (buff 32)))
  (match (map-get? principal-to-token-id owner)
    token-id (match (map-get? identity-metadata token-id)
      metadata (ok (and
        (is-eq (get document-hash metadata) submitted-hash)
        (not (get revoked metadata))
      ))
      (ok false)
    )
    (ok false)
  )
)

;; private functions
;;
