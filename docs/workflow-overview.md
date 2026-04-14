# Workflow Architecture Overview

A 23-node n8n workflow that ingests inquiries via webhook, validates the payload, classifies each submission into one of three service tracks (Urgent Repair, Sales/Consignment, General Appraisal), enriches it with a tracking ID and workshop turnaround data read from Google Sheets, creates a project-board card, and emails the customer a branded confirmation. Submissions with missing fields or no regex match are diverted to a dead-letter path that posts a Discord alert.

---

## Architecture Diagram

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                RESONANCE STRINGED INSTRUMENTS — INQUIRY & TRIAGE SYSTEM                │
│                                                                                        │
│  ┌─────────────────────────┐                                                           │
│  │ [01] Webhook Intake     │  POST /webhook/rsi-inquiry                                │
│  └────────────┬────────────┘                                                           │
│               │                                                                        │
│               ▼                                                                        │
│  ┌─────────────────────────┐                                                           │
│  │ [02] Validate Required  │  name, email, instrumentType, repairType all present?    │
│  │      Fields (IF)        │                                                           │
│  └─────┬──────────────┬────┘                                                           │
│        │ FALSE        │ TRUE                                                           │
│        ▼              ▼                                                                │
│  ┌──────────┐  ┌──────────────────────────┐                                            │
│  │ [03]     │  │ [06] Enrich & Generate   │  Build classificationText,                 │
│  │ Build    │  │      Tracking ID (Code)  │  trackingId = RSI-YYYYMMDD-XXXX            │
│  │ Dead     │  └─────────────┬────────────┘                                            │
│  │ Letter   │                ▼                                                         │
│  │ Payload  │  ┌──────────────────────────┐                                            │
│  │ (Set)    │  │ [07] Classify Inquiry    │  Regex on classificationText;              │
│  └────┬─────┘  │      (Switch — 4 out)    │  4 outputs: Urgent, Sales,                 │
│       ▼        └──┬─────┬─────┬─────┬─────┘  Appraisal, Unclassified                   │
│  ┌──────────┐    │    │    │    │                                                     │
│  │ [04]     │    │    │    │    └─────────────┐                                        │
│  │ Dead     │    │    │    │                  ▼                                        │
│  │ Letter   │    │    │    │            ┌──────────┐                                   │
│  │ Discord  │    │    │    │            │ [08]     │                                   │
│  │ (Missing │    │    │    │            │ Dead     │                                   │
│  │  Fields) │    │    │    │            │ Letter   │                                   │
│  └──────────┘    │    │    │            │ Discord  │                                   │
│                  │    │    │            │ (Unclass)│                                   │
│                  ▼    ▼    ▼            └──────────┘                                   │
│             ┌──────┐┌──────┐┌──────┐                                                   │
│             │ [09] ││ [13] ││ [17] │  Set category label + priority                    │
│             │ Set  ││ Set  ││ Set  │                                                   │
│             │ Cat  ││ Cat  ││ Cat  │                                                   │
│             │ Urg  ││ Sales││ Apprs│                                                   │
│             └──┬───┘└──┬───┘└──┬───┘                                                   │
│                ▼       ▼       ▼                                                       │
│             ┌──────┐┌──────┐┌──────┐                                                   │
│             │ [10] ││ [14] ││ [18] │  Read Capacity sheet, filter                      │
│             │ Read ││ Read ││ Read │  by repairType match                              │
│             │ Cap  ││ Cap  ││ Cap  │                                                   │
│             └──┬───┘└──┬───┘└──┬───┘                                                   │
│                ▼       ▼       ▼                                                       │
│             ┌──────┐┌──────┐┌──────┐                                                   │
│             │ [11] ││ [15] ││ [19] │  Set turnaround, queueStatus,                     │
│             │ Set  ││ Set  ││ Set  │  workshopNote, dueDate                            │
│             │ Turn ││ Turn ││ Turn │                                                   │
│             └──┬───┘└──┬───┘└──┬───┘                                                   │
│                ▼       ▼       ▼                                                       │
│             ┌──────┐┌──────┐┌──────┐                                                   │
│             │ [12] ││ [16] ││ [20] │  Append row to Project Board                      │
│             │ Card ││ Card ││ Card │                                                   │
│             │ Sht  ││ Sht  ││ Sht  │                                                   │
│             └──┬───┘└──┬───┘└──┬───┘                                                   │
│                ▼       ▼       ▼                                                       │
│             ┌──────┐┌──────┐┌──────┐                                                   │
│             │ [21] ││ [22] ││ [23] │  Send category-specific                           │
│             │ Email││ Email││ Email│  confirmation to customer                         │
│             │ Urg  ││ Sales││ Apprs│                                                   │
│             └──────┘└──────┘└──────┘                                                   │
│                                                                                        │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## Node Reference

| # | Name | Type | Purpose |
|---|------|------|---------|
| 01 | Webhook Intake | `webhook` | Entry point; receives JSON `POST` from the website inquiry form. Path: `rsi-inquiry`, Method: `POST`. |
| 02 | Validate Required Fields | `if` | Confirms `name`, `email`, `instrumentType`, and `repairType` are present and non-empty (AND logic). |
| 03 | Build Dead Letter Payload | `set` | On validation FALSE, builds `{ reason: "MISSING_FIELDS", missing, rawPayload, submittedAt }`. |
| 04 | Dead Letter Discord (Missing Fields) | `discord` | Posts an embed to the Dead Letter Discord channel flagging the missing-fields payload. |
| 05 | -- | -- | (reserved / spacing) |
| 06 | Enrich & Generate Tracking ID | `code` | Builds `classificationText` (lowercased `repairType + description + urgency`) and `trackingId = RSI-YYYYMMDD-XXXX`. |
| 07 | Classify Inquiry | `switch` | Four-output Switch on `classificationText`; regex streams for Urgent, Sales, Appraisal; fallback to Unclassified. |
| 08 | Dead Letter Discord (Unclassified) | `discord` | Posts an embed to the Dead Letter Discord channel flagging an unclassified payload. |
| 09 | Set Category - Urgent | `set` | Sets `categoryLabel: "Urgent Repair"`, `priority: "High"`, `status: "Intake"`. |
| 10 | Read Capacity - Urgent | `googleSheets` | Reads `Capacity` tab filtered by matching `repairType`, category `Urgent Repair`. |
| 11 | Set Turnaround - Urgent | `set` | Attaches `turnaround`, `queueStatus`, `workshopNote`, `dueDate` (submittedAt + turnaround days). |
| 12 | Create Card - Urgent | `googleSheets` | Appends a row to the `Project Board` tab with all 14 tracked columns. |
| 13 | Set Category - Sales | `set` | Sets `categoryLabel: "Sales/Consignment"`, `priority: "Normal"`, `status: "Intake"`. |
| 14 | Read Capacity - Sales | `googleSheets` | Reads `Capacity` tab filtered by matching `repairType`, category `Sales/Consignment`. |
| 15 | Set Turnaround - Sales | `set` | Attaches `turnaround`, `queueStatus`, `workshopNote`, `dueDate`. |
| 16 | Create Card - Sales | `googleSheets` | Appends a row to the `Project Board` tab. |
| 17 | Set Category - Appraisal | `set` | Sets `categoryLabel: "General Appraisal"`, `priority: "Normal"`, `status: "Intake"`. |
| 18 | Read Capacity - Appraisal | `googleSheets` | Reads `Capacity` tab filtered by matching `repairType`, category `General Appraisal`. |
| 19 | Set Turnaround - Appraisal | `set` | Attaches `turnaround`, `queueStatus`, `workshopNote`, `dueDate`. |
| 20 | Create Card - Appraisal | `googleSheets` | Appends a row to the `Project Board` tab. |
| 21 | Send Email - Urgent | `emailSend` | Sends the Urgent Repair confirmation template (SMTP: `RSI SMTP`). |
| 22 | Send Email - Sales | `emailSend` | Sends the Sales/Consignment confirmation template. |
| 23 | Send Email - Appraisal | `emailSend` | Sends the General Appraisal confirmation template. |

> 📝 **Note**: Node number 05 is reserved for visual spacing in the canvas layout; the workflow contains 23 functional nodes numbered 01-04 and 06-23.

---

## Classification Logic

The `Classify Inquiry` Switch node (Node 07) evaluates the lowercased `classificationText` (repairType + description + urgency joined with spaces) against three regex patterns in priority order. The first match wins. If nothing matches, the payload exits through the fourth (Unclassified) output.

### Priority Order

1. **Urgent Repair** -- checked first so that combined inquiries like "crack repair, also interested in selling" are always routed to repair (a damaged instrument is time-sensitive; sales can wait).
2. **Sales/Consignment** -- checked second; catches commerce-only inquiries.
3. **General Appraisal** -- checked third; catches valuation and authentication requests.
4. **Unclassified** -- default; payload is dead-lettered with a Discord alert.

### Keyword Summary

| Stream | Primary Keywords | Why |
|--------|------------------|-----|
| Urgent Repair | `crack`, `bow rehair`, `bridge`, `sound ?post`, `peg`, `urgent`, `varnish` | Covers the shop's seven core repair services plus the customer-declared urgency flag. |
| Sales/Consignment | `sell`, `consign`, `purchase`, `buy`, `for sale`, `trade` | Catches both directions of the transaction (selling *to* the shop and buying *from* the shop). |
| General Appraisal | `apprais`, `valuation`, `worth`, `authenticate`, `certificate`, `general` | Covers AMIS-format written appraisals, authentications, and unclassifiable general questions. |

Full regex sources, rationale, and edge-case handling are in [`classification-rules.md`](classification-rules.md).

---

## Data Schemas

### Inbound Webhook Payload

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `name` | string | Yes | Customer's full name. |
| `email` | string | Yes | Contact email for the confirmation. |
| `phone` | string | No | Contact phone; stored on the card. |
| `instrumentType` | string | Yes | Instrument family (Violin, Viola, Cello, Bass). |
| `repairType` | string | Yes | Short label (e.g., `bow rehair`, `crack repair`). |
| `description` | string | No | Free-form detail from the customer. |
| `urgency` | string | No | Self-declared urgency hint. |

### Capacity Sheet (`RSI Workshop Capacity` → `Capacity` tab)

| Column | Type | Description |
|--------|------|-------------|
| `repairType` | string | Matches the inbound `repairType` (lowercased) for the lookup. |
| `category` | string | One of `Urgent Repair`, `Sales/Consignment`, `General Appraisal`. |
| `instrumentFamily` | string | `Violin family`, `All`, etc. — informational; not used for filtering. |
| `turnaroundDays` | integer | Base turnaround in business days; feeds `dueDate` computation. |
| `queueStatus` | string | e.g., `Open`, `2 jobs ahead`, `1 job ahead`. Shown in confirmation email. |
| `workshopNote` | string | Optional note appended to the email body. |
| `lastUpdated` | date (YYYY-MM-DD) | Manual timestamp from weekly review. |

### Project Board Sheet (`RSI Project Board` → `Project Board` tab)

| Column | Source |
|--------|--------|
| `Tracking ID` | Generated in Node 06 (`RSI-YYYYMMDD-XXXX`) |
| `Submitted At` | Workflow execution time (ISO 8601) |
| `Customer Name` | Inbound `name` |
| `Email` | Inbound `email` |
| `Phone` | Inbound `phone` |
| `Instrument Type` | Inbound `instrumentType` |
| `Repair Type` | Inbound `repairType` |
| `Category Label` | Set by Node 09/13/17 |
| `Description` | Inbound `description` |
| `Turnaround` | From Capacity lookup (`turnaroundDays`) |
| `Due Date` | `submittedAt + turnaroundDays` |
| `Status` | Initial: `Intake` |
| `Priority` | `High` for Urgent; `Normal` for Sales and Appraisal |
| `Workshop Notes` | From Capacity lookup (`workshopNote`) |

---

## Error Handling

The workflow handles two distinct dead-letter triggers, both routed to the same Discord channel with a category-specific embed.

### Trigger 1 -- Missing Required Fields

| Condition | Node Path | Discord Embed Fields |
|-----------|-----------|----------------------|
| Any of `name`, `email`, `instrumentType`, `repairType` empty or missing | 02 FALSE → 03 → 04 | `Reason: MISSING_FIELDS`, `Missing: <list>`, `Raw Payload: <JSON>`, `Submitted At: <ISO>` |

### Trigger 2 -- Unclassified

| Condition | Node Path | Discord Embed Fields |
|-----------|-----------|----------------------|
| No regex stream matches in Node 07 | 07 output 4 → 08 | `Reason: UNCLASSIFIED`, `Tracking ID: <RSI-...>`, `Classification Text: <text>`, `Raw Payload: <JSON>` |

Both alerts include a link to the raw payload so the shop lead can manually triage the inquiry, reply to the customer, and (if needed) add a new keyword to the Switch regex. Procedure for extending the keywords is in [`classification-rules.md`](classification-rules.md#how-to-add-new-keywords).

> ⚠️ **Note**: The workflow does not email the customer on dead-letter paths. The shop lead is expected to respond manually within one business day. This is a deliberate trade-off to avoid sending generic or misleading auto-responses to edge-case inquiries.

### Failure Mode Reference

| Node | Failure Mode | Mitigation |
|------|-------------|------------|
| Webhook Intake | Invalid JSON body | n8n returns `400` automatically |
| Validate Required Fields | -- | Cannot fail; routes to FALSE on missing data |
| Enrich & Generate Tracking ID | Unparseable date | Defaults `submittedAt` to `new Date().toISOString()` |
| Classify Inquiry | -- | Cannot fail; routes to Unclassified output when no match |
| Read Capacity | Sheets API outage, no matching row | Lookup returns empty; Set Turnaround uses fallback defaults |
| Create Card | Sheets API rate limit, auth expiry | n8n marks execution as failed; visible in execution log |
| Send Email | SMTP auth failure | Customer does not receive confirmation; card is already on the board |
| Dead Letter Discord | Webhook 4xx/5xx | Alert missed; check n8n execution log |

---

## Credentials Required

| Credential Name (in n8n) | Type | Used By Nodes | Purpose |
|--------------------------|------|---------------|---------|
| `RSI Google Sheets` | Google Sheets OAuth2 | 10, 12, 14, 16, 18, 20 | Read capacity table, append cards to Project Board |
| `RSI SMTP` | SMTP | 21, 22, 23 | Send customer confirmation emails |
| `RSI Dead Letter Webhook` | Discord Webhook URL (pasted directly) | 04, 08 | Alerts for missing-fields and unclassified payloads |

See [`setup-guide.md`](setup-guide.md) for credential creation instructions.
