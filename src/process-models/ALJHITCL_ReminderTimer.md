# Process Model: ALJHITCL_ReminderTimer (PM4)

## Note

PM4 is NOT a standalone process model. It is implemented as a **non-interrupting boundary timer event** attached to the "Approval Task" User Input Task in PM1 (ALJHITCL_CourseRegistrationWorkflow).

This file documents the timer configuration for reference.

---

## Boundary Timer Configuration

### Attached To
- **Node:** "Approval Task" User Input Task in PM1
- **Type:** Non-interrupting Boundary Timer Event
- **Behavior:** Does NOT cancel the approval task when it fires

### Timer Settings
- **Duration:** `cons!ALJHITCL_REMINDER_DAYS` (1 day)
- **Repeat:** Yes (fires every interval until the approval task is completed)

### On Fire Actions

```
ON TIMER FIRE:
  │
  ├─ [Send Email] "Reminder: Pending Approval"
  │   → To: pv!approverUser
  │   → Subject: "Reminder: [requestTitle] awaiting your action"
  │   → Body:
  │     - Request ID and title
  │     - Days since task was assigned
  │     - Request summary (course, requester, cost)
  │     - Direct link to the approval task
  │
  └─ [Write Records] "Log History: Reminder Sent"
      → Insert into ALJHITCL_RequestHistory:
        - requestId: pv!requestId
        - action: "System reminder sent to [approverUser]"
        - actionedBy: "System"
        - actionedOn: now()
        - comments: "Automatic reminder - approval pending for [N] day(s)"
```

### Reminder Email Template

```
Subject: Reminder: [requestTitle] awaiting your action

Body:
Dear [approverDisplayName],

This is a reminder that the following request is awaiting your action:

Request ID: [requestId]
Title: [requestTitle]
Submitted By: [requestedByDisplayName]
Course: [courseName]
Cost: [costSAR] SAR
Assigned to you: [assignedDate]
Days Pending: [daysPending]

Please review and take action at your earliest convenience.

[Link to Task]

This is an automated reminder from the E Approval system.
```

---

**Test Cases Covered:** TC-049 (reminder email sent after 1 day), TC-050 (reminder repeats daily), TC-051 (reminder stops after task completion)
