#!/bin/bash
set -e

echo "=== Verifying GitHub Pages Site Accessibility ==="

# Step 1: Retrieve published URL from GitHub API
echo "Step 1: Retrieving published GitHub Pages URL..."
URL=$(gh api repos/Ko-Lin/agentSandbox/pages --jq '.html_url' 2>/dev/null)

if [ -z "$URL" ]; then
  echo "✗ FAIL: Could not retrieve GitHub Pages URL"
  exit 1
fi

echo "  Site URL: $URL"
echo ""

# Step 2: Verify HTTP 200 response with retry logic
echo "Step 2: Verifying HTTP 200 response (with retries for CDN propagation)..."
MAX_ATTEMPTS=5
ATTEMPT=0
HTTP_CODE=""

while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
  ATTEMPT=$((ATTEMPT + 1))

  # Make HTTP request and capture status code
  HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$URL")

  echo "  Attempt $ATTEMPT/$MAX_ATTEMPTS: HTTP $HTTP_CODE"

  if [ "$HTTP_CODE" = "200" ]; then
    echo "  ✓ HTTP 200 OK"
    break
  fi

  # Wait 30 seconds before next attempt (unless it's the last one)
  if [ $ATTEMPT -lt $MAX_ATTEMPTS ]; then
    echo "  Waiting 30 seconds for CDN propagation..."
    sleep 30
  fi
done

# Check if we got HTTP 200
if [ "$HTTP_CODE" != "200" ]; then
  echo "✗ FAIL: HTTP $HTTP_CODE (expected 200)"
  exit 1
fi

echo ""

# Step 3: Verify "Hello World" content is present
echo "Step 3: Verifying content contains 'Hello World'..."
CONTENT=$(curl -s "$URL")

if echo "$CONTENT" | grep -q "Hello World"; then
  echo "  ✓ Content verified: 'Hello World' found"
else
  echo "✗ FAIL: Content does not contain 'Hello World'"
  exit 1
fi

echo ""
echo "=== VERIFICATION COMPLETE ==="
echo "✓ PASS: Site is accessible at $URL"
echo "✓ PASS: HTTP 200 response received"
echo "✓ PASS: Content contains 'Hello World'"
