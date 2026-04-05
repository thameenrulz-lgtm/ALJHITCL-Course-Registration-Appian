# Testing: End-to-End Scenario Testing (Task 17)

## Test Scope
Validate 8 complete end-to-end workflows covering all major paths through the application.

---

## TC-067: E2E Happy Path — Full Approval

**Steps:**
1. Ensure active course "Project Management Fundamentals" exists
2. Associate submits registration request
3. Direct Manager receives task → reviews → APPROVES
4. Finance Approver receives task → reviews → APPROVES

**Verification:**
- [ ] Status progresses: Draft → Pending Approval → Approved
- [ ] Progress tracker shows all 3 stages green at end
- [ ] Email sent to Manager after submission
- [ ] Email sent to Finance after L1 approval
- [ ] Email sent to Requester after L1 approval (status update)
- [ ] Email sent to Requester after L2 approval (final)
- [ ] Request History shows complete audit trail:
  - Request submitted by [user]
  - Approved by [manager] at Level 1
  - Approved by [finance] at Level 2 (Final)
- [ ] completedOn is set on the record

---

## TC-068: E2E Rejection at L1

**Steps:**
1. Associate submits registration
2. Manager REJECTS with comment "Budget not available"

**Verification:**
- [ ] Status = Rejected
- [ ] No L2 approval task created
- [ ] Requester receives rejection email with reason
- [ ] Request History shows: Submit → Reject with reason
- [ ] completedOn is set

---

## TC-069: E2E Rejection at L2

**Steps:**
1. Associate submits → L1 Manager approves → L2 Finance rejects

**Verification:**
- [ ] History shows: Submit → L1 Approve → L2 Reject
- [ ] Requester receives rejection email mentioning L2 and reason
- [ ] Status = Rejected
- [ ] L1 approval record preserved (decision = Approved)
- [ ] L2 approval record shows decision = Rejected

---

## TC-070: E2E Return and Resubmit

**Steps:**
1. Associate submits
2. Manager selects Additional Actions → "Return to Requester"
3. Associate receives edit task, modifies justification
4. Associate resubmits
5. Approval restarts from L1

**Verification:**
- [ ] Status goes: Pending → Returned → Pending (on resubmit)
- [ ] currentApprovalLevel reset to 1
- [ ] Manager gets new approval task after resubmit
- [ ] History shows: Submit → Returned → Resubmitted
- [ ] Modified fields are updated on the record

---

## TC-071: E2E Ask More Info

**Steps:**
1. Associate submits
2. Manager selects Additional Actions → "Ask More Information"
3. Associate receives info request task, provides response
4. Manager receives notification, reviews updated info
5. Manager approves → Finance approves

**Verification:**
- [ ] Requester receives info request email
- [ ] Response saved to request history
- [ ] Additional documents saved to RequestDocument
- [ ] Manager notified when info provided
- [ ] Full approval chain completes normally

---

## TC-072: E2E Terminate

**Steps:**
1. Associate submits registration
2. Before Manager acts, Requester clicks "Terminate Request"
3. Enters reason and confirms

**Verification:**
- [ ] Status = Cancelled
- [ ] Manager's approval task removed/cancelled
- [ ] Approver receives termination notification email
- [ ] History shows: Submit → Terminated by [user]. Reason: [reason]
- [ ] Request no longer shows "Terminate" action (already cancelled)

---

## TC-073: E2E Multiple Concurrent Requests

**Steps:**
1. Same user submits Request A for Course X
2. Same user submits Request B for Course Y
3. Process both independently

**Verification:**
- [ ] Each has unique Request ID (different NNNN sequence)
- [ ] Independent workflow instances
- [ ] Approving Request A does NOT affect Request B
- [ ] Both visible in user's request list
- [ ] Separate history trails

---

## TC-074: E2E Prior Approval

**Steps:**
1. Associate submits registration
2. Manager selects Additional Actions → "Request for Prior Approval / Recommend"
3. Selects HR Lead as prior approver
4. HR Lead receives recommendation task, provides "Approve" recommendation
5. Manager sees recommendation in Additional Approver Details
6. Manager makes final approval decision

**Verification:**
- [ ] Prior approver record created (isPriorApprover = true)
- [ ] parentApproverId links to Manager's approver detail
- [ ] HR Lead receives email notification
- [ ] Recommendation decision saved to ApproverDetail
- [ ] Additional Approver Details table shows in IF2
- [ ] Manager receives notification when recommendation ready
- [ ] Manager can see recommendation before making decision
- [ ] History shows: Submit → Prior approval requested → Recommendation received

---

**Test Cases Covered:** TC-067 to TC-074 (E2E Scenarios module)
