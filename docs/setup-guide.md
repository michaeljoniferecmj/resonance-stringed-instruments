# Setup Guide

Step-by-step deployment of the Resonance Stringed Instruments inquiry and triage workflow. Follow the steps in order -- each one produces an artifact the next step depends on.

---

## Prerequisites

- An n8n instance (self-hosted or cloud) with admin access.
- A Google account with permission to create Sheets in the target Drive.
- An SMTP account (Gmail with app password, SendGrid, Mailgun, etc.) for the shop's outgoing mail.
- A Discord server with a channel dedicated to dead-letter alerts, and permission to create webhooks.

---

## Step 1 -- Install or Access n8n

| Deployment | Action |
|------------|--------|
| n8n Cloud | Sign in at `https://app.n8n.cloud` and open your workspace. |
| Self-hosted (Docker) | `docker run -it --rm -p 5678:5678 n8nio/n8n` and open `http://localhost:5678`. |
| Self-hosted (npm) | `npx n8n` and open `http://localhost:5678`. |

Confirm you can reach the n8n canvas before proceeding.

---

## Step 2 -- Import the Workflow

1. In n8n, open `Workflows → Import from File`.
2. Select `workflow/resonance-stringed-instruments.json` from this repository.
3. Click `Save`. The canvas now shows all 23 nodes but the workflow is inactive and all credential slots are empty.

---

## Step 3 -- Create the Capacity Sheet

1. In Google Sheets, create a new spreadsheet titled **`RSI Workshop Capacity`**.
2. Rename the default tab to **`Capacity`**.
3. Set row 1 to the following header columns: `repairType`, `category`, `instrumentFamily`, `turnaroundDays`, `queueStatus`, `workshopNote`, `lastUpdated`.
4. Populate the following 10 sample rows:

| repairType | category | instrumentFamily | turnaroundDays | queueStatus | workshopNote | lastUpdated |
|------------|----------|------------------|----------------|-------------|--------------|-------------|
| bow rehair | Urgent Repair | Violin family | 3 | Open | Standard stick and frog inspection included | 2026-04-10 |
| crack repair | Urgent Repair | All | 10 | 2 jobs ahead | Plate-off work may extend timeline | 2026-04-10 |
| bridge fitting | Urgent Repair | Violin family | 5 | Open | Summer special: free soundpost check | 2026-04-10 |
| sound post | Urgent Repair | Violin family | 4 | Open | | 2026-04-10 |
| peg fitting | Urgent Repair | Violin family | 3 | Open | | 2026-04-10 |
| varnish restoration | Urgent Repair | All | 21 | 1 job ahead | Touch-up only; full restoration 8-12 weeks | 2026-04-10 |
| consignment | Sales/Consignment | All | 7 | Open | 30-day listing window; 15% commission | 2026-04-10 |
| purchase inquiry | Sales/Consignment | All | 2 | Open | We respond with current inventory list | 2026-04-10 |
| appraisal | General Appraisal | All | 14 | Open | Written report; AMIS standard format | 2026-04-10 |
| general question | General Appraisal | All | 5 | Open | Response by senior luthier | 2026-04-10 |

5. Copy the spreadsheet ID from the URL (the long string between `/d/` and `/edit`). You will paste it as `YOUR_CAPACITY_SHEET_ID` in Step 8.

---

## Step 4 -- Create the Project Board Sheet

1. In Google Sheets, create a new spreadsheet titled **`RSI Project Board`**.
2. Rename the default tab to **`Project Board`**.
3. Set row 1 to the following 14 header columns, in this exact order:

```
Tracking ID | Submitted At | Customer Name | Email | Phone | Instrument Type |
Repair Type | Category Label | Description | Turnaround | Due Date | Status |
Priority | Workshop Notes
```

4. Leave all data rows empty -- the workflow will populate them.
5. Copy the spreadsheet ID from the URL. You will paste it as `YOUR_PROJECT_BOARD_SHEET_ID` in Step 8.

---

## Step 5 -- Configure the Google Sheets Credential

1. In n8n, open `Credentials → New`.
2. Select `Google Sheets OAuth2 API`.
3. Name the credential **`RSI Google Sheets`** (match this exactly -- the workflow references it by name).
4. Follow the OAuth2 flow to authorize the Google account that owns the two sheets from Steps 3 and 4.
5. Save.

---

## Step 6 -- Configure the SMTP Credential

1. In n8n, open `Credentials → New`.
2. Select `SMTP`.
3. Name the credential **`RSI SMTP`** (match this exactly).
4. Fill in host, port, user, and password for the shop's outgoing-mail account. For Gmail, generate an App Password and use port `465` with SSL.
5. Save.

---

## Step 7 -- Create Discord Webhooks and Paste URLs

1. In your Discord server, go to the dead-letter channel → `Edit Channel → Integrations → Webhooks → New Webhook`.
2. Name the webhook `RSI Dead Letter` and copy the webhook URL.
3. In n8n, open the workflow and click **Node 04 (Dead Letter Discord - Missing Fields)**. Paste the URL into the `Webhook URL` parameter.
4. Click **Node 08 (Dead Letter Discord - Unclassified)**. Paste the same URL (or a second webhook if you want to separate the two alert types).
5. Save the workflow.

---

## Step 8 -- Replace Sheet ID Placeholders

The workflow JSON contains two placeholder strings that must be replaced with your actual sheet IDs from Steps 3 and 4.

| Placeholder | Replace With | Appears In Nodes |
|-------------|--------------|------------------|
| `YOUR_CAPACITY_SHEET_ID` | ID from Step 3 | 10, 14, 18 |
| `YOUR_PROJECT_BOARD_SHEET_ID` | ID from Step 4 | 12, 16, 20 |

For each of the six Google Sheets nodes listed above:

1. Click the node.
2. In the `Document` selector, choose the matching sheet (Capacity or Project Board) by ID or by browsing.
3. In the `Sheet` selector, choose the correct tab (`Capacity` or `Project Board`).
4. Save the node.

Repeat until no `YOUR_*_SHEET_ID` placeholders remain in the workflow.

---

## Step 9 -- Activate the Workflow and Copy the Webhook URL

1. Toggle the workflow to `Active` (top-right of the canvas).
2. Click **Node 01 (Webhook Intake)** and copy the `Production URL`.
3. Paste the URL into the website inquiry form's submit handler (or into the test script from Step 10).

> 💡 **Tip**: Keep the `Test URL` handy during initial verification -- it captures the raw payload in the n8n UI so you can inspect it without writing to Sheets.

---

## Step 10 -- Test with curl

Run the sample payloads bundled in the repo:

```bash
bash sample-data/curl-test-commands.sh
```

Expected results:

| Payload | Expected Outcome |
|---------|------------------|
| `urgent-crack-repair.json` | New row in `Project Board` with `Category Label: Urgent Repair`; customer receives Urgent Repair email. |
| `consignment-inquiry.json` | New row with `Category Label: Sales/Consignment`; customer receives Sales email. |
| `appraisal-request.json` | New row with `Category Label: General Appraisal`; customer receives Appraisal email. |
| `missing-fields.json` | No row written; Discord dead-letter alert posted with reason `MISSING_FIELDS`. |
| `unclassified.json` | No row written; Discord dead-letter alert posted with reason `UNCLASSIFIED`. |

If any test fails, open the execution in n8n's `Executions` tab and inspect the node that errored.

---

## Weekly Maintenance

The `Capacity` tab is the workshop's queue-status billboard. The shop lead should update it **once per week** (typically Monday morning) so that customer emails reflect accurate turnaround expectations.

### What to Update

| Column | When to Change | Notes |
|--------|---------------|-------|
| `turnaroundDays` | When seasonal workload shifts (e.g., pre-recital bump) | Keep integer business days. |
| `queueStatus` | When an incoming job moves the queue | Free-form, but use consistent phrasing: `Open`, `1 job ahead`, `2 jobs ahead`, `Closed - summer hiatus`. |
| `workshopNote` | When promoting a seasonal special or flagging a known delay | Appears verbatim in the customer email. Keep under 140 characters. |
| `lastUpdated` | Every time any cell above is changed | Use `YYYY-MM-DD` format. |

### Adding a New Repair Type

1. Append a new row to the `Capacity` tab with all seven columns populated.
2. Update the Switch node (Node 07) regex in [`classification-rules.md`](classification-rules.md#how-to-add-new-keywords) if the new repair type introduces a keyword not already matched.
3. Save and re-activate the workflow if it was paused during the update.

> ⚠️ **Note**: The workflow matches the inbound `repairType` against the `Capacity` tab's `repairType` column using a case-insensitive lookup. Keep the sheet values lowercased and without trailing spaces to avoid silent misses.

### Pausing the Workflow

To put the shop on a temporary hold (e.g., annual closure), set every row's `queueStatus` to `Closed - <reason>` and update `workshopNote` with the re-open date. Do not deactivate the n8n workflow -- customers should still receive acknowledgements with the correct `Closed` status rather than timing out on the website form.
