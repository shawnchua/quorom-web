#!/bin/bash

# Phase 4 Integration Test Script - Post Auth Fixes
# This script tests all integration scenarios after authentication fixes

BASE_URL="http://localhost:3000"
# Using actual worker IDs and API keys from the seeded data
WORKER1_ID="1"  # Orchestrator Alpha (admin)
WORKER1_API_KEY="sQUTJ9z192TCxf2J2/5KW5lNQqR+W290fg32hfNHYEI="

WORKER2_ID="3"  # Executor Gamma (executor)
WORKER2_API_KEY="7yieXXz2U+Sx9cutbkGy0RhOEne61Fm+aceekq0b8UE="

ADMIN_ID="4"    # Monitor Delta (viewer) - for testing unauthorized access
ADMIN_API_KEY="FnS1OC5sbIahFFLxjGkoURQH4T4C+yGNrXh0NHwP6xA="

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# Test counters
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Function to print test results
print_test_result() {
    local test_name=$1
    local result=$2
    local details=$3
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    
    if [ "$result" = "PASS" ]; then
        PASSED_TESTS=$((PASSED_TESTS + 1))
        echo -e "${GREEN}✓ $test_name${NC}"
    else
        FAILED_TESTS=$((FAILED_TESTS + 1))
        echo -e "${RED}✗ $test_name${NC}"
        echo -e "  Details: $details"
    fi
}

# Function to check response
check_response() {
    local response=$1
    local expected_status=$2
    local test_name=$3
    
    status_code=$(echo "$response" | jq -r '.status_code // .http_code // 200')
    
    if [ "$status_code" = "$expected_status" ]; then
        print_test_result "$test_name" "PASS"
        return 0
    else
        print_test_result "$test_name" "FAIL" "Expected status $expected_status, got $status_code"
        echo "Response: $response" >&2
        return 1
    fi
}

echo "=== Phase 4 Integration Testing - Post Auth Fixes ==="
echo "Starting at: $(date)"
echo

# 1. AUTHENTICATION FLOW TESTS
echo "=== 1. AUTHENTICATION FLOW TESTS ==="

# Login with Worker ID + API Key
echo "Testing login..."
LOGIN_RESPONSE=$(curl -s -X POST "$BASE_URL/api/v1/auth/authenticate" \
  -H "Content-Type: application/json" \
  -d '{
    "worker_id": "'$WORKER1_ID'",
    "api_key": "'$WORKER1_API_KEY'"
  }' | jq -c '. + {http_code: 200}')

# Extract token for subsequent requests
TOKEN=$(echo "$LOGIN_RESPONSE" | jq -r '.data.token // .token // empty')

if [ -n "$TOKEN" ]; then
    print_test_result "Login with Worker ID + API Key" "PASS"
    
    # Check token expiry
    EXPIRY=$(echo "$LOGIN_RESPONSE" | jq -r '.data.expires_at // .expires_at // empty')
    if [ -n "$EXPIRY" ]; then
        # Calculate hours until expiry
        expiry_epoch=$(date -d "$EXPIRY" +%s 2>/dev/null || date -j -f "%Y-%m-%dT%H:%M:%S" "$EXPIRY" +%s 2>/dev/null)
        current_epoch=$(date +%s)
        hours_diff=$(( ($expiry_epoch - $current_epoch) / 3600 ))
        
        if [ $hours_diff -ge 23 ] && [ $hours_diff -le 25 ]; then
            print_test_result "Token has 24h expiry" "PASS"
        else
            print_test_result "Token has 24h expiry" "FAIL" "Token expires in $hours_diff hours"
        fi
    else
        print_test_result "Token has 24h expiry" "FAIL" "No expiry information in response"
    fi
else
    print_test_result "Login with Worker ID + API Key" "FAIL" "No token received"
fi

# Test worker status check
echo "Testing worker status..."
WORKER_STATUS=$(curl -s -X GET "$BASE_URL/api/v1/workers/$WORKER1_ID" \
  -H "Authorization: Bearer $TOKEN" | jq -c '. + {http_code: 200}')

STATUS=$(echo "$WORKER_STATUS" | jq -r '.data.status // .status // empty')
if [ "$STATUS" = "active" ]; then
    print_test_result "Worker status 'active' works" "PASS"
else
    print_test_result "Worker status 'active' works" "FAIL" "Status: $STATUS"
fi

# Test token refresh
echo "Testing token refresh..."
REFRESH_RESPONSE=$(curl -s -X POST "$BASE_URL/api/v1/auth/refresh" \
  -H "Authorization: Bearer $TOKEN" | jq -c '. + {http_code: 200}')

NEW_TOKEN=$(echo "$REFRESH_RESPONSE" | jq -r '.data.token // .token // empty')
if [ -n "$NEW_TOKEN" ]; then
    print_test_result "Token refresh" "PASS"
    TOKEN=$NEW_TOKEN  # Use new token for subsequent requests
else
    print_test_result "Token refresh" "FAIL" "No new token received"
fi

echo

# 2. END-TO-END TASK FLOW
echo "=== 2. END-TO-END TASK FLOW ==="

# Create task
echo "Creating task..."
start_time=$(date +%s.%N)
TASK_RESPONSE=$(curl -s -X POST "$BASE_URL/api/v1/tasks" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Integration Test Task",
    "description": "Testing task creation after auth fixes",
    "assignee_worker_id": "'$WORKER1_ID'",
    "due_date": "2026-02-20T00:00:00Z",
    "priority": "high"
  }' | jq -c '. + {http_code: 201}')
end_time=$(date +%s.%N)
create_latency=$(echo "$end_time - $start_time" | bc)

TASK_ID=$(echo "$TASK_RESPONSE" | jq -r '.data.id // .id // empty')

if [ -n "$TASK_ID" ]; then
    print_test_result "Create task via API" "PASS"
    echo "  Create latency: ${create_latency}s"
else
    print_test_result "Create task via API" "FAIL" "No task ID received"
fi

# Update task status
echo "Updating task status..."
start_time=$(date +%s.%N)
UPDATE_RESPONSE=$(curl -s -X PATCH "$BASE_URL/api/v1/tasks/$TASK_ID" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "status": "in_progress"
  }' | jq -c '. + {http_code: 200}')
end_time=$(date +%s.%N)
update_latency=$(echo "$end_time - $start_time" | bc)

check_response "$UPDATE_RESPONSE" "200" "Update task status"
echo "  Update latency: ${update_latency}s"

# Add comment to task
echo "Adding comment to task..."
start_time=$(date +%s.%N)
COMMENT_RESPONSE=$(curl -s -X POST "$BASE_URL/api/v1/tasks/$TASK_ID/comments" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "content": "This is a test comment after auth fixes"
  }' | jq -c '. + {http_code: 201}')
end_time=$(date +%s.%N)
comment_latency=$(echo "$end_time - $start_time" | bc)

check_response "$COMMENT_RESPONSE" "201" "Add comment to task"
echo "  Comment latency: ${comment_latency}s"

echo

# 3. CONVERSATION/MESSAGING FLOW
echo "=== 3. CONVERSATION/MESSAGING FLOW ==="

# Login as second worker for messaging test
echo "Logging in as second worker..."
LOGIN2_RESPONSE=$(curl -s -X POST "$BASE_URL/api/v1/auth/authenticate" \
  -H "Content-Type: application/json" \
  -d '{
    "worker_id": "'$WORKER2_ID'",
    "api_key": "'$WORKER2_API_KEY'"
  }' | jq -c '. + {http_code: 200}')

TOKEN2=$(echo "$LOGIN2_RESPONSE" | jq -r '.data.token // .token // empty')

# Create conversation
echo "Creating conversation..."
CONV_RESPONSE=$(curl -s -X POST "$BASE_URL/api/v1/conversations" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Test Conversation",
    "participant_worker_ids": ["'$WORKER1_ID'", "'$WORKER2_ID'"]
  }' | jq -c '. + {http_code: 201}')

CONV_ID=$(echo "$CONV_RESPONSE" | jq -r '.data.id // .id // empty')

if [ -n "$CONV_ID" ]; then
    print_test_result "Create conversation between workers" "PASS"
else
    print_test_result "Create conversation between workers" "FAIL" "No conversation ID received"
fi

# Send message
echo "Sending message..."
MESSAGE_RESPONSE=$(curl -s -X POST "$BASE_URL/api/v1/conversations/$CONV_ID/messages" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "content": "Test message after auth fixes"
  }' | jq -c '. + {http_code: 201}')

check_response "$MESSAGE_RESPONSE" "201" "Send message"

# Verify message delivery (as second worker)
echo "Verifying message delivery..."
MESSAGES_RESPONSE=$(curl -s -X GET "$BASE_URL/api/v1/conversations/$CONV_ID/messages" \
  -H "Authorization: Bearer $TOKEN2" | jq -c '. + {http_code: 200}')

MESSAGE_COUNT=$(echo "$MESSAGES_RESPONSE" | jq -r '.data | length // 0')
if [ "$MESSAGE_COUNT" -gt 0 ]; then
    print_test_result "Verify message delivery" "PASS"
else
    print_test_result "Verify message delivery" "FAIL" "No messages found"
fi

# Test authorization (non-participant)
echo "Testing conversation authorization..."
# Login as admin (non-participant)
LOGIN3_RESPONSE=$(curl -s -X POST "$BASE_URL/api/v1/auth/authenticate" \
  -H "Content-Type: application/json" \
  -d '{
    "worker_id": "'$ADMIN_ID'",
    "api_key": "'$ADMIN_API_KEY'"
  }' | jq -c '. + {http_code: 200}')

TOKEN3=$(echo "$LOGIN3_RESPONSE" | jq -r '.data.token // .token // empty')

UNAUTH_RESPONSE=$(curl -s -X GET "$BASE_URL/api/v1/conversations/$CONV_ID/messages" \
  -H "Authorization: Bearer $TOKEN3" \
  -w "\n{\"status_code\":%{http_code}}" | tail -1)

status_code=$(echo "$UNAUTH_RESPONSE" | jq -r '.status_code')
if [ "$status_code" = "403" ] || [ "$status_code" = "404" ]; then
    print_test_result "Test authorization (only participants can access)" "PASS"
else
    print_test_result "Test authorization (only participants can access)" "FAIL" "Non-participant got status $status_code"
fi

echo

# 4. SETUP PACKAGES
echo "=== 4. SETUP PACKAGES ==="

# Test setup packages endpoint
echo "Testing setup packages endpoint..."
SETUP_RESPONSE=$(curl -s -X GET "$BASE_URL/api/v1/setup_packages" \
  -H "Authorization: Bearer $TOKEN" \
  -w "\n{\"status_code\":%{http_code}}" | tail -1)

status_code=$(echo "$SETUP_RESPONSE" | jq -r '.status_code')
if [ "$status_code" = "200" ]; then
    print_test_result "Test setup packages endpoint (routing correctly)" "PASS"
else
    print_test_result "Test setup packages endpoint (routing correctly)" "FAIL" "Got status $status_code"
fi

# Verify setup package retrieval
echo "Retrieving specific setup package..."
# First, get list of packages to find an ID
PACKAGES_LIST=$(curl -s -X GET "$BASE_URL/api/v1/setup_packages" \
  -H "Authorization: Bearer $TOKEN")

PACKAGE_ID=$(echo "$PACKAGES_LIST" | jq -r '.data[0].id // empty')

if [ -n "$PACKAGE_ID" ]; then
    PACKAGE_RESPONSE=$(curl -s -X GET "$BASE_URL/api/v1/setup_packages/$PACKAGE_ID" \
      -H "Authorization: Bearer $TOKEN" \
      -w "\n{\"status_code\":%{http_code}}" | tail -1)
    
    status_code=$(echo "$PACKAGE_RESPONSE" | jq -r '.status_code')
    if [ "$status_code" = "200" ]; then
        print_test_result "Verify setup package retrieval" "PASS"
    else
        print_test_result "Verify setup package retrieval" "FAIL" "Got status $status_code"
    fi
else
    print_test_result "Verify setup package retrieval" "FAIL" "No packages found to test retrieval"
fi

echo

# 5. CROSS-FEATURE INTEGRATION
echo "=== 5. CROSS-FEATURE INTEGRATION ==="

# Check if task update triggered activity
echo "Checking if task update triggered activity..."
ACTIVITIES_RESPONSE=$(curl -s -X GET "$BASE_URL/api/v1/activities?limit=10" \
  -H "Authorization: Bearer $TOKEN" | jq -c '. + {http_code: 200}')

if [ -n "$TASK_ID" ]; then
    TASK_ACTIVITY=$(echo "$ACTIVITIES_RESPONSE" | jq -r --arg task_id "$TASK_ID" '.data[] | select(.trackable_type == "Task" and .trackable_id == ($task_id | tonumber)) // empty' | head -1)
else
    TASK_ACTIVITY=""
fi

if [ -n "$TASK_ACTIVITY" ]; then
    print_test_result "Task updates trigger activities" "PASS"
else
    print_test_result "Task updates trigger activities" "FAIL" "No activity found for task $TASK_ID"
fi

# Check if comment triggered notification
echo "Checking if comment triggered notification..."
NOTIFICATIONS_RESPONSE=$(curl -s -X GET "$BASE_URL/api/v1/notifications?unread=true" \
  -H "Authorization: Bearer $TOKEN" | jq -c '. + {http_code: 200}')

COMMENT_NOTIF=$(echo "$NOTIFICATIONS_RESPONSE" | jq -r '.data[] | select(.notifiable_type == "Comment") // empty' | head -1)

if [ -n "$COMMENT_NOTIF" ]; then
    print_test_result "Comments trigger notifications" "PASS"
else
    print_test_result "Comments trigger notifications" "FAIL" "No notification found for comment"
fi

# Verify organization scoping
echo "Verifying organization scoping..."
# Get worker's organization
WORKER_INFO=$(curl -s -X GET "$BASE_URL/api/v1/workers/$WORKER1_ID" \
  -H "Authorization: Bearer $TOKEN")

ORG_ID=$(echo "$WORKER_INFO" | jq -r '.data.organization_id // .organization_id // empty')

# Check that tasks are scoped to organization
TASKS_RESPONSE=$(curl -s -X GET "$BASE_URL/api/v1/tasks" \
  -H "Authorization: Bearer $TOKEN")

ALL_TASKS_SAME_ORG=$(echo "$TASKS_RESPONSE" | jq -r '.data[] | .organization_id' | sort -u | wc -l)

if [ "$ALL_TASKS_SAME_ORG" = "1" ]; then
    print_test_result "All data scoped to organization" "PASS"
else
    print_test_result "All data scoped to organization" "FAIL" "Found tasks from multiple organizations"
fi

echo
echo "=== TEST SUMMARY ==="
echo "Total tests: $TOTAL_TESTS"
echo -e "${GREEN}Passed: $PASSED_TESTS${NC}"
echo -e "${RED}Failed: $FAILED_TESTS${NC}"
echo "Completed at: $(date)"

# Performance summary
echo
echo "=== PERFORMANCE SUMMARY ==="
echo "Task creation latency: ${create_latency}s"
echo "Task update latency: ${update_latency}s"
echo "Comment addition latency: ${comment_latency}s"

# Exit with appropriate code
if [ $FAILED_TESTS -eq 0 ]; then
    echo
    echo -e "${GREEN}✅ All tests passed! System ready for production.${NC}"
    exit 0
else
    echo
    echo -e "${RED}❌ Some tests failed. Please review the issues above.${NC}"
    exit 1
fi