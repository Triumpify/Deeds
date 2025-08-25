# Virtual Property NFT Smart Contract

A Clarity smart contract for managing virtual property ownership in a metaverse environment on the Stacks blockchain. This contract enables users to mint, list, buy, sell, and transfer virtual land parcels as NFTs with built-in developer fee mechanisms.

## Features

- **NFT-based Property Ownership**: Each property is represented as a unique NFT
- **Property Marketplace**: Built-in listing and purchasing system
- **Developer Fees**: Configurable royalty system for original developers
- **Administrative Controls**: Metaverse maintenance and admin management
- **Price Controls**: Min/max pricing with adjustment delays
- **Transfer Protection**: Prevents self-purchases and unauthorized transfers

## Contract Overview

### Core Components

- **NFT Token**: `property-id` - Unique identifier for each virtual property
- **Property Listings**: Marketplace for buying/selling properties
- **Developer Fees**: Royalty system for original property creators
- **Admin System**: Metaverse administration and maintenance controls

## Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `LAND_MIN_VALUE` | 1 | Minimum property price (microSTX) |
| `LAND_MAX_VALUE` | 1,000,000,000 | Maximum property price (microSTX) |
| `MAX_DEVELOPER_FEE` | 15% | Maximum developer fee percentage |
| `PRICE_ADJUSTMENT_DELAY` | 86,400 | 24-hour delay between price changes |
| `MAX_PROPERTY_NUMBER` | 1,000,000 | Maximum property ID allowed |

## Functions

### Administrative Functions

#### `set-metaverse-admin(new-admin: principal)`
- **Access**: Metaverse creator only
- **Purpose**: Change the metaverse administrator
- **Returns**: `(ok true)` on success

#### `toggle-metaverse-status()`
- **Access**: Metaverse admin only
- **Purpose**: Enable/disable metaverse for maintenance
- **Returns**: `(ok true)` on success

### Core Functions

#### `land-mint(prop-id: uint, fee-percentage: uint)`
- **Purpose**: Mint a new virtual property NFT
- **Parameters**:
  - `prop-id`: Unique property identifier (0 - 1,000,000)
  - `fee-percentage`: Developer fee (0-15%)
- **Requirements**:
  - Property ID must not already exist
  - Fee percentage ≤ 15%
  - Metaverse must be operational
- **Returns**: `(ok true)` on successful mint

#### `land-list(prop-id: uint, land-price: uint)`
- **Purpose**: List a property for sale
- **Parameters**:
  - `prop-id`: Property to list
  - `land-price`: Asking price (1 - 1,000,000,000 microSTX)
- **Requirements**:
  - Must own the property
  - Property not already listed
  - Valid price range
- **Returns**: `(ok true)` on successful listing

#### `adjust-land-price(prop-id: uint, revised-price: uint)`
- **Purpose**: Change the price of a listed property
- **Parameters**:
  - `prop-id`: Listed property ID
  - `revised-price`: New asking price
- **Requirements**:
  - Must own the property
  - 24-hour delay since last price change
  - Valid price range
- **Returns**: `(ok true)` on successful adjustment

#### `remove-property-listing(prop-id: uint)`
- **Purpose**: Remove property from marketplace
- **Requirements**: Must own the listed property
- **Returns**: `(ok true)` on successful removal

#### `land-acquire(prop-id: uint)`
- **Purpose**: Purchase a listed property
- **Requirements**:
  - Property must be listed
  - Cannot buy your own property
  - Sufficient STX balance
- **Process**:
  1. Calculates developer fee (if applicable)
  2. Transfers fee to original developer
  3. Transfers remaining amount to current owner
  4. Transfers NFT to buyer
  5. Removes listing
- **Returns**: `(ok true)` on successful purchase

#### `transfer-property(prop-id: uint, recipient: principal)`
- **Purpose**: Gift/transfer property to another user
- **Requirements**:
  - Must own the property
  - Cannot transfer to yourself
- **Returns**: `(ok true)` on successful transfer

### Read-Only Functions

#### `is-property-listed(prop-id: uint)`
- **Returns**: `true` if property is listed for sale

#### `get-property-listing(prop-id: uint)`
- **Returns**: Property listing details or `none`

#### `get-developer-fee-info(prop-id: uint)`
- **Returns**: Developer fee information for property

#### `calculate-developer-fee(price: uint, percentage: uint)`
- **Returns**: Calculated fee amount

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u101 | `ERR_PROPERTY_NOT_FOR_SALE` | Property is not listed |
| u102 | `ERR_INSUFFICIENT_FUNDS` | Buyer lacks sufficient STX |
| u103 | `ERR_TRANSFER_UNSUCCESSFUL` | NFT transfer failed |
| u104 | `ERR_INVALID_DEVELOPER_FEE` | Fee exceeds 15% maximum |
| u105 | `ERR_ACCESS_RESTRICTED` | Unauthorized access attempt |
| u106 | `ERR_SELF_PURCHASE_BLOCKED` | Cannot buy/transfer to self |
| u107 | `ERR_INVALID_LAND_PRICE` | Price outside valid range |
| u108 | `ERR_PRICE_ADJUSTMENT_RESTRICTED` | 24-hour delay not met |
| u109 | `ERR_METAVERSE_MAINTENANCE` | System under maintenance |
| u110 | `ERR_PROPERTY_ALREADY_LISTED` | Property already on market |
| u111 | `ERR_INVALID_PROPERTY_NUMBER` | Property ID out of range |
| u112 | `ERR_INVALID_ADMIN` | Invalid admin change |

## Usage Examples

### Minting a New Property
```clarity
;; Mint property #12345 with 5% developer fee
(contract-call? .virtual-property land-mint u12345 u5)
```

### Listing Property for Sale
```clarity
;; List property for 1000 STX (1,000,000,000 microSTX)
(contract-call? .virtual-property land-list u12345 u1000000000)
```

### Purchasing Property
```clarity
;; Buy listed property #12345
(contract-call? .virtual-property land-acquire u12345)
```

### Adjusting Price
```clarity
;; Change price to 1500 STX (after 24-hour delay)
(contract-call? .virtual-property adjust-land-price u12345 u1500000000)
```

## Events

The contract emits events for major actions:

- `land-developed`: New property minted
- `property-listed`: Property listed for sale
- `land-price-adjusted`: Price changed
- `property-delisted`: Listing removed
- `land-acquired`: Property purchased
- `property-transferred`: Property gifted/transferred
- `metaverse-admin-changed`: Admin updated

## Security Features

1. **Access Control**: Admin-only functions protected
2. **Self-Transaction Prevention**: Cannot buy/transfer to yourself
3. **Price Validation**: Enforced min/max pricing
4. **Rate Limiting**: 24-hour delay between price adjustments
5. **Maintenance Mode**: System can be paused for updates
6. **Fee Caps**: Maximum 15% developer fee
7. **Property ID Validation**: Enforced ID range limits

## Deployment

1. Deploy the contract to Stacks blockchain
2. The deployer becomes the metaverse creator
3. Set initial metaverse admin (if different from creator)
4. Begin minting properties

