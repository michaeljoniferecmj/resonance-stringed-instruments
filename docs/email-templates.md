# Email Templates

Full HTML source for the three customer confirmation emails sent by the workflow. Each template is driven by n8n expression placeholders that resolve at send time from the enriched payload (tracking ID, capacity lookup, and inbound webhook fields).

---

## Template A -- Urgent Repair

**Sent by:** Node 21 (Send Email - Urgent)
**Subject:** `[{{ $json.trackingId }}] Your Urgent Repair Inquiry — Resonance Stringed Instruments`

```html
<!DOCTYPE html>
<html>
  <head>
    <meta charset="utf-8" />
    <title>Your Urgent Repair Inquiry</title>
  </head>
  <body style="font-family: Georgia, 'Times New Roman', serif; color: #2b2b2b; max-width: 620px; margin: 0 auto; padding: 24px;">
    <h2 style="color: #6b2f2f; border-bottom: 2px solid #6b2f2f; padding-bottom: 8px;">
      Resonance Stringed Instruments
    </h2>

    <p>Dear {{ $json.name }},</p>

    <p>
      Thank you for contacting our workshop about your <strong>{{ $json.instrumentType }}</strong>.
      We have logged your <strong>{{ $json.repairType }}</strong> request and assigned it tracking
      number <strong>{{ $json.trackingId }}</strong>.
    </p>

    <p>
      Based on our current workshop schedule, the estimated turnaround for this repair is
      <strong>{{ $json.turnaround }} business days</strong> from the date we receive your instrument.
      Please reference your tracking number in any follow-up correspondence.
    </p>

    {{ $json.workshopNote }}

    <p>
      A senior luthier will review your submission and follow up within one business day to
      confirm drop-off timing and provide a written estimate. If your situation is time-critical
      (for example, a performance or audition), please reply to this email and we will do our
      best to accommodate.
    </p>

    <p style="margin-top: 28px;">
      Warm regards,<br />
      The Resonance Workshop Team
    </p>

    <hr style="border: none; border-top: 1px solid #ddd; margin-top: 32px;" />
    <p style="font-size: 12px; color: #888;">
      Resonance Stringed Instruments · Repairs, Sales, and Appraisals since 1987
    </p>
  </body>
</html>
```

---

## Template B -- Sales/Consignment

**Sent by:** Node 22 (Send Email - Sales)
**Subject:** `[{{ $json.trackingId }}] Your Sales & Consignment Inquiry — Resonance Stringed Instruments`

```html
<!DOCTYPE html>
<html>
  <head>
    <meta charset="utf-8" />
    <title>Your Sales & Consignment Inquiry</title>
  </head>
  <body style="font-family: Georgia, 'Times New Roman', serif; color: #2b2b2b; max-width: 620px; margin: 0 auto; padding: 24px;">
    <h2 style="color: #2f4f6b; border-bottom: 2px solid #2f4f6b; padding-bottom: 8px;">
      Resonance Stringed Instruments
    </h2>

    <p>Dear {{ $json.name }},</p>

    <p>
      Thank you for your interest in our sales and consignment services. Your inquiry about the
      <strong>{{ $json.instrumentType }}</strong> ({{ $json.repairType }}) has been received
      and assigned tracking number <strong>{{ $json.trackingId }}</strong>.
    </p>

    <p>
      Our sales coordinator typically responds to consignment and purchase inquiries within
      <strong>{{ $json.turnaround }} business days</strong>. The response will include current
      inventory, consignment terms, or a request for additional photos and provenance -- whichever
      applies to your inquiry.
    </p>

    {{ $json.workshopNote }}

    <p>
      If you are considering consignment, please have the following ready: maker attribution (if
      known), approximate age, prior repair history, and two or three well-lit photographs (full
      front, full back, and scroll). This accelerates the evaluation significantly.
    </p>

    <p style="margin-top: 28px;">
      Warm regards,<br />
      The Resonance Sales Team
    </p>

    <hr style="border: none; border-top: 1px solid #ddd; margin-top: 32px;" />
    <p style="font-size: 12px; color: #888;">
      Resonance Stringed Instruments · Repairs, Sales, and Appraisals since 1987
    </p>
  </body>
</html>
```

---

## Template C -- General Appraisal

**Sent by:** Node 23 (Send Email - Appraisal)
**Subject:** `[{{ $json.trackingId }}] Your Appraisal Inquiry — Resonance Stringed Instruments`

```html
<!DOCTYPE html>
<html>
  <head>
    <meta charset="utf-8" />
    <title>Your Appraisal Inquiry</title>
  </head>
  <body style="font-family: Georgia, 'Times New Roman', serif; color: #2b2b2b; max-width: 620px; margin: 0 auto; padding: 24px;">
    <h2 style="color: #3f5f3f; border-bottom: 2px solid #3f5f3f; padding-bottom: 8px;">
      Resonance Stringed Instruments
    </h2>

    <p>Dear {{ $json.name }},</p>

    <p>
      Thank you for requesting an appraisal of your <strong>{{ $json.instrumentType }}</strong>.
      We have received your submission ({{ $json.repairType }}) and assigned tracking number
      <strong>{{ $json.trackingId }}</strong>.
    </p>

    <p>
      Our written appraisals follow the American Musical Instrument Society (AMIS) standard
      format and typically take <strong>{{ $json.turnaround }} business days</strong> from the
      date of inspection. You will receive a bound report with provenance research, condition
      notes, and a defensible fair-market valuation suitable for insurance or estate purposes.
    </p>

    {{ $json.workshopNote }}

    <p>
      To schedule the inspection, please reply to this email with two or three proposed windows
      over the next two weeks. Appraisals are conducted in person at our workshop; remote
      appraisals by photograph are available but are explicitly non-binding and so noted on the
      report.
    </p>

    <p style="margin-top: 28px;">
      Warm regards,<br />
      The Resonance Appraisal Desk
    </p>

    <hr style="border: none; border-top: 1px solid #ddd; margin-top: 32px;" />
    <p style="font-size: 12px; color: #888;">
      Resonance Stringed Instruments · Repairs, Sales, and Appraisals since 1987
    </p>
  </body>
</html>
```

---

## Placeholder Reference

All three templates share the same set of n8n expression placeholders. Each resolves at send time from the enriched payload.

| Placeholder | Source | Example Value |
|-------------|--------|---------------|
| `{{ $json.name }}` | Inbound webhook field | `Evelyn Harper` |
| `{{ $json.trackingId }}` | Generated in Node 06 | `RSI-20260414-8F2A` |
| `{{ $json.instrumentType }}` | Inbound webhook field | `Violin` |
| `{{ $json.repairType }}` | Inbound webhook field | `crack repair` |
| `{{ $json.turnaround }}` | From Capacity lookup (Node 10/14/18) | `10` |
| `{{ $json.workshopNote }}` | From Capacity lookup; may be empty | `Plate-off work may extend timeline` |

---

## The `workshopNote` Conditional Block

In all three templates, `{{ $json.workshopNote }}` is rendered as a standalone line between the turnaround paragraph and the closing guidance paragraph. When the Capacity sheet's `workshopNote` column is empty for the matched repair type, the Set Turnaround node (Node 11/15/19) assigns an empty string.

An empty string renders as nothing -- no paragraph break, no whitespace artifact. No `IF` node is required around the placeholder.

If you prefer to wrap `workshopNote` in styled markup when present, replace the bare placeholder with an n8n expression that conditionally emits HTML:

```
{{ $json.workshopNote ? '<p style="padding: 12px; background: #f6f2e8; border-left: 3px solid #b89b5e;"><em>Workshop note: ' + $json.workshopNote + '</em></p>' : '' }}
```

> 📝 **Note**: Keep the conditional on a single line in the n8n expression editor; newlines inside the expression will break the template.

---

## Changing the Sender Name and Address

The `From` header is configured on each email node, not in the template body. To update it:

1. Open the workflow and click **Node 21 (Send Email - Urgent)**.
2. In the parameters panel, locate the `From Email` field (and the optional `From Name`).
3. Replace with the new address -- for example, `workshop@resonance-strings.example`.
4. Repeat for **Node 22 (Sales)** and **Node 23 (Appraisal)**.
5. Save the workflow.

> ⚠️ **Note**: The SMTP credential (`RSI SMTP`) must be authorized to send from the configured `From` address. For Gmail, this means the address must match the authenticated account or a verified "Send mail as" alias. For SendGrid/Mailgun, the domain must have SPF/DKIM records pointing at the provider.

If you want different sender identities per track (e.g., `repairs@`, `sales@`, `appraisals@`), configure each email node with its own `From` address. The SMTP credential stays the same as long as the sending account is authorized for all three aliases.
