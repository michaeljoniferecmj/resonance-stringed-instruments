# Resonance Stringed Instruments — Automated Inquiry & Repair Triage System

An n8n workflow that ingests repair, sales, and appraisal inquiries from Resonance Stringed Instruments' website form, validates the payload, classifies each inquiry into one of three service tracks (Urgent Repair, Sales/Consignment, General Appraisal), reads workshop capacity and turnaround data from a Google Sheet, creates a tracked project-board card, and emails the customer a branded confirmation with a tracking ID. Unclassified or malformed submissions are diverted to a dead-letter path with Discord alerts so the shop never loses a lead.

---

## Workflow Diagram (Simplified)

```
            Webhook Intake (POST /rsi-inquiry)
                         |
                         v
              Validate Required Fields
                  |              |
                FAIL           PASS
                  |              |
                  v              v
            Dead Letter      Enrich + Tracking ID
            (Discord)              |
                                   v
                         Classify Inquiry (Switch)
              /              |              |              \
          Urgent         Sales/         General         Unclassified
          Repair       Consignment     Appraisal       (Dead Letter)
             |              |              |                  |
             v              v              v                  v
        Read Capacity  Read Capacity  Read Capacity      Discord Alert
             |              |              |
             v              v              v
        Set Turnaround Set Turnaround Set Turnaround
             |              |              |
             v              v              v
        Create Card    Create Card    Create Card
        (Project Bd)   (Project Bd)   (Project Bd)
             |              |              |
             v              v              v
        Send Urgent    Send Sales     Send Appraisal
        Email          Email          Email
```

---

## Quick Start

1. **Import the workflow** -- In n8n, open `Workflows → Import from File`, select `workflow/resonance-stringed-instruments.json`.
2. **Configure credentials** -- Create two credentials in n8n: `RSI Google Sheets` (Google Sheets OAuth2) and `RSI SMTP` (SMTP). Paste Discord webhook URLs into Node 04 (Dead Letter Missing Fields) and Node 08 (Dead Letter Unclassified).
3. **Set Sheet IDs** -- Replace `YOUR_CAPACITY_SHEET_ID` and `YOUR_PROJECT_BOARD_SHEET_ID` placeholders in all Google Sheets nodes with the two sheet IDs you create in [`docs/setup-guide.md`](docs/setup-guide.md).
4. **Activate and test** -- Toggle the workflow active, copy the production webhook URL, and fire the sample payloads in `sample-data/curl-test-commands.sh`.

For the full step-by-step setup, see [`docs/setup-guide.md`](docs/setup-guide.md).

---

## Webhook Payload Schema

The intake webhook accepts a JSON `POST` with the following fields:

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `name` | string | Yes | Customer's full name. Used in the confirmation email greeting. |
| `email` | string | Yes | Contact email address. Used to send the tracking-ID confirmation. |
| `phone` | string | No | Contact phone. Stored on the project-board card; not used for routing. |
| `instrumentType` | string | Yes | Instrument family (e.g., `Violin`, `Viola`, `Cello`, `Bass`). Free-form; used in template body and capacity lookup. |
| `repairType` | string | Yes | Short label for the issue (e.g., `bow rehair`, `crack repair`, `appraisal`). Concatenated into `classificationText`. |
| `description` | string | No | Free-form details from the customer. Concatenated into `classificationText`. |
| `urgency` | string | No | Optional self-declared urgency (`urgent`, `soon`, `whenever`). Concatenated into `classificationText`; helps the Switch node. |

Example payload:

```json
{
  "name": "Evelyn Harper",
  "email": "evelyn.harper@example.com",
  "phone": "+1-555-0112",
  "instrumentType": "Violin",
  "repairType": "crack repair",
  "description": "There is a visible crack near the f-hole after a temperature change.",
  "urgency": "urgent"
}
```

---

## Classification Tracks

The `Classify Inquiry` Switch node (Node 05) evaluates a lowercased `classificationText` (repairType + description + urgency) against three regex streams in priority order. The first match wins; if nothing matches, the payload is routed to the Dead Letter path.

| Priority | Track | Match Cue (summary) | Downstream |
|----------|-------|---------------------|------------|
| 1 | Urgent Repair | `crack`, `bow rehair`, `bridge`, `sound ?post`, `peg`, `urgent`, `varnish` | Capacity lookup → card → urgent-repair email |
| 2 | Sales/Consignment | `sell`, `consign`, `purchase`, `buy`, `for sale`, `trade` | Capacity lookup → card → sales email |
| 3 | General Appraisal | `apprais`, `valuation`, `worth`, `authenticate`, `certificate`, `general` | Capacity lookup → card → appraisal email |
| -- | Unclassified | No regex match | Dead Letter (Discord alert) |

Full regex sources and rationale are documented in [`docs/classification-rules.md`](docs/classification-rules.md).

---

## Routing Outcomes

| Outcome | Trigger | Project Board Card | Email | Notification |
|---------|---------|--------------------|-------|--------------|
| **Urgent Repair** | Regex stream 1 match | Created with `Category: Urgent Repair` | Urgent Repair template | -- |
| **Sales / Consignment** | Regex stream 2 match | Created with `Category: Sales/Consignment` | Sales template | -- |
| **General Appraisal** | Regex stream 3 match | Created with `Category: General Appraisal` | Appraisal template | -- |
| **Missing Fields** | Validation FALSE branch | -- | -- | Discord (Dead Letter channel) |
| **Unclassified** | No Switch match | -- | -- | Discord (Dead Letter channel) |

---

## Google Sheets Structure

The workflow reads from and writes to two Google Sheets.

| Sheet | Tab | Populated By | Purpose |
|-------|-----|--------------|---------|
| `RSI Workshop Capacity` | `Capacity` | Manual (weekly updates by shop lead) | Lookup table for turnaround days, queue status, and workshop notes |
| `RSI Project Board` | `Project Board` | All three category tracks | Single source of truth for active inquiries and their status |

Full column definitions and sample rows are in [`docs/workflow-overview.md`](docs/workflow-overview.md#data-schemas).

---

## Project Directory Tree

```
resonance-stringed-instruments/
├── README.md                                     # This file
├── workflow/
│   └── resonance-stringed-instruments.json       # n8n workflow export (23 nodes)
├── docs/
│   ├── workflow-overview.md                      # Architecture, node reference, schemas
│   ├── setup-guide.md                            # Step-by-step deployment
│   ├── classification-rules.md                   # Regex streams, priority, edge cases
│   └── email-templates.md                        # Full HTML sources for all 3 templates
├── sample-data/
│   ├── urgent-crack-repair.json                  # Urgent-Repair happy path
│   ├── consignment-inquiry.json                  # Sales/Consignment happy path
│   ├── appraisal-request.json                    # Appraisal happy path
│   ├── missing-fields.json                       # Validation failure test
│   ├── unclassified.json                         # No-regex-match dead-letter test
│   └── curl-test-commands.sh                     # Ready-to-run curl tests
└── screenshots/                                  # Workflow & sheet screenshots
```

---

## Documentation Index

- [Workflow Architecture Overview](docs/workflow-overview.md) -- All 23 nodes, the five routing paths, data schemas, error handling.
- [Setup Guide](docs/setup-guide.md) -- Credentials, sheet creation, webhook activation, weekly maintenance.
- [Classification Rules](docs/classification-rules.md) -- Regex streams, priority order, edge cases, how to extend.
- [Email Templates](docs/email-templates.md) -- Full HTML source for all three customer confirmation emails.
