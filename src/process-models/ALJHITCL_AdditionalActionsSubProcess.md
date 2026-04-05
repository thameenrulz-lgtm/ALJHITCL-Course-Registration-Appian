# Process Model: ALJHITCL_AdditionalActionsSubProcess (PM2)

## Appian Designer Steps

Navigate to: Appian Designer > New > Process Model

### Basic Configuration
- **Name:** ALJHITCL_AdditionalActionsSubProcess
- **Display Name:** Additional Actions Sub-Process
- **Description:** Handles 5 additional actions triggered by approvers: Ask More Info, Reassign, Return to Requester, Send Back for Correction, and Request Prior Approval. Called synchronously from PM1.
- **Folder:** ALJHITCL > Process Models

### Trigger
- **Type:** Called synchronously from PM1 (ALJHITCL_CourseRegistrationWorkflow)

### Process Variables

| Variable | Type | Direction | Purpose |
|----------|------|-----------|---------|
| pv!requestId | Number (Integer) | Input | RegistrationRequest.id |
| pv!action | Text | Input | AskMoreInfo / ReAssign / ReturnToRequester / SendBackForCorrection / RequestPriorApproval |
| pv!currentApprover | Text | Input | Who initiated the action |
| pv!comments | Text | Input | Approver's comments |
| pv!targetUser | Text | Input | For ReAssign / PriorApproval |
| pv!currentLevel | Number (Integer) | Input | Current approval level |
| pv!resumeAtLevel | Number (Integer) | Output | Which level to resume at |

### Flow (Pseudo-BPMN)

```
START
  │
  ├─ [XOR Gateway] "Which Action?"
  │
  │── [Branch: "AskMoreInfo"]
  │   ├─ [Write Records] "Log History"
  │   │   → action: "More information requested from requester
  │   │             by [currentApprover]"
  │   │   → comments: pv!comments
  │   ├─ [Sync Records]
  │   ├─ [Send Email] "Notify Requester: Info Needed"
  │   │   → To: request.requestedBy
  │   │   → Body: Approver's question + link to respond
  │   ├─ [User Input Task] "Provide Additional Information"
  │   ���   Assigned To: request.requestedBy
  ��   │   Form: Simple form with:
  │   │     → Approver's question (read-only)
  │   │     → Response paragraph field
  │   │     → File upload for additional docs
  │   │   Outputs: requesterResponse (Text), additionalDocs (List of Document)
  │   ├─ [Write Records] "Log History: Info Provided"
  │   │   → action: "Additional information provided by [requestedBy]"
  │   ├─ [Write Records] "Save additional docs to RequestDocument"
  │   ├─ [Sync Records]
  │   ├─ [Send Email] "Notify Approver: Info Received"
  │   ├─ Set pv!resumeAtLevel = pv!currentLevel
  │   └─ END
  │
  │── [Branch: "ReAssign"]
  │   ├─ [Write Records] "Update ApproverDetail: approverUser = targetUser"
  │   ├─ [Write Records] "Log History"
  │   │   → action: "Delegated to → [targetUser]. The Task has been
  ��   │             assigned to both delegator and delegatee"
  │   ├─ [Sync Records]
  │   ├─ [Send Email] "Notify Delegator" → confirmation
  │   ��─ [Send Email] "Notify Delegatee" → task link
  │   ├�� Set pv!resumeAtLevel = pv!currentLevel
  │   └─ END
  │
  ���── [Branch: "ReturnToRequester"]
  │   ├─ [Write Records] "Update Request: status = Returned"
  │   ├─ [Write Records] "Log History: Returned for Revision"
  │   │   → action: "Request returned to requester for revision
  │   │             by [currentApprover]"
  │   ├─ [Sync Records]
  │   ├─ [Send Email] "Notify Requester: Returned"
  │   ├─ [User Input Task] "Revise and Resubmit"
  │   │   Assigned To: request.requestedBy
  │   │   Form: ALJHITCL_CourseRegistrationForm (IF1 in edit mode)
  │   │     → Pre-populated with existing request data
  │   │     → All fields editable
  │   │   On Submit:
  │   │     → Update RegistrationRequest record with revised data
  │   │     → Set status back to "Pending Approval"
  ��   │     → Reset currentApprovalLevel to 1
  │   ├─ [Write Records] "Log History: Resubmitted"
  │   │   → action: "Request revised and resubmitted by [requestedBy]"
  │   ├─ [Sync Records]
  │   ├─ [Send Email] "Notify Direct Manager: Resubmitted"
  │   ├─ Set pv!resumeAtLevel = 1 (restart from Level 1)
  │   └─ END
  │
  │── [Branch: "SendBackForCorrection"]
  │   ├�� [Write Records] "Log History"
  │   │   → action: "Sent back for correction by [currentApprover]:
  │   │             [comments]"
  │   ├─ [Sync Records]
  │   ├─ [Send Email] "Notify Requester: Corrections Needed"
  │   │   → Body: Approver's correction comments highlighted
  │   ├─ [User Input Task] "Apply Corrections"
  │   │   Assigned To: request.requestedBy
  │   │   Form: Simple form showing:
  │   │     → Approver's correction comments (read-only, highlighted)
  │   │     → Editable fields for corrections
  │   │   On Submit: Update request record
  │   ├─ [Write Records] "Log History: Corrections Applied"
  │   ├─ [Sync Records]
  │   ├─ [Send Email] "Notify Approver: Corrections Applied"
  │   ├─ Set pv!resumeAtLevel = pv!currentLevel (back to SAME approver)
  │   └─ END
  │
  └── [Branch: "RequestPriorApproval"]
      ├─ [Write Records] "Create ApproverDetail"
      │   → approverUser: pv!targetUser
      │   → isPriorApprover: true
      ���   → parentApproverId: current approver's detail id
      │   → sequenceLevel: pv!currentLevel
      │   → numberOfDays: cons!ALJHITCL_DEFAULT_APPROVAL_DAYS
      ├─ [Write Records] "Log History"
      ��   → action: "Prior approval requested from [targetUser]
      │             by [currentApprover]"
      ├─ [Sync Records]
      ├─ [Send Email] "Notify Prior Approver"
      │   → Subject: "Recommendation Requested: [requestTitle]"
      ├─ [User Input Task] "Provide Recommendation"
      │   Assigned To: pv!targetUser
      │   Form: Simple form showing:
      │     → Request summary (read-only)
      │     → Recommendation: Approve / Reject radio
      │     → Comments field
      │   Outputs: recommendation, recommendComments
      ├─ [Write Records] "Update Prior ApproverDetail"
      │   → decision: recommendation
      │   ��� decisionDate: now()
      │   → comments: recommendComments
      ├�� [Write Records] "Log History: Recommendation Received"
      │   → action: "Recommendation received from [targetUser]:
      │             [recommendation]"
      ├─ [Sync Records]
      ├─ [Send Email] "Notify Original Approver: Recommendation Ready"
      ├─ Set pv!resumeAtLevel = pv!currentLevel
      └─ END
```

### Action Summary

| Action | Target User | Status Change | Resume Behavior |
|--------|-------------|---------------|-----------------|
| AskMoreInfo | Requester | No change | Same approver, same level |
| ReAssign | New approver | No change | New approver, same level |
| ReturnToRequester | Requester | → "Returned" → "Pending Approval" | L1 (restart) |
| SendBackForCorrection | Requester | No change | Same approver, same level |
| RequestPriorApproval | Prior approver | No change | Same approver after recommendation |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |

---

**Test Cases Covered:** TC-038 to TC-045 (Additional Actions), TC-046 to TC-048 (Reassign & Delegation), TC-074 (prior approval)
