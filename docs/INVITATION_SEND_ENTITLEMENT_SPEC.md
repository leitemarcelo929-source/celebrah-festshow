# Invitation-send entitlement and accounting — design proposal

**Status:** design only; not activated in the database or customer-facing product.  
**Cost constraint:** implementation must remain within the existing free/local development setup.  
**Commercial constraint:** no package limit or add-on entitlement may be invented from a package name or an order-line quantity.

## Why this needs a separate contract snapshot

The current schema stores commercial order-line quantity and price:

- `order_items.quantity` is the number of commercial units on the order line.
- `order_items.item_name_snapshot` and price fields preserve what was contracted commercially.
- The catalog currently has no structured invitation-send allowance.
- An event can have one order, but an order line quantity is not a reliable measure of how many invitation links a customer may send.

Therefore, `order_items.quantity` must never be used as the invitation-send cap.

## Business meaning to preserve

The existing commercial language describes package quantities as **invitations sent**, not people in a household and not the number of guests physically attending.

The system must distinguish at least these concepts:

1. **Guest record:** one person/contact managed in the event list.
2. **Invitation send:** a successful first delivery/issuance of the invitation link to a recipient.
3. **Resend/reminder:** a later message to the same recipient; it should not silently consume another contracted invitation.
4. **Party size:** the guest's number of attendees; it must not multiply invitation consumption.
5. **Contracted allowance:** the exact entitlement agreed for that event, frozen at contract activation.

## Proposed data model (not yet migrated)

### A. Event contract entitlement snapshot

Create one immutable, versioned entitlement record per event contract revision, containing:

- `tenant_id`, `event_id`, `order_id` and the relevant order-item reference(s).
- `contract_revision` and `activated_at`.
- `invitation_send_limit` as a positive integer for a finite allowance.
- An explicit `invitation_sends_unlimited` boolean, rather than interpreting NULL as unlimited.
- A short `limit_source` value (package, custom agreement, approved add-on, or manual adjustment).
- A minimal human-readable snapshot of the agreed entitlement and approval metadata.

A contract revision is appended when the commercial agreement changes. Historical revisions must not be overwritten. Only one revision may be active for an event at a time.

### B. Immutable invitation-send ledger

Record the first successful send/issuance per event recipient, including:

- `tenant_id`, `event_id`, stable guest reference, recipient identifier fingerprint, first successful timestamp, channel and idempotency key.
- A uniqueness rule that prevents retries or repeated reminders from consuming the allowance again.
- No message body, raw invitation token, or unnecessary personal data in the ledger.
- A retained tombstone/fingerprint strategy so deleting and recreating a guest cannot reset the count.

The counter must be calculated and enforced server-side in one atomic transaction. A client-side count is only informational and cannot authorize a send.

## Rules the implementation must enforce

- Count successful first invitation sends, not guest rows, household members, RSVP responses, reminders or failed attempts.
- Resending/reminding the same recipient does not consume another unit.
- Concurrent sends cannot exceed a finite allowance.
- A failed provider attempt does not consume a unit; the final definition of “successful send” must match the actual delivery integration available at launch.
- Guest deletion, phone edits and retries must not provide a way to reset or evade the allowance.
- Unlimited means explicitly unlimited; zero or missing configuration must fail closed.
- The customer portal must never be able to edit the contract limit or ledger.
- Staff adjustments require an audited contract revision; do not directly edit the current counter.
- Event and tenant scope must be checked on every operation.

## Decisions still required before migration

1. Confirm the precise package allowances from the current commercial offer, including whether Arte Digital is unlimited and the finite packages are 100–300 sends.
2. Decide whether the allowance is attached to one event only (recommended) and how event date changes or event transfers are handled.
3. Define whether an approved add-on can increase the send allowance; do not assume it does.
4. Define how multiple package lines, custom projects, discounts, complimentary pilots and contract upgrades affect the allowance.
5. Confirm the delivery provider's reliable success signal. Until that exists, do not claim that a WhatsApp link was delivered merely because the user clicked a send button.
6. Define the treatment of replacing a recipient (same person/new phone) versus adding a genuinely new recipient.
7. Define cancellation/refund and whether a paid contract can be revised or reinstated.

## Safe implementation sequence

1. Approve the commercial rules above without activating customer-facing promises.
2. Add structured package allowance fields and immutable order/event contract snapshots.
3. Add the send ledger, idempotency, atomic quota enforcement and audit trail.
4. Add pgTAP coverage for finite/unlimited limits, resends, failures, concurrent attempts, deletion/recreation, contract revisions and tenant/event isolation.
5. Add server-side Edge Functions.
6. Integrate the internal send UI and then the client portal.
7. Run full end-to-end tests before generating customer links or advertising the feature.

## Explicit non-goals

- Do not infer invitation allowance from `order_items.quantity`.
- Do not count `guests.party_size` as invitations.
- Do not treat a reminder as a new invitation.
- Do not expose raw send tokens or internal contract data to customers.
- Do not migrate this proposal to a remote database or publish/merge it without authorization.
