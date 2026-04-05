# Process Model: ALJHITCL_TerminateRequest (PM5)

## Appian Designer Steps

Navigate to: Appian Designer > New > Process Model

### Basic Configuration
- **Name:** ALJHITCL_TerminateRequest
- **Display Name:** Terminate Request
- **Description:** Allows requester to cancel/terminate their own registration request. Sends termination signal to PM1 to end active workflow.
- **Folder:** ALJHITCL > Process Models

### Trigger
- **Type:** Related Action on ALJHITCL_RegistrationRequest record view

### Process Variables

| Variable | Type | Direction | Purpose |
|----------|------|-----------|---------|
| pv!requestId | Number (Integer) | Input | RegistrationRequest.id |
| pv!reason | Text | Input | Termination reason (from form) |
| pv!cancelledBy | Text | Input | loggedInUser() |

### Visibility Expression (Record Action)

```sail
and(
  loggedInUser() = rv!record[recordType!ALJHITCL_RegistrationRequest.fields.requestedBy],
  contains(
    {"Pending Approval", "Returned"},
    rv!record[recordType!ALJHITCL_RegistrationRequest.fields.status]
  )
)
```

### Termination Form (Simple)

```sail
a!formLayout(
  label: "Terminate Request",
  contents: {
    a!richTextDisplayField(
      value: a!richTextItem(
        text: "Are you sure you want to terminate this request? This action cannot be undone.",
        color: "NEGATIVE", style: "STRONG")),
    a!paragraphField(
      label: "Reason for Termination",
      value: pv!reason,
      saveInto: pv!reason,
      required: true,
      height: "MEDIUM",
      characterLimit: 2000)
  },
  buttons: a!buttonLayout(
    primaryButtons: {
      a!buttonWidget(label: "CONFIRM", style: "DESTRUCTIVE",
        submit: true, validate: true)
    },
    secondaryButtons: {
      a!buttonWidget(label: "CANCEL", style: "LINK",
        submit: true, skipValidation: true)
    }
  )
)
```

### Flow (Pseudo-BPMN)

```
START (Related Action from Record View)
  │
  ├─ [Script Task] "Validate Termination"
  │   → Query request: status and requestedBy
  │   → Validation:
  │     1. status must be IN ("Pending Approval", "Returned")
  │     2. pv!cancelledBy must equal request.requestedBy
  │   → If invalid: set error message, GOTO END
  │
  ├─ [XOR] "Valid?"
  │   ├─ NO → END (with error feedback)
  │   └─ YES →
  │       ├─ [Write Records] "Update Request"
  │       │   → status: "Cancelled"
  │       │   → completedOn: now()
  │       │
  │       ├─ [Write Records] "Log History"
  │       │   → action: "Request terminated by [cancelledBy].
  │       │             Reason: [reason]"
  │       │   → actionedBy: pv!cancelledBy
  │       │   → comments: pv!reason
  │       │
  │       ├─ [Send Message Event] → Signal to PM1 (terminate branch)
  │       │   → Process correlation: pv!requestId
  │       │   → This triggers the Receive Message Event in PM1's
  │       │     approval task, setting pv!isTerminated = true
  │       │
  │       ├─ [Send Email] "Notify Approvers: Request Terminated"
  │       │   → To: all approvers from ApproverDetail for this request
  │       │   → Subject: "Terminated: [requestTitle]"
  │       │   → Body: Termination reason + who terminated
  │       │
  │       ├─ [Sync Records]
  │       │   → ALJHITCL_RegistrationRequest
  │       │   → ALJHITCL_RequestHistory
  │       │
  │       └─ END
```

### Signal Integration with PM1

PM5 sends a message event using `a!sendMessage()` or equivalent:
- **Correlation Key:** `pv!requestId`
- **PM1 receives:** via non-interrupting Receive Message Event attached to the Approval Task
- **Effect:** PM1 sets `pv!isTerminated = true` and routes to TERMINATE_END branch

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Initiator |

---

**Test Cases Covered:** TC-055 (terminate pending request), TC-056 (terminate returned request), TC-057 (terminate not visible for approved/rejected)
