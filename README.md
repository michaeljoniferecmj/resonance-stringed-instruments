# Resonance Stringed Instruments — Automated Inquiry & Repair Triage System

An n8n workflow that ingests repair, sales, and appraisal inquiries from Resonance Stringed Instruments' intake form, validates the payload, classifies each inquiry into one of three service tracks, reads live workshop capacity from a Google Sheet, creates a tracked project-board card, and emails the customer a branded confirmation with a unique tracking ID. Unclassified or malformed submissions are diverted to a dead-letter path with Discord alerts so the shop never loses a lead.

---

## System Documentation

📄 **[Download Full System Documentation PDF](resonance-strings-system-documentation.pdf)** — 7-page annotated walkthrough of every execution path with screenshots.

---

## Workflow Canvas

![Full Workflow Canvas — Urgent Repair Track Active](screenshots/Success%20for%20set%20turn%20around%20Urgent.jpg)
*Full n8n canvas — 23 nodes across 5 execution paths. Execution #2297 | 7.137s | Urgent Repair track active.*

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
            Dead Letter      Enrich + Tracking ID (RSI-YYMMDD-XXXX)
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

1. **Import the workflow** — In n8n, open `Workflows → Import from File`, select `workflow/Resonance Stringed Instruments — Inquiry Triage.json`.
2. **Configure credentials** — Create `RSI Google Sheets` (Google Sheets OAuth2) and `RSI SMTP` (SMTP). Paste your Discord webhook URLs into Node 04 and Node 08.
3. **Set Sheet IDs** — Replace `YOUR_CAPACITY_SHEET_ID` and `YOUR_PROJECT_BOARD_SHEET_ID` in all Google Sheets nodes with your actual sheet IDs.
4. **Activate and test** — Toggle the workflow active, copy the production webhook URL, and fire the payloads in `sample-data/curl-test-commands.sh`.

Full step-by-step deployment: [`docs/setup-guide.md`](docs/setup-guide.md)

---

## Execution Paths

### Urgent Repair Track

![Urgent Repair Execution](screenshots/Success%20for%20set%20turn%20around%20Urgent.jpg)
*Execution #2297 | 7.137s — Urgent track active (top lane). Triggered by keywords: crack, broken, bridge, sound post, bow rehair, emergency, asap, peg, fracture, structural.*

**Project Board:** Priority `High` · Due Date `+3 days` · Status `Open`

---

### Sales / Consignment Track

![Sales Consignment Execution](screenshots/Success%20for%20set%20turn%20around%20sales.jpg)
*Execution #2304 | 7.548s — Sales track active (middle lane). Triggered by keywords: sell, consign, consignment, buy, purchase, listing, trade, commission, acquisition.*

**Project Board:** Priority `Medium` · Due Date `+7 days` · Status `Open`

---

### General Appraisal Track

![General Appraisal Execution](screenshots/Success%20for%20set%20turn%20around%20Appraisal.jpg)
*Execution #2318 | 3.302s — Appraisal track active (bottom lane). Triggered by keywords: appraise, appraisal, value, worth, insurance, certificate, provenance, authenticate, condition report, heritage.*

**Project Board:** Priority `Low` · Due Date `+14 days` · Status `Open`

---

### Dead Letter — Missing Required Fields

![Dead Letter Missing Fields](screenshots/Dead%20letter%20missing%20fields%20path.jpg)
*Execution #2334 | 456ms — Fires when any of the 6 required fields (name, email, phone, instrumentType, description, repairType) is absent. Sends an amber Discord embed to the PM. No customer email sent.*

---

### Dead Letter — Unclassified Inquiry

![Dead Letter Unclassified](screenshots/Unclassified%20Alert%20Path.jpg)
*Execution #2327 | 416ms — Fires when all fields are valid but no keyword regex matches. Tracking ID is still generated. Sends a purple Discord embed with full inquiry context so the PM can classify manually.*

---

## Webhook Payload Schema

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `name` | string | Yes | Customer's full name |
| `email` | string | Yes | Contact email — used for auto-response |
| `phone` | string | Yes | Contact phone — stored on project board card |
| `instrumentType` | string | Yes | e.g. `Violin`, `Viola`, `Cello`, `Double Bass` |
| `repairType` | string | Yes | e.g. `crack repair`, `bow rehair`, `consignment`, `appraisal` |
| `description` | string | Yes | Free-text details — used in classification |
| `urgency` | string | No | e.g. `urgent`, `asap`, `flexible` |
| `budget` | string | No | Customer's budget expectation |

Example:
```json
{
  "name": "Marguerite Holloway",
  "email": "m.holloway@orchestramail.com",
  "phone": "+1-555-0178",
  "instrumentType": "Cello",
  "repairType": "crack repair",
  "description": "Top plate has a hairline crack near the bass bar. I have a concert in 4 days.",
  "urgency": "asap",
  "budget": "open"
}
```

---

## Classification Tracks

| Priority | Track | Keywords | Priority | Due Date |
|----------|-------|----------|----------|----------|
| 1 | Urgent Repair | crack, broken, bridge, sound post, bow rehair, peg, emergency, urgent, asap, fracture, structural | High | +3 days |
| 2 | Sales/Consignment | sell, consign, buy, purchase, listing, trade, commission, acquisition | Medium | +7 days |
| 3 | General Appraisal | appraise, value, worth, insurance, certificate, provenance, authenticate, condition report, heritage | Low | +14 days |
| — | Unclassified | No match → Dead Letter | — | — |

Full regex and edge case documentation: [`docs/classification-rules.md`](docs/classification-rules.md)

---

## Google Sheets Structure

| Sheet Tab | Populated By | Purpose |
|-----------|-------------|---------|
| `Capacity` | Manual (weekly by shop lead) | Turnaround days, queue status, workshop notes per repair type |
| `Project Board` | Workflow (all 3 tracks) | Live inquiry board — one row per submission |

---

## Documentation

| File | Description |
|------|-------------|
| 📄 [System Documentation PDF](resonance-strings-system-documentation.pdf) | Full annotated PDF with execution screenshots |
| 📋 [Workflow Overview](docs/workflow-overview.md) | Architecture, all 23 nodes, data schemas |
| 🛠 [Setup Guide](docs/setup-guide.md) | Step-by-step deployment and credential setup |
| 🔍 [Classification Rules](docs/classification-rules.md) | Regex logic, priority order, edge cases, how to extend |
| ✉️ [Email Templates](docs/email-templates.md) | Full HTML source for all 3 customer confirmation emails |

---

## Project Structure

```
resonance-stringed-instruments/
├── workflow/
│   └── Resonance Stringed Instruments — Inquiry Triage.json
├── docs/
│   ├── workflow-overview.md
│   ├── setup-guide.md
│   ├── classification-rules.md
│   └── email-templates.md
├── sample-data/
│   ├── urgent-repair-payload.json
│   ├── sales-consignment-payload.json
│   ├── general-appraisal-payload.json
│   ├── dead-letter-missing-fields.json
│   ├── dead-letter-unclassified.json
│   └── curl-test-commands.sh
├── screenshots/
│   ├── Success for set turn around Urgent.jpg
│   ├── Success for set turn around sales.jpg
│   ├── Success for set turn around Appraisal.jpg
│   ├── Dead letter missing fields path.jpg
│   └── Unclassified Alert Path.jpg
├── resonance-strings-system-documentation.pdf
├── system-documentation.html
└── README.md
```
