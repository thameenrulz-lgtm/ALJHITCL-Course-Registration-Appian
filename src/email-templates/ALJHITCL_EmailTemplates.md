# Email Templates: ALJHITCL Course Registration

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule (one per template)
Or use Send Email smart service with inline HTML in Process Models.

---

## Template 1: Request Submitted (to Direct Manager)

**Trigger:** PM1 — After request submission, before Approval Task  
**Recipient:** `pv!request.directManager`

```
Subject: Action Required: Course Registration - [courseName] - [requesterName]

Body:
  Dear [managerName],

  A new course registration request requires your review and approval.

  Request ID: [requestId]
  Request Title: [requestTitle]
  Submitted By: [requesterName]
  Course: [courseName] ([courseCode])
  Cost: [costSAR] SAR
  Provider: [trainingProvider]

  Please review and take action:
  [Link to Approval Task]

  Regards,
  E Approval System
```

**SAIL Expression for Body:**
```sail
concat(
  "Dear ", rule!ALJHITCL_getUserDisplayName(pv!request.directManager), ",", char(10), char(10),
  "A new course registration request requires your review and approval.", char(10), char(10),
  "Request ID: ", pv!request.requestId, char(10),
  "Request Title: ", pv!request.requestTitle, char(10),
  "Submitted By: ", rule!ALJHITCL_getUserDisplayName(pv!request.requestedBy), char(10),
  "Course: ", pv!request.course.courseName, " (", pv!request.course.courseCode, ")", char(10),
  "Cost: ", pv!request.course.costSAR, " SAR", char(10),
  "Provider: ", pv!request.course.trainingProvider, char(10), char(10),
  "Please review and take action:", char(10),
  concat("https://", cons!ALJHITCL_SITE_URL, "/suite/tempo/tasks"), char(10), char(10),
  "Regards,", char(10),
  "E Approval System"
)
```

---

## Template 2: Approved at Level 1 (to Finance Approver)

**Trigger:** PM1 — After L1 Approve, before L2 Approval Task  
**Recipient:** `pv!request.financeApprover`

```
Subject: Action Required: Course Registration - [requestId] - Finance Review

Body:
  Dear [financeApproverName],

  The following course registration request has been approved by
  the Direct Manager and requires your Finance review.

  Request ID: [requestId]
  Request Title: [requestTitle]
  Submitted By: [requesterName]
  Course: [courseName] - [costSAR] SAR
  Approved By (L1): [managerName] on [approvalDate]

  Please review and take action:
  [Link to Approval Task]
```

---

## Template 3: L1 Approved Notification (to Requester)

**Trigger:** PM1 — After L1 Approve  
**Recipient:** `pv!request.requestedBy`

```
Subject: Update: [requestTitle] approved at Level 1

Body:
  Dear [requesterName],

  Your course registration request has been approved by your Direct Manager
  and has been forwarded to Finance for further review.

  Request ID: [requestId]
  Approved By: [managerName]
  Next Approver: [financeApproverName] (Finance)

  You will be notified once Finance has reviewed the request.
```

---

## Template 4: Final Approval (to Requester)

**Trigger:** PM1 — After L2 (Final) Approve  
**Recipient:** `pv!request.requestedBy`

```
Subject: Approved: [requestTitle]

Body:
  Dear [requesterName],

  Your course registration request has been approved.

  Request ID: [requestId]
  Course: [courseName]
  Dates: [startDate] - [endDate]
  Location: [location]

  Approval Chain:
  - Level 1 ([managerName]): Approved on [l1Date]
  - Level 2 ([financeName]): Approved on [l2Date]
```

---

## Template 5: Rejected (to Requester)

**Trigger:** PM1 — After Reject at any level  
**Recipient:** `pv!request.requestedBy`

```
Subject: Rejected: [requestTitle]

Body:
  Dear [requesterName],

  Your course registration request has been rejected.

  Request ID: [requestId]
  Rejected By: [approverName] at Level [level]
  Reason: [comments]

  If you have questions, please contact [approverName] directly.
```

---

## Template 6: Reminder (to Approver)

**Trigger:** PM1 — Boundary Timer (fires every REMINDER_DAYS)  
**Recipient:** `pv!approverUser`

```
Subject: Reminder: [requestTitle] awaiting your action

Body:
  Dear [approverName],

  The following request has been pending your action for [N] day(s).

  Request ID: [requestId]
  Request Title: [requestTitle]
  Submitted By: [requesterName]
  Pending Since: [submittedDate]

  Please take action:
  [Link to Approval Task]
```

---

## Template 7: Additional Action Notifications

### 7a: Ask More Info (to Requester)

```
Subject: Information Requested: [requestTitle]
Body: [approverName] has requested additional information on your request.
      Comments: [comments]
      [Link to Provide Info Task]
```

### 7b: Reassign (to New Approver)

```
Subject: Task Assigned: [requestTitle]
Body: [originalApprover] has delegated the approval of this request to you.
      [Link to Approval Task]
```

### 7c: Return to Requester

```
Subject: Action Required: [requestTitle] returned for revision
Body: Your request has been returned by [approverName] for revision.
      Comments: [comments]
      [Link to Revise Task]
```

### 7d: Send Back for Correction

```
Subject: Corrections Required: [requestTitle]
Body: [approverName] has sent your request back for corrections.
      Required Corrections: [comments]
      [Link to Correction Task]
```

### 7e: Request Prior Approval (to Prior Approver)

```
Subject: Recommendation Requested: [requestTitle]
Body: [approverName] has requested your recommendation on this request.
      [Link to Recommendation Task]
```

### 7f: Prior Approval Complete (to Original Approver)

```
Subject: Recommendation Received: [requestTitle]
Body: [priorApproverName] has provided their recommendation: [recommendation]
      Comments: [recommendComments]
      [Link to Approval Task]
```

---

## Template 8: Request Terminated (to Approvers)

**Trigger:** PM5 — After termination  
**Recipient:** All approvers from ApproverDetail

```
Subject: Terminated: [requestTitle]
Body:
  Dear [approverName],

  The following request has been terminated by the requester.

  Request ID: [requestId]
  Terminated By: [cancelledByName]
  Reason: [reason]

  No further action is required.
```

---

### Common Variables

| Placeholder | Source |
|-------------|--------|
| [requestId] | `pv!request.requestId` |
| [requestTitle] | `pv!request.requestTitle` |
| [requesterName] | `rule!ALJHITCL_getUserDisplayName(pv!request.requestedBy)` |
| [managerName] | `rule!ALJHITCL_getUserDisplayName(pv!request.directManager)` |
| [financeApproverName] | `rule!ALJHITCL_getUserDisplayName(pv!request.financeApprover)` |
| [approverName] | `rule!ALJHITCL_getUserDisplayName(pv!approverUser)` |
| [courseName] | `pv!request.course.courseName` |
| [courseCode] | `pv!request.course.courseCode` |
| [costSAR] | `pv!request.course.costSAR` |
| [trainingProvider] | `pv!request.course.trainingProvider` |
| [startDate] | `text(pv!request.course.startDate, "dd MMM yyyy")` |
| [endDate] | `text(pv!request.course.endDate, "dd MMM yyyy")` |
| [location] | `pv!request.course.location` |
| [comments] | `pv!approverComments` |
| [Link to Approval Task] | `concat("https://", cons!ALJHITCL_SITE_URL, "/suite/tempo/tasks")` |

---

**Test Cases Covered:** TC-049 to TC-054 (Notifications)
