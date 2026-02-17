# Remaining Issues After Phase 4 Testing

## Critical Issues (Blocks Production)

### 1. Setup Packages Controller Error
**Issue:** 500 error on `/api/v1/setup_packages` endpoint  
**Symptoms:** Repeated calls to `config` method in logs  
**Impact:** Workers cannot download setup packages  
**Fix:** Debug SetupPackagesController#index method, likely infinite recursion

## Non-Critical Issues (Can Deploy Without)

### 2. Authentication Response Fields
**Issue:** Missing fields in auth responses  
- Worker status not returned in `/api/v1/workers/:id`
- Token refresh not returning new token
- Token expiry showing negative hours (parsing issue)

**Impact:** Minor - auth works but responses incomplete  
**Fix:** Update serializers to include missing fields

### 3. Conversation API Issues
**Issue:** Conversation creation not returning ID  
**Symptoms:** POST to `/api/v1/conversations` returns 201 but no conversation ID  
**Impact:** Messaging feature partially broken  
**Fix:** Check ConversationsController#create response

### 4. Missing Routes
**Issue:** Test expects routes that don't exist  
- `/api/v1/activities` - should use `/api/v1/visibility/activities`  
- `/api/v1/notifications` - not implemented

**Impact:** Features unavailable  
**Fix:** Either implement routes or update documentation

## Quick Wins

1. **Update test script** to use correct activity endpoint
2. **Fix date parsing** in token expiry check
3. **Add worker status** to WorkerSerializer
4. **Debug setup packages** index action

## Production Deployment Plan

### Safe to Deploy Now ✅
- Authentication (working)
- Task management (fully functional)
- Comments (working)
- Organization isolation (verified)

### Disable Until Fixed ⚠️
- Setup packages feature
- Activity feed
- Notifications

### Monitor in Production 📊
- Auth token expiry times
- API response times (currently excellent)
- Conversation creation success rate