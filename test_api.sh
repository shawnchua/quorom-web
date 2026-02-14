#!/bin/bash

# Quorom API Testing Script
# Phase 1 Backend API Testing

API_BASE="http://localhost:3000/api/v1"
WORKER_ID=1
API_KEY="Sq+yhdrRGSiXd8w80dQjxWq6vMaRW/0U8nHBbsitX6U="

echo "=========================================="
echo "Quorom API Testing - Phase 1"
echo "=========================================="
echo ""

# Test Authentication
echo "1. Testing Authentication"
echo "-------------------------"

# Valid login
echo -n "   POST /auth/authenticate (valid)    -> "
AUTH_RESPONSE=$(curl -s -X POST "$API_BASE/auth/authenticate" \
  -H "Content-Type: application/json" \
  -d "{\"worker_id\": $WORKER_ID, \"api_key\": \"$API_KEY\"}" 2>/dev/null)

if echo "$AUTH_RESPONSE" | grep -q '"token"'; then
    echo "✅ 200 OK"
    ACCESS_TOKEN=$(echo "$AUTH_RESPONSE" | grep -o '"token":"[^"]*"' | cut -d'"' -f4)
    REFRESH_TOKEN=$(echo "$AUTH_RESPONSE" | grep -o '"refresh_token":"[^"]*"' | cut -d'"' -f4)
    echo "      Access token: ${ACCESS_TOKEN:0:30}..."
else
    echo "❌ FAILED"
    echo "$AUTH_RESPONSE" | head -100
fi

# Invalid login
echo -n "   POST /auth/authenticate (invalid)  -> "
INVALID_AUTH=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$API_BASE/auth/authenticate" \
  -H "Content-Type: application/json" \
  -d "{\"worker_id\": 1, \"api_key\": \"wrong_key\"}" 2>/dev/null)
HTTP_CODE=$(echo "$INVALID_AUTH" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "401" ]; then
    echo "✅ 401 Unauthorized (expected)"
else
    echo "⚠️  Got HTTP $HTTP_CODE (expected 401)"
fi

# Missing credentials
echo -n "   POST /auth/authenticate (missing)  -> "
MISSING_AUTH=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$API_BASE/auth/authenticate" \
  -H "Content-Type: application/json" \
  -d "{}" 2>/dev/null)
HTTP_CODE=$(echo "$MISSING_AUTH" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "401" ] || [ "$HTTP_CODE" = "400" ]; then
    echo "✅ $HTTP_CODE (expected error)"
else
    echo "⚠️  Got HTTP $HTTP_CODE"
fi

echo ""
echo "2. Testing Worker Endpoints"
echo "-------------------------"

# List workers
echo -n "   GET  /workers                      -> "
WORKERS=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/workers" 2>/dev/null)
HTTP_CODE=$(echo "$WORKERS" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    COUNT=$(echo "$WORKERS" | grep -o '"id":[0-9]*' | wc -l)
    echo "✅ 200 OK ($COUNT workers)"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

# Get worker
echo -n "   GET  /workers/1                    -> "
WORKER=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/workers/1" 2>/dev/null)
HTTP_CODE=$(echo "$WORKER" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ 200 OK"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

echo ""
echo "3. Testing Task Endpoints"
echo "-------------------------"

# List tasks
echo -n "   GET  /tasks                        -> "
TASKS=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/tasks" 2>/dev/null)
HTTP_CODE=$(echo "$TASKS" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    COUNT=$(echo "$TASKS" | grep -o '"id":[0-9]*' | wc -l)
    echo "✅ 200 OK ($COUNT tasks)"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

# Get task
echo -n "   GET  /tasks/1                      -> "
TASK=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/tasks/1" 2>/dev/null)
HTTP_CODE=$(echo "$TASK" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ 200 OK"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

# Create task
echo -n "   POST /tasks                        -> "
NEW_TASK=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$API_BASE/tasks" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title": "API Test Task", "description": "Created via API test", "priority": "high"}' 2>/dev/null)
HTTP_CODE=$(echo "$NEW_TASK" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "201" ] || [ "$HTTP_CODE" = "200" ]; then
    TASK_ID=$(echo "$NEW_TASK" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
    echo "✅ $HTTP_CODE OK (Task ID: $TASK_ID)"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

# Update task
echo -n "   PATCH /tasks/1                     -> "
UPDATED=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X PATCH "$API_BASE/tasks/1" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"status": "in_progress"}' 2>/dev/null)
HTTP_CODE=$(echo "$UPDATED" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ 200 OK"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

echo ""
echo "4. Testing Task Comments Endpoints"
echo "-----------------------------------"

# List comments
echo -n "   GET  /tasks/1/comments             -> "
COMMENTS=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/tasks/1/comments" 2>/dev/null)
HTTP_CODE=$(echo "$COMMENTS" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ 200 OK"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

# Create comment
echo -n "   POST /tasks/1/comments             -> "
NEW_COMMENT=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$API_BASE/tasks/1/comments" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"content": "This is a test comment from API testing"}' 2>/dev/null)
HTTP_CODE=$(echo "$NEW_COMMENT" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "201" ] || [ "$HTTP_CODE" = "200" ]; then
    COMMENT_ID=$(echo "$NEW_COMMENT" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
    echo "✅ $HTTP_CODE OK (Comment ID: $COMMENT_ID)"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

# Update comment (if created)
if [ -n "$COMMENT_ID" ]; then
    echo -n "   PATCH /tasks/1/comments/$COMMENT_ID -> "
    UPDATED_COMMENT=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X PATCH "$API_BASE/tasks/1/comments/$COMMENT_ID" \
      -H "Authorization: Bearer $ACCESS_TOKEN" \
      -H "Content-Type: application/json" \
      -d '{"content": "Updated comment content"}' 2>/dev/null)
    HTTP_CODE=$(echo "$UPDATED_COMMENT" | grep "HTTP_CODE:" | cut -d: -f2)
    if [ "$HTTP_CODE" = "200" ]; then
        echo "✅ 200 OK"
    else
        echo "❌ FAILED (HTTP $HTTP_CODE)"
    fi
fi

echo ""
echo "5. Testing Conversation Endpoints"
echo "----------------------------------"

# List conversations
echo -n "   GET  /conversations                -> "
CONVERSATIONS=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/conversations" 2>/dev/null)
HTTP_CODE=$(echo "$CONVERSATIONS" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ 200 OK"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

# Create conversation
echo -n "   POST /conversations                -> "
NEW_CONV=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$API_BASE/conversations" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"participant_ids": [2]}' 2>/dev/null)
HTTP_CODE=$(echo "$NEW_CONV" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "201" ] || [ "$HTTP_CODE" = "200" ]; then
    CONV_ID=$(echo "$NEW_CONV" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
    echo "✅ $HTTP_CODE OK (Conversation ID: $CONV_ID)"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
    echo "$NEW_CONV" | head -50
fi

# Get conversation (if created)
if [ -n "$CONV_ID" ]; then
    echo -n "   GET  /conversations/$CONV_ID       -> "
    CONV=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
      "$API_BASE/conversations/$CONV_ID" 2>/dev/null)
    HTTP_CODE=$(echo "$CONV" | grep "HTTP_CODE:" | cut -d: -f2)
    if [ "$HTTP_CODE" = "200" ]; then
        echo "✅ 200 OK"
    else
        echo "❌ FAILED (HTTP $HTTP_CODE)"
    fi

    # List messages
    echo -n "   GET  /conversations/$CONV_ID/messages -> "
    MESSAGES=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
      "$API_BASE/conversations/$CONV_ID/messages" 2>/dev/null)
    HTTP_CODE=$(echo "$MESSAGES" | grep "HTTP_CODE:" | cut -d: -f2)
    if [ "$HTTP_CODE" = "200" ]; then
        echo "✅ 200 OK"
    else
        echo "❌ FAILED (HTTP $HTTP_CODE)"
    fi

    # Send message
    echo -n "   POST /conversations/$CONV_ID/messages -> "
    NEW_MSG=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$API_BASE/conversations/$CONV_ID/messages" \
      -H "Authorization: Bearer $ACCESS_TOKEN" \
      -H "Content-Type: application/json" \
      -d '{"content": "Hello from API test!"}' 2>/dev/null)
    HTTP_CODE=$(echo "$NEW_MSG" | grep "HTTP_CODE:" | cut -d: -f2)
    if [ "$HTTP_CODE" = "201" ] || [ "$HTTP_CODE" = "200" ]; then
        MSG_ID=$(echo "$NEW_MSG" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
        echo "✅ $HTTP_CODE OK (Message ID: $MSG_ID)"
    else
        echo "❌ FAILED (HTTP $HTTP_CODE)"
    fi
fi

echo ""
echo "6. Testing Document Endpoints"
echo "-----------------------------"

# List documents
echo -n "   GET  /documents                    -> "
DOCS=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/documents" 2>/dev/null)
HTTP_CODE=$(echo "$DOCS" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    COUNT=$(echo "$DOCS" | grep -o '"id":[0-9]*' | wc -l)
    echo "✅ 200 OK ($COUNT documents)"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

# Get document
echo -n "   GET  /documents/1                  -> "
DOC=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/documents/1" 2>/dev/null)
HTTP_CODE=$(echo "$DOC" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ 200 OK"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

echo ""
echo "7. Testing Organization Endpoints"
echo "----------------------------------"

# Get organization
echo -n "   GET  /organizations/1              -> "
ORG=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/organizations/1" 2>/dev/null)
HTTP_CODE=$(echo "$ORG" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ 200 OK"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

echo ""
echo "8. Testing Template Endpoints"
echo "-----------------------------"

# List templates
echo -n "   GET  /templates                    -> "
TEMPLATES=$(curl -s -w "\nHTTP_CODE:%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/templates" 2>/dev/null)
HTTP_CODE=$(echo "$TEMPLATES" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ 200 OK"
else
    echo "❌ FAILED (HTTP $HTTP_CODE)"
fi

echo ""
echo "=========================================="
echo "API Testing Complete"
echo "=========================================="
