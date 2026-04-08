#!/bin/bash
set -e

echo "=== Enabling GitHub Pages for Ko-Lin/agentSandbox ==="

# Step 1: Enable GitHub Pages via API
echo "Step 1: Enabling GitHub Pages via API..."
ENABLE_RESULT=$(gh api repos/Ko-Lin/agentSandbox/pages \
  --method POST \
  -f source[branch]=main \
  -f source[path]=/ 2>&1) || true

# Check if we got a 409 (already enabled) or 201 (success)
if echo "$ENABLE_RESULT" | grep -q "already enabled\|409"; then
  echo "GitHub Pages already enabled (409 conflict - this is OK)"
elif echo "$ENABLE_RESULT" | grep -q "status"; then
  echo "GitHub Pages enabled successfully"
else
  echo "Response: $ENABLE_RESULT"
fi

# Step 2: Poll build status every 10 seconds, max 30 attempts (5 minutes)
echo ""
echo "Step 2: Polling build status..."
MAX_ATTEMPTS=30
ATTEMPT=0

while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
  ATTEMPT=$((ATTEMPT + 1))

  # Get current status
  STATUS=$(gh api repos/Ko-Lin/agentSandbox/pages --jq '.status' 2>/dev/null || echo "null")

  echo "Attempt $ATTEMPT/$MAX_ATTEMPTS: Build status = '$STATUS'"

  if [ "$STATUS" = "built" ]; then
    echo ""
    echo "✓ Build complete! GitHub Pages is live."

    # Get the URL
    URL=$(gh api repos/Ko-Lin/agentSandbox/pages --jq '.html_url' 2>/dev/null)
    echo "  Site URL: $URL"

    exit 0
  elif [ "$STATUS" = "errored" ]; then
    echo ""
    echo "✗ Build failed with error status"

    # Try to get error details
    ERROR_MSG=$(gh api repos/Ko-Lin/agentSandbox/pages/builds/latest --jq '.error.message' 2>/dev/null || echo "No error details available")
    echo "  Error: $ERROR_MSG"

    exit 1
  fi

  # Wait 10 seconds before next attempt (unless it's the last one)
  if [ $ATTEMPT -lt $MAX_ATTEMPTS ]; then
    sleep 10
  fi
done

# Timeout reached
echo ""
echo "✗ Timeout: Build did not complete within 5 minutes (30 attempts)"
echo "  Final status: $STATUS"
exit 1
