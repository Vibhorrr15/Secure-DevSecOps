#!/bin/bash
# Script to verify deployment health by hitting the endpoints

URL="http://localhost/health" # In local compose setup, hit nginx container on port 80
MAX_ATTEMPTS=10
SLEEP_TIME=3

echo "Performing deployment health verification on $URL..."

for ((i=1; i<=MAX_ATTEMPTS; i++)); do
    echo "Attempt $i of $MAX_ATTEMPTS..."
    
    # Send HTTP request, capture status code and response body
    RESPONSE=$(curl -s -w "\n%{http_code}" "$URL" || true)
    
    # Extract status code (last line)
    HTTP_STATUS=$(echo "$RESPONSE" | tail -n1)
    # Extract response body (all lines except last)
    BODY=$(echo "$RESPONSE" | sed '$d')
    
    echo "Server HTTP Response code: $HTTP_STATUS"
    
    if [ "$HTTP_STATUS" -eq 200 ]; then
        # Double check response contains "healthy" status
        if echo "$BODY" | grep -q '"status":"healthy"'; then
            echo "Health check passed!"
            echo "Payload: $BODY"
            exit 0
        else
            echo "HTTP 200 received but body check failed. Body: $BODY"
        fi
    fi
    
    sleep $SLEEP_TIME
done

echo "Error: Health check timed out or failed after $MAX_ATTEMPTS attempts."
exit 1
