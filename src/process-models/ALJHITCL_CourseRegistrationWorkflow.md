# Process Model: ALJHITCL_CourseRegistrationWorkflow (PM1)

## Appian Designer Steps

Navigate to: Appian Designer > New > Process Model

### Basic Configuration
- **Name:** ALJHITCL_CourseRegistrationWorkflow
- **Display Name:** Course Registration Workflow
- **Description:** Main workflow for 2-level course registration approval. Handles submission, L1 (Direct Manager) and L2 (Finance) approvals, additional actions subprocess, reminders, and termination signal.
- **Folder:** ALJHITCL > Process Models

### Trigger
- **Type:** Process-backed Record Action on ALJHITCL_RegistrationRequest submit

### Process Variables

| Variable | Type | Direction | Default | Purpose |
|----------|------|-----------|---------|---------|
| pv!requestId | Number (Integer) | Input | - | RegistrationRequest.id |
| pv!request | Map | Internal | - | Full request record (queried at start) |
| pv!currentLevel | Number (Integer) | Internal | 1 | Current approval level (1 or 2) |
| pv!approverUser | Text | Internal | - | Current approver username |
| pv!approverDecision | Text | Internal | - | Approve / Reject / AdditionalAction / Save |
| pv!approverComments | Text | Internal | - | Comments from approver |
| pv!additionalAction | Text | Internal | - | Selected additional action |
| pv!targetUser | Text | Internal | - | Target for reassign / prior approval |
| pv!isTerminated | Boolean | Internal | false | Termination flag |

### Flow (Pseudo-BPMN)

```
START (Record Action Submit)
  │
  ├─ [Script Task] "Initialize Request"
  │   → a!queryRecordType to load full request into pv!request
  │   → Set pv!currentLevel = 1
  │   → Set pv!approverUser = pv!request.directManager
  │
  ├─ [Write Records] "Create Approver Details"
  │   → Insert ApproverDetail: Level 1 (directManager, seq=1, AND, days=1)
  │   → Insert ApproverDetail: Level 2 (financeApprover, seq=2, AND, days=1)
  ���
  ├─ [Write Records] "Log History: Request Submitted"
  │   → action: "Request submitted by [requestedBy]"
  │   → actionedBy: pv!request.requestedBy
  │
  ├─ [Sync Records] ALJHITCL_RegistrationRequest, ALJHITCL_ApproverDetail,
  │                  ALJHITCL_RequestHistory
  │
  ├─ [Send Email] "Notify Direct Manager"
  │   → To: pv!request.directManager
  │   → Subject: "Action Required: [requestTitle]"
  │   → Body: Request summary + task link
  │
  ├─ [LABEL: APPROVAL_LOOP]
  │
  ├─ [User Input Task] "Approval Task"
  │   │ Form: ALJHITCL_ApprovalTaskForm (IF2)
  │   │ Assigned To: pv!approverUser
  │   │ Priority: NORMAL
  │   │ Boundary Timer: Non-interrupting, fires every
  │   │   cons!ALJHITCL_REMINDER_DAYS days (Reminder)
  │   │
  │   │ Task Inputs:
  │   │   ri!requestId = pv!requestId
  │   │   ri!approverUser = pv!approverUser
  │   ��   ri!currentLevel = pv!currentLevel
  │   │
  │   │ Task Outputs:
  │   │   pv!approverDecision, pv!approverComments,
  │   │   pv!additionalAction, pv!targetUser
  │   │
  │   │ [Receive Message Event - non-interrupting]
  │   │   → Listens for terminate signal from PM5
  │   │   → On receive: set pv!isTerminated = true
  │   │
  │   ├─ [XOR Gateway] "Terminated?"
  │   │   ├─ [YES] → GOTO TERMINATE_END
  │   │   └─ [NO] → continue
  │   │
  │   ├─ [XOR Gateway] "Decision?"
  │   │
  │   ├── [Branch: approverDecision = "Approve"]
  │   │   ├─ [Write Records] "Update ApproverDetail"
  │   │   │   → decision: "Approved", decisionDate: now()
  │   │   │   → comments: pv!approverComments
  │   │   │
  │   │   ├─ [Write Records] "Log History: Approved at Level N"
  │   │   │   → action: "The request has been approved by [approverUser]
  ��   │   │             and sent to next level for further approval(s)"
  │   │   │             OR "The request has been approved (Final)"
  │   │   │
  │   │   ├─ [Sync Records]
  │   │   │
  │   │   ├─ [XOR Gateway] "More Levels? (currentLevel < 2)"
  │   │   │   │
  │   ���   │   ├─ [YES: currentLevel < 2]
  │   │   │   │   ├─ [Script Task] "Advance to Next Level"
  │   │   │   │   │   → pv!currentLevel = pv!currentLevel + 1
  │   │   │   │   │   → pv!approverUser = pv!request.financeApprover
  │   │   │   │   │
  │   ��   │   │   ├─ [Write Records] "Update Request: currentApprovalLevel"
  │   │   │   │   │
  │   │   │   │   ├─ [Send Email] "Notify Finance Approver"
  │   │   │   │   │   → To: pv!request.financeApprover
  │   │   │   │   │   → Subject: "Action Required: [requestTitle]"
  │   │   │   │   │
  │   ��   │   │   ├─ [Send Email] "Notify Requester: L1 Approved"
  │   │   │   │   │   → To: pv!request.requestedBy
  │   │   │   │   │   → Subject: "Update: [requestTitle] approved at Level 1"
  │   │   ��   │   │
  │   │   │   │   └─ → GOTO APPROVAL_LOOP
  │   │   │   ��
  │   │   │   └─ [NO: currentLevel = 2 — Final Approval]
  │   │   │       ├─ [Write Records] "Update Request"
  │   │   │       │   → status: "Approved", completedOn: now()
  │   │   ���       │
  │   │   │       ├─ [Send Email] "Notify Requester: Final Approval"
  │   │   │       │   → To: pv!request.requestedBy
  │   │   │       │   → Subject: "Approved: [requestTitle]"
  │   │   │       │   → Body: Full approval chain summary
  │   │   ���       ���
  │   │   │       ├─ [Sync Records]
  │   │   │       └─ END
  │   │
  │   ├── [Branch: approverDecision = "Reject"]
  │   │   ���─ [Write Records] "Update ApproverDetail"
  │   │   │   → decision: "Rejected", decisionDate: now()
  │   │   │
  │   │   ├�� [Write Records] "Update Request"
  │   │   │   → status: "Rejected", completedOn: now()
  │   │   │
  │   │   ├─ [Write Records] "Log History: Rejected"
  │   │   │   → action: "The request has been rejected by [approverUser]
  │   │   │             at Level [currentLevel]. Reason: [comments]"
  │   │   ���
  │   │   ├─ [Send Email] "Notify Requester: Rejected"
  │   │   │   → To: pv!request.requestedBy
  │   │   │   → Subject: "Rejected: [requestTitle]"
  │   │   │   ��� Body: Rejection reason + approver
  │   │   │
  │   │   ├─ [Sync Records]
  │   │   └─ END
  │   │
  │   ├── [Branch: approverDecision = "AdditionalAction"]
  │   │   ├─ [Start Subprocess] "ALJHITCL_AdditionalActionsSubProcess" (PM2)
  │   │   │   Mode: SYNCHRONOUS
  │   │   │   Inputs: pv!requestId, pv!additionalAction,
  │   │   ���           pv!approverUser (as currentApprover),
  │   │   │           pv!approverComments, pv!targetUser,
  │   │   │           pv!currentLevel
  │   │   │   Output: pv!resumeAtLevel (Number)
  │   ���   │
  │   │   ���─ [Script Task] "Set Approver After SubProcess Return"
  │   │   │   → If additionalAction = "ReturnToRequester":
  │   │   │       pv!currentLevel = 1
  │   │   │       pv!approverUser = pv!request.directManager
  ��   │   │   → If additionalAction = "ReAssign":
  │   ���   │       pv!approverUser = pv!targetUser
  │   │   │   → Else (AskMoreInfo, SendBack, PriorApproval):
  │   │   │       pv!approverUser stays same
  │   │   │
  │   │   └─ → GOTO APPROVAL_LOOP
  │   │
  │   └── [Branch: approverDecision = "Save"]
  │       └─ → GOTO APPROVAL_LOOP (task stays assigned, form state saved)
  │
  ├─ [LABEL: TERMINATE_END]
  │   ├─ [Write Records] "Update Request: status = Cancelled"
  │   ├─ [Write Records] "Log History: Request Terminated"
  │   ├─ [Send Email] "Notify all parties: Terminated"
  │   ├─ [Sync Records]
  │   └─ TERMINATE END (kills all active threads including timer)
```

### Boundary Timer (Reminder - PM4 logic)

```
Attached to: "Approval Task" User Input
Type: Non-interrupting Boundary Timer Event
Duration: cons!ALJHITCL_REMINDER_DAYS (1 day)
Repeat: Yes (fires every interval until task completed)

ON FIRE:
  ├─ [Send Email] "Reminder: Pending Approval"
  │   → To: pv!approverUser
  │   → Subject: "Reminder: [requestTitle] awaiting your action"
  ��   → Body: Days pending, request summary, task link
  │
  └─ [Write Records] "Log History: Reminder Sent"
      → action: "System reminder sent to [approverUser]"
      → actionedBy: "System"
```

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Initiator |
| ALJHITCL_Approvers | Viewer |

---

**Test Cases Covered:** TC-013 to TC-025 (Registration), TC-026 to TC-033 (L1 Approval), TC-034 to TC-037 (L2 Approval), TC-046 to TC-048 (Reassign), TC-049 to TC-054 (Notifications), TC-055 to TC-057 (Terminate)
