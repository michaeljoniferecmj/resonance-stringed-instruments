#!/usr/bin/env bash
# Resonance Stringed Instruments — Inquiry Triage
# Test Commands
# Replace WEBHOOK_URL with your n8n production webhook URL before running.
# Usage: bash curl-test-commands.sh

WEBHOOK_URL="https://your-n8n-instance.com/webhook/rsi-inquiry"

# Test 1: Urgent Repair Path
# Expected: Intake -> Validate (PASS) -> Enrich -> Classify Output 0
#           -> Set Category -> Read Capacity -> Set Turnaround
#           -> Create Card -> Send Email
echo "Test 1: Urgent Repair (Cello crack — concert in 4 days)"
curl -s -X POST "$WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d @urgent-repair-payload.json
echo ""

# Test 2: Sales / Consignment Path
# Expected: Validate (PASS) -> Enrich -> Classify Output 1
#           -> Sales/Consignment track
echo "Test 2: Sales / Consignment (1920s German workshop violin)"
curl -s -X POST "$WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d @sales-consignment-payload.json
echo ""

# Test 3: General Appraisal Path
# Expected: Validate (PASS) -> Enrich -> Classify Output 2
#           -> General Appraisal track
echo "Test 3: General Appraisal (Viola insurance appraisal)"
curl -s -X POST "$WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d @general-appraisal-payload.json
echo ""

# Test 4: Dead Letter — Missing Fields
# Expected: Validate (FAIL) -> Dead Letter - Missing Fields
#           -> Discord amber embed
echo "Test 4: Dead Letter — Missing Fields (incomplete submission)"
curl -s -X POST "$WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d @dead-letter-missing-fields.json
echo ""

# Test 5: Dead Letter — Unclassified
# Expected: Validate (PASS) -> Enrich -> Classify (no match -> fallback)
#           -> Dead Letter - Unclassified -> Discord purple embed
echo "Test 5: Dead Letter — Unclassified (Harp / general question)"
curl -s -X POST "$WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d @dead-letter-unclassified.json
echo ""

echo "All 5 test payloads sent."
