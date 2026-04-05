# Testing: Performance and Edge Case Testing (Task 18)

## Test Scope
Validate application performance under load and edge cases with special inputs.

---

## TC-075: Form Load Time

**Setup:** Request with 5+ documents and 10+ history entries

**Steps:**
1. Open approval task form (IF2) for the prepared request
2. Measure page load time from click to fully rendered

**Expected:** Loads within 3 seconds

**Verification:**
- [ ] All sections render (Requester Details, Request Details, Course Card, Approver Details, Documents, History)
- [ ] Document links functional
- [ ] History grid loads with pagination (10 per page)
- [ ] No timeout errors

---

## TC-076: Bulk Upload 500 Rows

**Setup:** Create Excel template with 500 valid course rows

**Steps:**
1. Login as Admin
2. Click "Bulk Upload Courses"
3. Upload the 500-row Excel file
4. Measure processing time

**Expected:** Completes within 30 seconds

**Verification:**
- [ ] All 500 courses inserted
- [ ] Success message: "500 courses uploaded successfully."
- [ ] All courses appear in Record List with Data Sync
- [ ] No partial failures (all or nothing)

---

## TC-077: Comment 2000 Character Limit

**Steps:**
1. Open approval task form (IF2)
2. Enter exactly 2000 characters in Comments field
3. Verify counter shows "2000/2000 characters has been entered"
4. Attempt to type additional character

**Expected:** 
- [ ] Counter updates in real-time as characters are typed
- [ ] At 2000 characters, no more input accepted
- [ ] Form submission succeeds with 2000 characters
- [ ] Comments saved correctly and displayed in history

---

## TC-078: Special Characters

**Steps:**
1. Open registration form (IF1)
2. Enter justification with special characters:
   - Arabic text: مرحبا بالعالم
   - HTML entities: &, <, >, "quotes", 'apostrophes'
   - Unicode: emoji, accented characters (é, ñ, ü)
   - SQL-like: `'; DROP TABLE --`
3. Submit the request
4. Reopen the request (via approval form or record view)

**Verification:**
- [ ] All characters saved correctly to database
- [ ] All characters displayed correctly in all views (IF1, IF2, IF6)
- [ ] No XSS or injection vulnerabilities
- [ ] No encoding corruption
- [ ] Arabic text renders RTL correctly (if applicable)
- [ ] History entry displays special characters correctly

---

## Additional Edge Cases (Recommended)

### Concurrent Approval

1. Two approvers open the same task simultaneously (shouldn't happen in normal flow, but test defensive behavior)
2. Expected: Only one can submit; second gets an error or stale data warning

### Empty Course Catalog

1. Deactivate all courses
2. Open registration form (IF1)
3. Expected: Course dropdown shows no options, clear message to user

### Network Timeout During Submission

1. Submit a request
2. If process takes too long, verify timeout handling
3. Expected: Clear error message, no duplicate records

### Maximum Documents

1. Upload exactly 10 memo documents (max)
2. Upload exactly 10 supporting documents (max)
3. Attempt to upload an 11th
4. Expected: File upload field blocks the 11th file

---

**Test Cases Covered:** TC-075 to TC-078 (Performance module)
