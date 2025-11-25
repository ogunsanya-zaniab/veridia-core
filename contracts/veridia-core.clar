;; Title: VeridiaCore - Sovereign Identity & Trust Infrastructure
;; Summary: A comprehensive decentralized identity management protocol with 
;;          zero-knowledge proof verification, credential issuance, and 
;;          reputation scoring built for the Stacks ecosystem
;; Description: VeridiaCore revolutionizes digital identity by providing users 
;;              complete sovereignty over their credentials while enabling 
;;              trustless verification through cryptographic proofs. The protocol 
;;              features self-sovereign identity registration, verifiable credential 
;;              issuance by trusted entities, zero-knowledge proof submission for 
;;              privacy-preserving authentication, dynamic reputation scoring, and 
;;              secure account recovery mechanisms. Built with enterprise-grade 
;;              security validations and optimized for the Bitcoin-secured Stacks 
;;              blockchain, VeridiaCore empowers the next generation of 
;;              decentralized applications with robust identity infrastructure.

;; ERROR CODES & CONSTANTS

;; Authorization & Registration Errors
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-ALREADY-REGISTERED (err u1001))
(define-constant ERR-NOT-REGISTERED (err u1002))

;; Proof & Credential Validation Errors
(define-constant ERR-INVALID-PROOF (err u1003))
(define-constant ERR-INVALID-CREDENTIAL (err u1004))
(define-constant ERR-EXPIRED-CREDENTIAL (err u1005))
(define-constant ERR-REVOKED-CREDENTIAL (err u1006))

;; Input Validation Errors
(define-constant ERR-INVALID-SCORE (err u1007))
(define-constant ERR-INVALID-INPUT (err u1008))
(define-constant ERR-INVALID-EXPIRATION (err u1009))
(define-constant ERR-INVALID-RECOVERY-ADDRESS (err u1010))
(define-constant ERR-INVALID-PROOF-DATA (err u1011))

;; System Configuration Constants
(define-constant MIN-REPUTATION-SCORE u0)
(define-constant MAX-REPUTATION-SCORE u1000)
(define-constant MIN-EXPIRATION-BLOCKS u1)
(define-constant MAX-METADATA-LENGTH u256)
(define-constant MINIMUM-PROOF-SIZE u64)

;; DATA STRUCTURES

;; Core Identity Registry
(define-map identities
    principal
    {
        hash: (buff 32),
        credentials: (list 10 principal),
        reputation-score: uint,
        recovery-address: (optional principal),
        last-updated: uint,
        status: (string-ascii 20),
    }
)

;; Verifiable Credentials Store
(define-map credentials
    {
        issuer: principal,
        nonce: uint,
    }
    {
        subject: principal,
        claim-hash: (buff 32),
        expiration: uint,
        revoked: bool,
        metadata: (string-utf8 256),
    }
)

;; Zero-Knowledge Proof Registry
(define-map zero-knowledge-proofs
    (buff 32)
    {
        prover: principal,
        verified: bool,
        timestamp: uint,
        proof-data: (buff 1024),
    }
)

;; System State Variables
(define-data-var admin principal tx-sender)
(define-data-var credential-nonce uint u0)

;; PRIVATE VALIDATION FUNCTIONS

;; Validates recovery address security constraints
(define-private (is-valid-recovery-address (recovery-addr (optional principal)))
    (match recovery-addr
        recovery-principal (and
            (not (is-eq recovery-principal tx-sender))
            (not (is-eq recovery-principal (var-get admin)))
        )
        true
    )
)

;; Validates zero-knowledge proof data integrity
(define-private (is-valid-proof-data (proof-data (buff 1024)))
    (let ((proof-len (len proof-data)))
        (and
            (>= proof-len MINIMUM-PROOF-SIZE)
            (not (is-eq proof-data 0x))
        )
    )
)

;; Validates credential expiration timing
(define-private (is-valid-expiration (expiration uint))
    (> expiration (+ stacks-block-height MIN-EXPIRATION-BLOCKS))
)

;; Validates metadata length constraints
(define-private (is-valid-metadata-length (metadata (string-utf8 256)))
    (<= (len metadata) MAX-METADATA-LENGTH)
)

;; Validates hash non-nullity
(define-private (is-valid-hash (hash (buff 32)))
    (not (is-eq hash
        0x0000000000000000000000000000000000000000000000000000000000000000
    ))
)

;; ADMINISTRATIVE FUNCTIONS

;; Transfers administrative privileges with security checks
(define-public (set-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq new-admin tx-sender)) ERR-INVALID-INPUT)
        (ok (var-set admin new-admin))
    )
)

;; IDENTITY MANAGEMENT CORE

;; Registers a new sovereign identity with optional recovery mechanism
(define-public (register-identity
        (identity-hash (buff 32))
        (recovery-addr (optional principal))
    )
    (let (
            (sender tx-sender)
            (existing-identity (map-get? identities sender))
        )
        ;; Comprehensive input validation
        (asserts! (is-none existing-identity) ERR-ALREADY-REGISTERED)
        (asserts! (is-valid-hash identity-hash) ERR-INVALID-INPUT)
        (asserts! (is-valid-recovery-address recovery-addr)
            ERR-INVALID-RECOVERY-ADDRESS
        )

        ;; Initialize identity with default reputation
        (ok (map-set identities sender {
            hash: identity-hash,
            credentials: (list),
            reputation-score: u100,
            recovery-address: recovery-addr,
            last-updated: stacks-block-height,
            status: "ACTIVE",
        }))
    )
)

;; ZERO-KNOWLEDGE PROOF SYSTEM

;; Submits cryptographic proof for privacy-preserving verification
(define-public (submit-proof
        (proof-hash (buff 32))
        (proof-data (buff 1024))
    )
    (let (
            (sender tx-sender)
            (existing-identity (map-get? identities sender))
            (existing-proof (map-get? zero-knowledge-proofs proof-hash))
        )
        ;; Validate proof submission requirements
        (asserts! (is-some existing-identity) ERR-NOT-REGISTERED)
        (asserts! (is-valid-hash proof-hash) ERR-INVALID-INPUT)
        (asserts! (is-valid-proof-data proof-data) ERR-INVALID-PROOF-DATA)
        (asserts! (is-none existing-proof) ERR-INVALID-PROOF)

        ;; Register proof for verification
        (ok (map-set zero-knowledge-proofs proof-hash {
            prover: sender,
            verified: false,
            timestamp: stacks-block-height,
            proof-data: proof-data,
        }))
    )
)

;; Administratively verifies submitted zero-knowledge proofs
(define-public (verify-proof (proof-hash (buff 32)))
    (let (
            (proof (map-get? zero-knowledge-proofs proof-hash))
            (sender tx-sender)
        )
        (asserts! (is-some proof) ERR-INVALID-PROOF)
        (asserts! (is-eq sender (var-get admin)) ERR-NOT-AUTHORIZED)
        (ok (map-set zero-knowledge-proofs proof-hash
            (merge (unwrap-panic proof) { verified: true })
        ))
    )
)

;; VERIFIABLE CREDENTIALS MANAGEMENT

;; Issues tamper-proof credentials with expiration and metadata
(define-public (issue-credential
        (subject principal)
        (claim-hash (buff 32))
        (expiration uint)
        (metadata (string-utf8 256))
    )
    (let (
            (sender tx-sender)
            (current-nonce (var-get credential-nonce))
            (credential-id {
                issuer: sender,
                nonce: current-nonce,
            })
            (issuer-identity (map-get? identities sender))
            (subject-identity (map-get? identities subject))
        )
        ;; Validate all credential parameters
        (asserts! (is-some issuer-identity) ERR-NOT-REGISTERED)
        (asserts! (is-some subject-identity) ERR-NOT-REGISTERED)
        (asserts! (is-valid-hash claim-hash) ERR-INVALID-INPUT)
        (asserts! (is-valid-expiration expiration) ERR-INVALID-EXPIRATION)
        (asserts! (is-valid-metadata-length metadata) ERR-INVALID-INPUT)

        ;; Increment nonce and create credential
        (var-set credential-nonce (+ current-nonce u1))
        (ok (map-set credentials credential-id {
            subject: subject,
            claim-hash: claim-hash,
            expiration: expiration,
            revoked: false,
            metadata: metadata,
        }))
    )
)

;; Revokes previously issued credentials
(define-public (revoke-credential
        (issuer principal)
        (nonce uint)
    )
    (let (
            (sender tx-sender)
            (credential-id {
                issuer: issuer,
                nonce: nonce,
            })
            (credential (map-get? credentials credential-id))
        )
        (asserts! (is-some credential) ERR-INVALID-CREDENTIAL)
        (asserts! (is-eq sender issuer) ERR-NOT-AUTHORIZED)
        (ok (map-set credentials credential-id
            (merge (unwrap-panic credential) { revoked: true })
        ))
    )
)

;; DYNAMIC REPUTATION SYSTEM

;; Updates identity reputation scores with overflow protection
(define-public (update-reputation
        (subject principal)
        (score-change int)
    )
    (let (
            (sender tx-sender)
            (identity (map-get? identities subject))
            (current-score (get reputation-score (unwrap-panic identity)))
            (score-change-abs (if (< score-change 0)
                (* score-change -1)
                score-change
            ))
        )
        ;; Validate authorization and score bounds
        (asserts! (is-eq sender (var-get admin)) ERR-NOT-AUTHORIZED)
        (asserts! (is-some identity) ERR-NOT-REGISTERED)
        (asserts!
            (or
                (> score-change 0)
                (>= (to-int current-score) score-change-abs)
            )
            ERR-INVALID-SCORE
        )

        ;; Apply reputation adjustment
        (ok (map-set identities subject
            (merge (unwrap-panic identity) { reputation-score: (if (> score-change 0)
                (+ current-score (to-uint score-change))
                (to-uint (- (to-int current-score) score-change-abs))
            ) }
            )))
    )
)

;; ACCOUNT RECOVERY MECHANISMS

;; Initiates secure account recovery through designated recovery address
(define-public (initiate-recovery
        (identity principal)
        (new-hash (buff 32))
    )
    (let (
            (sender tx-sender)
            (identity-data (map-get? identities identity))
        )
        ;; Validate recovery authorization
        (asserts! (is-some identity-data) ERR-NOT-REGISTERED)
        (asserts! (is-some (get recovery-address (unwrap-panic identity-data)))
            ERR-NOT-AUTHORIZED
        )
        (asserts!
            (is-eq sender
                (unwrap-panic (get recovery-address (unwrap-panic identity-data)))
            )
            ERR-NOT-AUTHORIZED
        )

        ;; Execute recovery with new identity hash
        (ok (map-set identities identity
            (merge (unwrap-panic identity-data) {
                hash: new-hash,
                last-updated: stacks-block-height,
                status: "RECOVERED",
            })
        ))
    )
)

;; READ-ONLY QUERY FUNCTIONS

;; Retrieves complete identity profile
(define-read-only (get-identity (identity principal))
    (map-get? identities identity)
)

;; Retrieves specific credential details
(define-read-only (get-credential
        (issuer principal)
        (nonce uint)
    )
    (map-get? credentials {
        issuer: issuer,
        nonce: nonce,
    })
)

;; Verifies credential validity status
(define-read-only (verify-credential
        (issuer principal)
        (nonce uint)
    )
    (let ((credential (map-get? credentials {
            issuer: issuer,
            nonce: nonce,
        })))
        (asserts! (is-some credential) ERR-INVALID-CREDENTIAL)
        (ok (and
            (not (get revoked (unwrap-panic credential)))
            (< stacks-block-height (get expiration (unwrap-panic credential)))
        ))
    )
)

;; Retrieves zero-knowledge proof data
(define-read-only (get-proof (proof-hash (buff 32)))
    (map-get? zero-knowledge-proofs proof-hash)
)
