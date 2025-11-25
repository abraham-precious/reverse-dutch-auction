Reverse Dutch Auction House

Overview

This smart contract implements a Reverse Dutch Auction House on the Stacks blockchain.
In a reverse Dutch auction, a seller lists an item at a maximum starting price, and the price automatically decreases each block until a buyer accepts the current price.
The contract handles:

auction creation

automatic price decay

live price checks

purchasing

cancellation by seller

lifecycle management

Features
✔ Auction Creation

Sellers can list items with:

start-price (uint)

min-price (uint)

duration (uint, in blocks)

Auto-calculated price-drop-per-block

Each auction receives an incrementing ID from auction-nonce.

✔ Dynamic Price Calculation

Price decreases every block by:

price-drop-per-block = (start-price - min-price) / duration


The contract ensures the price:

never goes below min-price,

is recomputed based on real-time block height.

✔ Buying Mechanism

Buyers may purchase at the current price, enforced at execution time:

Checks if auction is active and within block range

Transfers STX from buyer → seller atomically

Deactivates auction once purchased

✔ Auction Cancellation

Seller can cancel an auction anytime before it ends.

✔ Read-Only Queries

get-auction – view full auction struct

get-current-price – compute live decreasing price

is-auction-active – check if still buyable

Error Codes
Error	Meaning
u100 – ERR-NOT-AUTHORIZED	Caller is not the seller
u101 – ERR-AUCTION-NOT-FOUND	Auction ID does not exist
u102 – ERR-AUCTION-EXPIRED	Auction inactive or past end block
u103 – ERR-INVALID-PRICE	Start price ≤ min price
u104 – ERR-INVALID-DURATION	Duration must be > 0
u105 – ERR-PAYMENT-FAILED	STX transfer failed
Data Structures
Variables

auction-nonce — uint counter for auction IDs

Map: auctions

Each auction stores:

{
  seller: principal,
  item-name: string-ascii(64),
  start-price: uint,
  min-price: uint,
  start-block: uint,
  end-block: uint,
  price-drop-per-block: uint,
  active: bool
}

Public Functions
create-auction(item-name, start-price, min-price, duration) → (ok auction-id)

Creates a new auction.

buy(auction-id) → (ok price-paid)

Purchases at current price and closes the auction.

cancel-auction(auction-id) → (ok true)

Seller-only cancellation.

Read-Only Functions
get-auction(auction-id)

Returns auction details.

get-current-price(auction-id)

Returns the real-time decreasing price.

is-auction-active(auction-id)

Returns true if auction is still active and not expired.

Security & Integrity

All auction actions validated with asserts!

No auction can be purchased twice

Automatic clamping prevents price underflow

Only sellers can cancel their own auctions

Intended Use Cases

NFT or digital asset marketplace

Price discovery for perishable/fast-moving items

Automated liquidation mechanisms

Time-sensitive sales with declining prices