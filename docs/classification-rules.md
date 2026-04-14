# Classification Rules

The `Classify Inquiry` Switch node (Node 07) is the central routing brain of the workflow. It decides which of the three service tracks each inquiry belongs to, or routes the payload to Dead Letter if no track matches. This document explains exactly how that decision is made, how to extend it, and how edge cases are handled.

---

## How Classification Works

Immediately before the Switch, the `Enrich & Generate Tracking ID` Code node (Node 06) builds a single string called `classificationText`:

```javascript
const classificationText = [
  $json.repairType || "",
  $json.description || "",
  $json.urgency || ""
].join(" ").toLowerCase().trim();
```

The Switch then evaluates `classificationText` against three regex patterns in priority order. The **first match wins**. If no pattern matches, the payload exits through the fourth (Unclassified) output and is dead-lettered.

---

## Regex Streams

### Stream 1 -- Urgent Repair (checked first)

```
/\b(crack|bow\s?rehair|bridge|sound\s?post|peg|urgent|varnish)\b/i
```

| Keyword | Rationale |
|---------|-----------|
| `crack` | Catches `crack`, `cracked`, `crack repair`. Time-sensitive -- a crack widens with humidity swings. |
| `bow\s?rehair` | Matches both `bow rehair` and `bowrehair`. One of the shop's top-three recurring jobs. |
| `bridge` | Matches `bridge`, `bridge fitting`, `bridge replacement`. A slipped or warped bridge is an immediate playability issue. |
| `sound\s?post` | Matches both `sound post` and `soundpost` (luthiers write it both ways). Critical structural part. |
| `peg` | Matches `peg`, `peg fitting`, `pegs slipping`. Common seasonal complaint. |
| `urgent` | Customer self-declared urgency. Overrides softer wording in the description. |
| `varnish` | Varnish touch-up and restoration. Not always urgent but lives on this track because it's luthier-bench work. |

### Stream 2 -- Sales/Consignment (checked second)

```
/\b(sell|consign|purchase|buy|for\s+sale|trade)\b/i
```

| Keyword | Rationale |
|---------|-----------|
| `sell` | Customer wants to sell an instrument to the shop or via consignment. |
| `consign` | Matches `consign`, `consignment`. Explicit commerce term. |
| `purchase` | Customer wants to buy -- triggers inventory-list response. |
| `buy` | Shorter variant of `purchase`. Matches `buy`, `buying`, `buyer`. |
| `for\s+sale` | Customer describes instrument "for sale"; they want us to list it. |
| `trade` | Trade-in scenarios -- part sale, part purchase. |

### Stream 3 -- General Appraisal (checked third)

```
/\b(apprais|valuation|worth|authenticate|certificate|general)\b/i
```

| Keyword | Rationale |
|---------|-----------|
| `apprais` | Matches `appraise`, `appraisal`, `appraiser`. Primary term. |
| `valuation` | British/insurance-industry synonym for appraisal. |
| `worth` | Conversational form: "how much is my violin worth?". |
| `authenticate` | Maker authentication requests -- part of the appraisal service. |
| `certificate` | Customer is asking for a written certificate of authenticity or value. |
| `general` | Catch-all for "general question" submissions from the capacity table. |

### Stream 4 -- Unclassified (default)

If none of the three regexes match, the payload takes the fourth Switch output and is routed to the Dead Letter Discord node (Node 08). No customer email is sent -- the shop lead triages manually.

---

## Priority Order Matters

The streams are evaluated in the order **Urgent → Sales → Appraisal**, not evaluated in parallel. This matters when a single `classificationText` would match more than one regex.

| Classification Text | Matches | Winner | Why |
|---------------------|---------|--------|-----|
| `crack repair and also want to sell` | Urgent (`crack`) + Sales (`sell`) | **Urgent Repair** | A damaged instrument is time-sensitive; sales is a follow-up conversation. |
| `appraisal before i consign` | Appraisal (`apprais`) + Sales (`consign`) | **Sales/Consignment** | Sales (stream 2) is evaluated before Appraisal (stream 3). The appraisal is in service of the sale; the card should live on the sales track. |
| `urgent appraisal` | Urgent (`urgent`) + Appraisal (`apprais`) | **Urgent Repair** | Deliberate: if the customer says "urgent," we treat as repair track until a human triages. False positives are easy to re-categorize manually. |

> 💡 **Tip**: The priority ordering was chosen to minimize customer frustration on the most time-sensitive scenarios. When in doubt, the dead-letter path is always available -- over-classifying to Urgent is preferable to silently mis-routing a damaged instrument to a two-week sales queue.

---

## Edge Cases

### Ambiguous Terms

Some words appear in multiple legitimate contexts:

| Term | Risk | Resolution |
|------|------|------------|
| `value` | Could be Sales ("I'd like to know the value before selling") or Appraisal ("I just want to know the value"). | Deliberately **not** in any regex. A bare `value` with no other cue falls to Unclassified and is triaged manually. |
| `quote` | Could be Urgent ("quote for bridge fitting") or Sales ("quote for consignment commission"). | Not in any regex. Customer usually pairs it with a stronger cue (`bridge`, `consign`) that routes correctly. |
| `broken` | Sounds urgent but is vague. | Not in any regex. Customer usually pairs it with `crack`, `peg`, `bridge`, etc. |

If the shop begins to see `value`/`quote`/`broken` submissions landing in the dead-letter queue at a rate higher than one per week, add the term to the most appropriate regex (see [How to Add New Keywords](#how-to-add-new-keywords) below).

### Dual-Match Scenarios

Covered in the priority-order table above. The first-match-wins rule is by design and means the shop can reason about routing by reading the streams top-to-bottom.

### Empty or Whitespace-Only `classificationText`

If `repairType`, `description`, and `urgency` are all empty or whitespace, `classificationText` will be empty. No regex will match, and the payload falls to Unclassified.

> ⚠️ **Note**: Because `repairType` is a **required** field (validated in Node 02), an empty `classificationText` should never happen in production. If it does, the upstream validation is mis-configured.

---

## How to Add New Keywords

To extend any of the three regex streams (e.g., add `fingerboard` to Urgent Repair):

1. Open the workflow in n8n and click **Node 07 (Classify Inquiry)**.
2. Locate the Switch rule for the target stream (Urgent / Sales / Appraisal).
3. Edit the regex to add the new keyword inside the alternation group. For Urgent Repair, add `|fingerboard`:
   ```
   /\b(crack|bow\s?rehair|bridge|sound\s?post|peg|urgent|varnish|fingerboard)\b/i
   ```
4. Save the node, then save the workflow.
5. If the new keyword corresponds to a new repair type, add a row to the `Capacity` sheet so the downstream lookup succeeds. See [`setup-guide.md`](setup-guide.md#adding-a-new-repair-type).
6. Add a test payload to `sample-data/` and run it through the test URL before re-activating.

Keep regexes lowercase and wrap multi-word terms with `\s?` or `\s+` to tolerate both spaced and un-spaced variants (e.g., `sound\s?post`).

---

## How to Add a Fourth Category Stream

To add a new top-level category (e.g., `Rentals`):

1. Open **Node 07 (Classify Inquiry)**. Add a new rule as output #5, placed **before** the Unclassified fallback.
2. Pick a priority slot:
   - If the new category should win over Urgent, place it above the Urgent regex.
   - If it should be a lower priority than existing categories, place it below Appraisal.
3. Add the new output connection in the canvas.
4. Duplicate the `Set Category → Read Capacity → Set Turnaround → Create Card → Send Email` chain for the new category (Nodes 09-12 are a good template).
5. Update the `Capacity` sheet with rows whose `category` column matches the new label.
6. Add a new email template in `email-templates.md` and reference it in the new `Send Email` node.
7. Update [`workflow-overview.md`](workflow-overview.md) and this file with the new stream's keyword table and rationale.

---

## Dead Letter Trigger Summary

The Dead Letter path fires on either of the following conditions:

| Trigger | Node Responsible | Alert Channel |
|---------|------------------|---------------|
| Missing required fields (`name`, `email`, `instrumentType`, or `repairType`) | Node 02 FALSE → Node 03 → Node 04 | Discord (`Reason: MISSING_FIELDS`) |
| No regex match in Node 07 | Node 07 output 4 → Node 08 | Discord (`Reason: UNCLASSIFIED`) |

In both cases, the inquiry is **not** written to the Project Board and the customer is **not** emailed. The shop lead is expected to review the Discord alert, respond manually, and (if the submission revealed a new keyword) extend the regex per [How to Add New Keywords](#how-to-add-new-keywords).
