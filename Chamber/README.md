# Chamber - Secure Room Management System

A Clarity smart contract for the Stacks blockchain that implements a secure room (chamber) management system with granular access controls and comprehensive audit logging.

## Overview

Chamber provides a decentralized system for creating and managing secure spaces with role-based access control. Each chamber can be secured or released by authorized users, and all operations are permanently recorded on-chain for full auditability.

## Features

- **Chamber Creation**: Create unlimited secure chambers with custom titles
- **Access Control**: Fine-grained permissions for securing and releasing chambers
- **Keeper System**: Each chamber has a designated keeper (owner) with full administrative rights
- **Credential Management**: Issue and revoke access credentials to other users
- **Audit Trail**: Complete chronicle of all operations with timestamps and operators
- **Keeper Transfer**: Transfer ownership of chambers to other principals
- **Status Tracking**: Query chamber status and access permissions

## Core Concepts

### Chambers
Chambers are secure spaces with the following properties:
- Unique ID
- Title (up to 50 ASCII characters)
- Keeper (owner principal)
- Security status (secured/released)
- Creation timestamp
- Last modification timestamp

### Access Credentials
Users can be granted specific permissions:
- **can-secure**: Permission to lock/secure a chamber
- **can-release**: Permission to unlock/release a chamber
- Credentials track when and by whom they were issued

### Chronicle
Every operation is logged with:
- Operation type
- Operator (principal who performed the action)
- Timestamp (Stacks block height)
- Sequential ordering per chamber

## Public Functions

### `create-chamber`
```clarity
(create-chamber (title (string-ascii 50)))
```
Creates a new chamber with the caller as keeper.

**Returns**: `(ok uint)` - The new chamber ID

**Example**:
```clarity
(contract-call? .chamber create-chamber "Vault Alpha")
;; Returns: (ok u1)
```

---

### `secure-chamber`
```clarity
(secure-chamber (chamber-id uint))
```
Locks/secures a chamber. Caller must be the keeper or have `can-secure` permission.

**Returns**: `(ok true)` on success

**Errors**:
- `err-not-found` (u101): Chamber doesn't exist
- `err-unauthorized` (u102): Caller lacks permission
- `err-chamber-secured` (u104): Chamber already secured

---

### `release-chamber`
```clarity
(release-chamber (chamber-id uint))
```
Unlocks/releases a chamber. Caller must be the keeper or have `can-release` permission.

**Returns**: `(ok true)` on success

**Errors**:
- `err-not-found` (u101): Chamber doesn't exist
- `err-unauthorized` (u102): Caller lacks permission
- `err-chamber-released` (u105): Chamber already released

---

### `issue-clearance`
```clarity
(issue-clearance (chamber-id uint) (user principal) (can-secure bool) (can-release bool))
```
Grants access credentials to a user. Only the chamber keeper can issue clearances.

**Returns**: `(ok true)` on success

**Example**:
```clarity
;; Grant both secure and release permissions
(contract-call? .chamber issue-clearance u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 true true)

;; Grant only secure permission
(contract-call? .chamber issue-clearance u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 true false)
```

---

### `revoke-credential`
```clarity
(revoke-credential (chamber-id uint) (user principal))
```
Revokes all access credentials for a user. Only the chamber keeper can revoke credentials.

**Returns**: `(ok true)` on success

---

### `transfer-keepership`
```clarity
(transfer-keepership (chamber-id uint) (new-keeper principal))
```
Transfers ownership of a chamber to another principal. Only the current keeper can transfer keepership.

**Returns**: `(ok true)` on success

---

### `update-chamber-title`
```clarity
(update-chamber-title (chamber-id uint) (new-title (string-ascii 50)))
```
Updates the title of a chamber. Only the keeper can update the title.

**Returns**: `(ok true)` on success

## Read-Only Functions

### `get-chamber`
```clarity
(get-chamber (chamber-id uint))
```
Retrieves complete chamber information.

**Returns**: `(ok (optional {...}))` - Chamber data or none

---

### `get-chamber-status`
```clarity
(get-chamber-status (chamber-id uint))
```
Gets the security status of a chamber.

**Returns**: `(ok bool)` - true if secured, false if released

---

### `get-access-credential`
```clarity
(get-access-credential (chamber-id uint) (user principal))
```
Retrieves access credentials for a specific user and chamber.

**Returns**: `(ok (optional {...}))` - Credential data or none

---

### `get-chamber-counter`
```clarity
(get-chamber-counter)
```
Returns the total number of chambers created.

**Returns**: `(ok uint)` - Total chamber count

---

### `is-chamber-keeper`
```clarity
(is-chamber-keeper (chamber-id uint) (user principal))
```
Checks if a user is the keeper of a chamber.

**Returns**: `(ok bool)` - true if user is keeper

---

### `can-user-secure`
```clarity
(can-user-secure (chamber-id uint) (user principal))
```
Checks if a user has permission to secure a chamber.

**Returns**: `(ok bool)` - true if user can secure

---

### `can-user-release`
```clarity
(can-user-release (chamber-id uint) (user principal))
```
Checks if a user has permission to release a chamber.

**Returns**: `(ok bool)` - true if user can release

---

### `get-chamber-chronicle-entry`
```clarity
(get-chamber-chronicle-entry (chamber-id uint) (sequence uint))
```
Retrieves a specific chronicle entry by sequence number.

**Returns**: `(ok (optional {...}))` - Chronicle entry or none

---

### `get-chamber-chronicle-count`
```clarity
(get-chamber-chronicle-count (chamber-id uint))
```
Returns the total number of chronicle entries for a chamber.

**Returns**: `(ok uint)` - Chronicle entry count

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation requires keeper privileges |
| u101 | err-not-found | Chamber or credential not found |
| u102 | err-unauthorized | User lacks required permissions |
| u103 | err-already-exists | Resource already exists |
| u104 | err-chamber-secured | Chamber is already secured |
| u105 | err-chamber-released | Chamber is already released |
| u106 | err-invalid-time | Invalid timestamp provided |

## Usage Examples

### Creating and Managing a Chamber

```clarity
;; 1. Create a chamber
(contract-call? .chamber create-chamber "Executive Vault")
;; Returns: (ok u1)

;; 2. Secure the chamber
(contract-call? .chamber secure-chamber u1)
;; Returns: (ok true)

;; 3. Grant access to another user
(contract-call? .chamber issue-clearance u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 true true)
;; Returns: (ok true)

;; 4. Release the chamber
(contract-call? .chamber release-chamber u1)
;; Returns: (ok true)

;; 5. Check chamber status
(contract-call? .chamber get-chamber-status u1)
;; Returns: (ok false)
```

### Querying Chamber Information

```clarity
;; Get complete chamber data
(contract-call? .chamber get-chamber u1)

;; Check if user has permissions
(contract-call? .chamber can-user-secure u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Review audit trail
(contract-call? .chamber get-chamber-chronicle-count u1)
(contract-call? .chamber get-chamber-chronicle-entry u1 u0)
```

## Chronicle Operations

All operations are automatically logged with the following operation types:
- `"created"` - Chamber creation
- `"secured"` - Chamber secured/locked
- `"released"` - Chamber released/unlocked
- `"clearance-issued"` - Access credential granted
- `"clearance-revoked"` - Access credential revoked
- `"keeper-transfer"` - Ownership transferred
- `"title-updated"` - Chamber title changed

## Security Considerations

1. **Keeper Authority**: The keeper has absolute control over a chamber, including credential management and ownership transfer
2. **Immutable Chronicle**: All operations are permanently recorded and cannot be deleted or modified
3. **Timestamp Reliability**: Uses Stacks block height for tamper-proof timestamps
4. **Permission Granularity**: Secure and release permissions are independent, allowing fine-grained access control

## Development and Testing

### Prerequisites
- Clarinet CLI
- Stacks blockchain node (for mainnet/testnet deployment)

### Local Testing
```bash
# Run tests
clarinet test

# Check contract syntax
clarinet check

# Open Clarinet console
clarinet console
```

### Deployment
```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Use Cases

- **Digital Asset Vaults**: Secure storage spaces for high-value digital assets
- **Multi-Signature Access Control**: Distributed permission systems
- **Time-Locked Rooms**: Scheduled access control with external time oracles
- **Collaborative Workspaces**: Shared secure environments with role-based access
- **Audit-Required Systems**: Environments requiring complete operational transparency