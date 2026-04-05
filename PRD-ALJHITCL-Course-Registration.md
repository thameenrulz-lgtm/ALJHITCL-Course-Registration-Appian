# Product Requirements Document (PRD)
# ALJHITCL Course Registration and Approval Process
**CR-3269 | Version 1.0 | April 2026**

---

## 1. Overview

### 1.1 Purpose
Build a new Appian application for ALJ Holdings International Training Center Limited (ALJHITCL) that digitizes and automates the course registration and approval process for ALJ associates. The application replaces a manual training approval workflow with a structured, trackable, multi-level approval system hosted on the existing ALJ Appian "E Approval" site.

### 1.2 Business Context
Currently, training approvals are handled manually, leading to tracking difficulties, data inaccuracies, and bottlenecks. This application will automate the end-to-end lifecycle: from an admin uploading a training course catalog, through an associate submitting a registration request, to sequential approvals by the Direct Manager and Finance approver.

### 1.3 Key Stakeholders
- **Business Lead:** Mohammed Hmed S. A. Ba Qes (Qesmh@ALJ.COM)
- **IT Lead:** Jilvir Busadre Paeste (paestejb@alj.com)
- **Impacted Streams:** Associates, IT, Finance, Direct Managers
- **Appian Site:** E Approval (eapproval.alj.com)

### 1.4 Success Metrics
- 100% of training requests processed digitally (zero manual approvals)
- Reduction in average approval turnaround time vs. manual process
- Full audit trail for every request from submission to completion
- Accurate, real-time reporting on training request volumes and statuses

---

## 2. User Roles and Personas

### 2.1 ALJHITCL Admin
- Uploads and manages the training course catalog (individual entry and bulk Excel import)
- Manages course details (name, duration, cost, provider, schedule, etc.)
- Has admin-level access to all records and reports

### 2.2 Associate (Requester)
- Any ALJ associate who needs to register for a training course
- Browses the available course catalog
- Submits a course registration request
- Selects the Finance approver manually during submission
- Tracks request status through completion

### 2.3 Direct Manager (Approver - Level 1)
- The associate's direct manager (resolved from organizational hierarchy)
- Reviews and Approves/Rejects the training registration request
- Can perform additional actions (reassign, return to requester, send back for correction, ask for more information, request prior approval/recommend)

### 2.4 Finance Approver (Approver - Level 2)
- Manually selected by the associate at submission time
- Reviews cost and budget implications
- Approves/Rejects the request
- Has the same set of additional actions as Level 1

### 2.5 Additional Approver (Prior Approver)
- An approver at any level can request prior approval/recommendation from another associate before making their decision
- This is an ad-hoc, optional step triggered via "Additional Actions"

---

## 3. Functional Requirements

### 3.1 Course Catalog Management (Admin Module)

#### 3.1.1 Individual Course Entry
- Admin can add a single course via a form with the following fields:
  - Course Name (Text, required)
  - Course Code (Text, unique, required)
  - Course Description (Text/Paragraph)
  - Training Provider (Text, required)
  - Course Category (Dropdown: Technical, Soft Skills, Compliance, Leadership, Other)
  - Duration (Number + Unit: Hours/Days)
  - Cost (Decimal, required — SAR currency)
  - Start Date (Date)
  - End Date (Date)
  - Location (Text — Physical location or "Online")
  - Maximum Capacity (Integer)
  - Status (Active / Inactive)

#### 3.1.2 Bulk Course Upload via Excel
- Admin uploads an Excel (.xlsx) file to import multiple courses at once
- System validates the uploaded file:
  - Required columns present
  - Data types correct
  - No duplicate Course Codes
- On validation failure: display row-level error messages and reject the upload
- On success: insert all valid courses into the catalog
- Provide a downloadable Excel template for the admin

#### 3.1.3 Course Catalog Maintenance
- Admin can Edit, Activate, or Deactivate courses
- Deactivated courses are hidden from the associate's course selection but retained for historical records

---

### 3.2 Course Registration Request (Requester Module)

#### 3.2.1 Registration Form
The associate submits a registration request with the following fields:

| Field | Type | Notes |
|-------|------|-------|
| Request For | Dropdown: Self / Other | If "Other," show a user picker for the beneficiary |
| Request Title | Text (auto-generated) | Format: "Course Registration - [Course Name] - [Associate Name]" |
| Course Selection | Dropdown/Search from active catalog | Displays course name, provider, dates, cost |
| Justification / Context | Paragraph Text (required) | Why this training is needed |
| Memorandum / Supporting Document | File Upload (multiple) | Attach any relevant documents (e.g., course brochure) |
| Direct Manager | Auto-populated | Resolved from org hierarchy; read-only |
| Finance Approver | User Picker (required) | Associate manually selects the Finance approver |
| Selected Template | Auto-set to "ALJM" or relevant SBU template | Based on the requester's department/SBU |
| Decision Required From Department | Auto-set to "Finance" | Indicates Finance is a required approver |

#### 3.2.2 Request Submission
- On submit, the system creates a request record with status "Pending Approval"
- A unique Request ID is auto-generated (format: `CR-YYYYMMDD-NNNN`)
- The request enters the approval workflow starting with the Direct Manager

---

### 3.3 Approval Workflow

#### 3.3.1 Workflow Stages (Progress Tracker)
The request flows through three visual stages displayed as a progress tracker at the top of each task form:

```
[Request Initiation] → [Approval] → [Completed]
```

#### 3.3.2 Approval Level 1 — Direct Manager
- Task is assigned to the associate's Direct Manager
- Manager reviews:
  - Memorandum / attached documents (inline document viewer)
  - Requester Details (who submitted, on behalf of whom, department, date)
  - Request Details (context, justification, course info)
  - Cost/Liability, Benefit Expected, Risk, Scope, Timeline fields
- Manager can:
  - **Approve** — moves to Level 2 (Finance)
  - **Reject** — request is closed as "Rejected"; requester is notified
  - **Additional Actions** (see Section 3.4)
- Comments field (max 2000 characters) available before any action
- **Save** button to save draft without taking action
- **Number of Days** for approval is configurable per approver (default: 1 day)

#### 3.3.3 Approval Level 2 — Finance Approver
- Task is assigned to the Finance approver selected by the requester
- Same review interface and action options as Level 1
- On **Approve**: request moves to "Completed" status
- On **Reject**: request is closed as "Rejected"

#### 3.3.4 Approval Sequencing Logic
- Approvers within the same sequence level use AND/OR logic:
  - **AND**: All approvers at that level must approve before moving to the next level
  - **OR**: Any one approver at that level can approve to advance
- For this application: Level 1 = Direct Manager (single), Level 2 = Finance (single)
- The sequence and operation (AND/OR) should be configurable per request template for future extensibility

---

### 3.4 Additional Actions (Standard Decision-Making Actions)

When an approver clicks **"Additional Actions"**, they see the following options:

| Action | Behavior |
|--------|----------|
| **Ask More Information** | Sends the task back to the requester with a request for clarification. Requester responds, and the task returns to the same approver. |
| **Re Assign** | Approver reassigns the task to a different associate. The new assignee receives the approval task. |
| **Return to Requester** | Sends the request back to the requester for revision. Requester can edit and resubmit. |
| **Send Back for Correction** | Similar to Return to Requester but indicates specific corrections needed. Approver must provide comments explaining the corrections. |
| **Request for Prior Approval / Recommend** | Approver requests a recommendation or prior approval from another associate before making their own decision. This creates a sub-task for the selected associate. Their response is visible in the "Additional Approver Details" section. |

All additional actions require a **Comments** field (max 2000 characters) and a **Submit** button. A **Go Back** button returns to the main approval form without submitting. A **Save** button saves the current state.

---

### 3.5 Delegation and Suspension Handling

#### 3.5.1 Reassign (Header Action)
- A **Reassign** button is available at the top of the approval form
- Allows the current task holder to reassign the task to another user
- System logs: "Delegated to → [New Assignee]. The Task has been assigned to both delegator and delegatee"

#### 3.5.2 Delegation Rules
- Approvers can configure delegation rules (e.g., when on leave, auto-delegate to a specific person)
- Delegation is managed via the common application configuration (Appian admin groups)

#### 3.5.3 Suspension Handling
- If an approver's account is suspended or deactivated, the system should auto-escalate the task based on configured rules (e.g., escalate to the approver's manager)

---

### 3.6 Notifications and Reminders

| Event | Recipient | Channel |
|-------|-----------|---------|
| Request submitted | Direct Manager (Level 1) | Email + Appian notification |
| Level 1 approved | Finance Approver (Level 2) | Email + Appian notification |
| Request approved (final) | Requester | Email + Appian notification |
| Request rejected (any level) | Requester | Email + Appian notification |
| Additional action taken | Relevant party (requester or new assignee) | Email + Appian notification |
| Reminder: task pending > N days | Current approver | Email |
| Delegation / Reassignment | Both delegator and delegatee | Email + Appian notification |

- Reminder frequency and thresholds are configurable by the admin
- Warning: "No of Days to approve is exceeding the Timeline to implement decision. Kindly review and change accordingly" — displayed on the approval form when total approval days exceed the target timeline

---

### 3.7 Request Record and History

#### 3.7.1 Requester Details Section
Displayed on every approval task form:

| Field | Source |
|-------|--------|
| Request For | Self / Other |
| Decision Initiated On | Timestamp of submission |
| Decision Requested By | Submitting associate's name |
| Request Title | Auto-generated title |
| Decision Requested For | Beneficiary associate's name |
| Request Type | Dropdown (mapped to course category or "Others") |
| Decision Required From Department | "Finance" |
| Other Request Type | Free text if Request Type = "Others" |
| Selected Template | SBU template (e.g., ALJM) |

#### 3.7.2 Request Details Section
| Field | Type |
|-------|------|
| Context | Paragraph (justification) |
| Risk | Text (optional) |
| Alternatives | Text (optional) |
| Pros | Text (optional) |
| Cons | Text (optional) |
| Does the request have financial impact? | Yes/No |
| Decision Requested | Text |
| Benefit Expected | Text (with info tooltip) |
| Cost/Liability Expected | Text (with info tooltip) |
| Scope | Text (with info tooltip) |
| Timeline to Implement Decision | Date |

#### 3.7.3 Approver Details Table
Displayed on the approval form showing the approval chain:

| Column | Description |
|--------|-------------|
| Associate Name | Approver's full name |
| Sequence | Approval level (1, 2, 3, ...) |
| Operation | AND / OR radio buttons |
| Action Type | Dropdown: Approve/Reject |
| Number of Days | Days allocated for approval |
| Decision | Status icon (green check = approved, clock = pending) |
| Remove | X button to remove an approver (admin only) |

- "Add Approvers" link at the bottom for dynamic approver addition

#### 3.7.4 Additional Approver Details Table
Shows prior approval/recommendation requests:

| Column | Description |
|--------|-------------|
| Associate Name | Prior approver's name and employee ID |
| Sequence | Sequence number |
| Action Type | "Prior Approver" |
| Number of Days | Days allocated |
| Decision | Status icon |

#### 3.7.5 Memo Documents Section
| Column | Description |
|--------|-------------|
| Document | Document name/link |
| Memo Document Version | Version number |
| Uploaded By | Associate name and ID |
| Uploaded On | Timestamp |

#### 3.7.6 Supporting Documents Section
| Column | Description |
|--------|-------------|
| Document | Document name/link (with preview icon) |
| Name | File name |
| Description | User-entered description |
| Classification | Dropdown (Invoice, PO, Estimation, Others) |
| Uploaded By | Associate name and ID |
| Uploaded On | Timestamp |
| Actions | View, Version history, Download icons |

- "Add Document" link for uploading additional supporting documents

#### 3.7.7 Request History (Audit Trail)
A chronological log of all actions taken on the request:

| Column | Description |
|--------|-------------|
| Action | Description of action (e.g., "The request has been approved and sent to next level for further approval(s)") |
| Actioned By | Person or "System" |
| Actioned On | Timestamp |
| Comments | Any comments entered during the action |

- Sortable by "Actioned On" (descending by default)
- Paginated (10 per page with "X of Y" counter)

#### 3.7.8 Comments Section
- A general comments section at the bottom of the form
- Supports threaded discussion between requester and approvers

---

### 3.8 Records and Summary View

#### 3.8.1 Record Type: Course Registration Request
- Summary dashboard showing all requests with filters:
  - Status (Pending, Approved, Rejected, Returned, In Progress)
  - Date range
  - Department / SBU
  - Course name
  - Requester name
- Each record links to a detailed summary view

#### 3.8.2 Record Type: Training Course Catalog
- Summary view of all courses with filters for category, status, provider, date range

---

### 3.9 Reports

#### 3.9.1 Raw Data Report
- Exportable tabular report with all request data
- Columns: Request ID, Request Title, Requester, Course Name, Course Cost, Submission Date, Current Status, Level 1 Approver, Level 1 Decision, Level 1 Date, Level 2 Approver, Level 2 Decision, Level 2 Date, Total Days to Complete
- Filterable and sortable
- Export to Excel

#### 3.9.2 Summary Dashboard (Optional Enhancement)
- Total requests by status (pie/bar chart)
- Average approval time by level
- Requests by department/SBU
- Requests by course category

---

## 4. Appian Implementation Specification

### 4.1 Appian Site Configuration
- **Site:** E Approval (eapproval.alj.com)
- **Application Name:** ALJHITCL Course Registration
- **Application Prefix:** `ALJHITCL_` (used for all objects)
- Configure application under the existing E Approval site's security model
- Add relevant groups to the application

### 4.2 Data Model — Custom Data Types (CDTs)

#### 4.2.1 `ALJHITCL_TrainingCourse`
```
id                  : Number (PK, auto-generated)
courseCode          : Text (unique, required)
courseName          : Text (required)
courseDescription    : Text
trainingProvider    : Text (required)
courseCategory      : Text (Technical | Soft Skills | Compliance | Leadership | Other)
durationValue       : Number
durationUnit        : Text (Hours | Days)
costSAR             : Decimal (required)
startDate           : Date
endDate             : Date
location            : Text
maxCapacity         : Integer
status              : Text (Active | Inactive)
createdBy           : User
createdOn           : DateTime
modifiedBy          : User
modifiedOn          : DateTime
```

#### 4.2.2 `ALJHITCL_RegistrationRequest`
```
id                  : Number (PK, auto-generated)
requestId           : Text (unique, auto-generated: CR-YYYYMMDD-NNNN)
requestTitle        : Text
requestFor          : Text (Self | Other)
requestedBy         : User (submitting associate)
requestedFor        : User (beneficiary — same as requestedBy if Self)
courseId             : Number (FK → ALJHITCL_TrainingCourse.id)
justification       : Text (paragraph)
riskDescription     : Text
alternatives        : Text
pros                : Text
cons                : Text
hasFinancialImpact  : Boolean
decisionRequested   : Text
benefitExpected     : Text
costLiabilityExpected : Text
scope               : Text
timelineToImplement : Date
selectedTemplate    : Text (SBU template code)
departmentRequired  : Text (default: "Finance")
requestType         : Text
otherRequestType    : Text
status              : Text (Draft | Pending Approval | Approved | Rejected | Returned | Cancelled)
currentApprovalLevel: Integer
directManager       : User (auto-resolved)
financeApprover     : User (manually selected)
submittedOn         : DateTime
completedOn         : DateTime
createdBy           : User
createdOn           : DateTime
modifiedBy          : User
modifiedOn          : DateTime
```

#### 4.2.3 `ALJHITCL_ApproverDetail`
```
id                  : Number (PK)
requestId           : Number (FK → ALJHITCL_RegistrationRequest.id)
approverUser        : User
sequenceLevel       : Integer (1 = Manager, 2 = Finance)
operation           : Text (AND | OR)
actionType          : Text (Approve/Reject)
numberOfDays        : Integer (default: 1)
decision            : Text (Pending | Approved | Rejected | null)
decisionDate        : DateTime
comments            : Text
isPriorApprover     : Boolean (default: false)
parentApproverId    : Number (FK → self, for prior approvers)
```

#### 4.2.4 `ALJHITCL_RequestDocument`
```
id                  : Number (PK)
requestId           : Number (FK → ALJHITCL_RegistrationRequest.id)
documentType        : Text (Memo | Supporting)
documentName        : Text
description         : Text
classification      : Text (Invoice | PO | Estimation | Others)
appianDocumentId    : Document
version             : Integer
uploadedBy          : User
uploadedOn          : DateTime
```

#### 4.2.5 `ALJHITCL_RequestHistory`
```
id                  : Number (PK)
requestId           : Number (FK → ALJHITCL_RegistrationRequest.id)
action              : Text (description of action taken)
actionedBy          : User (or "System")
actionedOn          : DateTime
comments            : Text
```

### 4.3 Database Tables
Create corresponding database tables for each CDT with the prefix `ALJHITCL_`:
1. `ALJHITCL_TrainingCourse`
2. `ALJHITCL_RegistrationRequest`
3. `ALJHITCL_ApproverDetail`
4. `ALJHITCL_RequestDocument`
5. `ALJHITCL_RequestHistory`

Run DDL scripts to create tables with appropriate indexes:
- Unique index on `ALJHITCL_TrainingCourse.courseCode`
- Unique index on `ALJHITCL_RegistrationRequest.requestId`
- Foreign key indexes on all FK columns
- Index on `ALJHITCL_RegistrationRequest.status`

### 4.4 Process Models

#### 4.4.1 `ALJHITCL_CourseRegistrationWorkflow` (Main Process)
```
START (Request Submitted)
  │
  ├─ Write to DB: Create RegistrationRequest record
  ├─ Write to DB: Create ApproverDetail records (Level 1 + Level 2)
  ├─ Write to DB: Log RequestHistory ("Request submitted")
  ├─ Send Notification: Email + Appian to Direct Manager
  │
  ├─ APPROVAL LEVEL 1: Assign task to Direct Manager
  │   ├─ [Approve] → Log history → Notify Finance → Go to Level 2
  │   ├─ [Reject] → Log history → Update status "Rejected" → Notify Requester → END
  │   ├─ [Additional Action] → Route to sub-process (see 4.4.2)
  │   └─ [Save] → Save form state, keep task assigned
  │
  ├─ APPROVAL LEVEL 2: Assign task to Finance Approver
  │   ├─ [Approve] → Log history → Update status "Approved" → Notify Requester → END
  │   ├─ [Reject] → Log history → Update status "Rejected" → Notify Requester → END
  │   ├─ [Additional Action] → Route to sub-process (see 4.4.2)
  │   └─ [Save] → Save form state, keep task assigned
  │
  └─ TIMER: Reminder emails if task pending > configured days
```

#### 4.4.2 `ALJHITCL_AdditionalActionsSubProcess`
```
INPUT: requestId, action, currentApprover, comments, targetUser (if applicable)

SWITCH on action:
  ├─ "Ask More Information"
  │   → Assign task to Requester (info request form)
  │   → On response: return task to original Approver
  │
  ├─ "Re Assign"
  │   → Update ApproverDetail with new user
  │   → Assign task to new Approver
  │   → Log: "Delegated to → [New]. Task assigned to both delegator and delegatee"
  │
  ├─ "Return to Requester"
  │   → Assign edit task to Requester
  │   → On resubmit: restart approval from Level 1
  │
  ├─ "Send Back for Correction"
  │   → Assign correction task to Requester (with approver's comments)
  │   → On resubmit: return to same Approver
  │
  └─ "Request for Prior Approval/Recommend"
      → Create AdditionalApproverDetail record
      → Assign recommendation task to selected Prior Approver
      → On response: return to original Approver with recommendation visible
```

#### 4.4.3 `ALJHITCL_BulkCourseUpload` (Admin Process)
```
START (Admin uploads Excel)
  │
  ├─ Parse Excel file using Appian document parsing
  ├─ Validate each row
  │   ├─ [All valid] → Bulk insert to TrainingCourse table → Success message
  │   └─ [Errors found] → Return error report with row-level details
  │
  └─ Log upload action in admin audit trail
```

### 4.5 SAIL Interfaces

#### 4.5.1 Screens Inventory

| Screen | Complexity | Description |
|--------|-----------|-------------|
| Course Registration Form | Medium | Multi-section form with course selection, file upload, approver selection, justification fields |
| Approval Task Form | Medium | Mirrors the Decision Making App layout: progress tracker, memorandum viewer, requester details, request details, approver details table, documents, history, action buttons |
| Additional Actions Form | Simple | Radio button list of actions, comments field, submit/go back/save buttons |
| Admin: Add/Edit Course | Simple | Form for individual course CRUD |
| Admin: Bulk Upload | Simple | File upload with validation results display |
| Record Summary View | Simple | Record detail page with all request information |

#### 4.5.2 Approval Task Form Layout (SAIL)
This must closely mirror the existing Decision Making Application UI:

```
┌─────────────────────────────────────────────────────┐
│ [REASSIGN button - top left]                        │
│                                                     │
│ Review | Course Registration | Approval | CR-XXXX   │
│ "Kindly review the form and provide necessary action│
│                                                     │
│ [Play User Guide ▶]                                │
│                                                     │
│ ○ Request Initiation ─── ▼ Approval ─── ○ Completed│
│                                                     │
│ ▼ Memorandum                                        │
│ ┌─────────────────────────────────────┐             │
│ │ [Inline Document Viewer]            │             │
│ └─────────────────────────────────────┘             │
│ "Click on link(s) to download the document(s)"      │
│                                                     │
│ ▼ Requester Details                                 │
│   Request For: Self    Decision Initiated On: DATE  │
│   Decision Requested By: [Name]  Request Title: ... │
│   ... (all fields from 3.7.1)                       │
│                                                     │
│ ▼ Request Details                                   │
│   Context: ...         Risk: ...                    │
│   ... (all fields from 3.7.2)                       │
│                                                     │
│ ▼ Approver Details                                  │
│   [Table with sequence, operation, action type...]  │
│   [Add Approvers link]                              │
│   ⚠ Warning if days exceed timeline                │
│                                                     │
│ ▼ Additional Approver Details                       │
│   [Table with prior approvers and their decisions]  │
│                                                     │
│ ▼ Memo Documents                                    │
│   [Table with document links]                       │
│                                                     │
│ ▼ Supporting Documents                              │
│   [Table with docs, classification, actions]        │
│   [Add Document link]                               │
│                                                     │
│ ▼ Request History                                   │
│   [Sortable table with pagination: 1-10 of N]      │
│                                                     │
│ ▼ Additional Actions (collapsed by default)         │
│                                                     │
│ Comments: [___________________________________]     │
│ "0/2000 characters has been entered"                │
│                                                     │
│ [SAVE]              [REJECT] [APPROVE] [ADDITIONAL] │
└─────────────────────────────────────────────────────┘
```

#### 4.5.3 Additional Actions Form Layout
```
┌─────────────────────────────────────────────────────┐
│ Select an Action                                    │
│   ○ Ask More Information                            │
│   ○ Re Assign                                       │
│   ○ Return to Requester                             │
│   ○ Send Back for Correction                        │
│   ○ Request for Prior Approval/Recommend            │
│                                                     │
│ Comments: [___________________________________]     │
│ "0/2000 characters has been entered"                │
│                                                     │
│ [GO BACK] [SAVE]                         [SUBMIT]  │
└─────────────────────────────────────────────────────┘
```

### 4.6 Expression Rules

| Rule Name | Purpose |
|-----------|---------|
| `ALJHITCL_getDirectManager` | Resolves the direct manager for a given user from org hierarchy |
| `ALJHITCL_generateRequestId` | Generates unique request ID in format CR-YYYYMMDD-NNNN |
| `ALJHITCL_getActiveCourses` | Returns list of active courses for the course selector dropdown |
| `ALJHITCL_getRequestHistory` | Queries request history sorted by actioned date descending |
| `ALJHITCL_getApproverDetails` | Retrieves approver chain for a given request |
| `ALJHITCL_getAdditionalApprovers` | Retrieves prior/additional approvers for a request |
| `ALJHITCL_validateExcelUpload` | Validates Excel file structure and data for bulk course upload |
| `ALJHITCL_calculateApprovalDays` | Calculates total approval days and compares to timeline |
| `ALJHITCL_getRequestsByStatus` | Filters requests by status for records/reports |

### 4.7 Security — Groups

| Group Name | Purpose | Members |
|------------|---------|---------|
| `ALJHITCL_Admins` | Full application admin access, course catalog management | ALJHITCL Admin staff |
| `ALJHITCL_Users` | Submit registration requests, view own requests | All ALJ Associates |
| `ALJHITCL_Approvers` | Approve/reject tasks, additional actions | Managers and Finance staff |
| `ALJHITCL_Viewers` | Read-only access to reports and records | HR, Leadership |

Configure on the E Approval site under security settings, inheriting from existing site-level security where appropriate.

### 4.8 Constants and Configuration

| Constant | Value | Description |
|----------|-------|-------------|
| `ALJHITCL_REMINDER_DAYS` | 1 | Days before sending approval reminder email |
| `ALJHITCL_MAX_COMMENT_LENGTH` | 2000 | Maximum characters for comments |
| `ALJHITCL_DEFAULT_APPROVAL_DAYS` | 1 | Default number of days per approver |
| `ALJHITCL_REQUEST_ID_PREFIX` | "CR" | Prefix for auto-generated request IDs |
| `ALJHITCL_SITE_URL` | "eapproval.alj.com" | Base URL for email links |

---

## 5. Non-Functional Requirements

### 5.1 Performance
- Course catalog should support up to 1,000 active courses
- Bulk upload should handle Excel files up to 500 rows within 30 seconds
- Approval task forms should load within 3 seconds

### 5.2 Availability
- Application follows the existing E Approval site's availability SLA
- Process model timers must fire reliably for reminders and escalations

### 5.3 Audit and Compliance
- Every action on a request is logged in the Request History table with timestamp, actor, and comments
- Document versions are tracked with upload history
- No data deletion — deactivation/soft-delete only

### 5.4 Localization
- Primary language: English
- Currency: SAR (Saudi Riyal)
- Date format: DD MMM YYYY (e.g., 01 Mar 2026)
- Time format: 12-hour with AM/PM

### 5.5 User Guide
- A "Play User Guide" video/walkthrough button should be available on the approval form (consistent with existing Decision Making App)

---

## 6. Development Phases and Effort Estimate

| Phase | Tasks | Days |
|-------|-------|------|
| 1. Setup | Application setup, DB scripts (4-5 tables), site configuration, security groups | 1 |
| 2. Course Management | Add/edit course form, bulk Excel upload with validation | 3 |
| 3. Registration Form | Registration form (medium complexity), approval form, 2 simple screens | 2 |
| 4. Workflow | Process model for registration, 2-level approval workflow | 3 |
| 5. Additional Actions | Delegation, suspension handling, reassign, reminder emails, notifications, common config | 4 |
| 6. Records | Record types with summary screens and record tables | 2 |
| 7. Reports | Raw data report with filters and Excel export | 2 |
| 8. Testing | Unit testing (2 days) + SIT testing (7 days) | 9 |
| 9. Code Review | Peer review and standards compliance | 1 |
| 10. Demo & UAT | Demo (1 day) + UAT with business users (5 days) | 6 |
| 11. Deployment | Pre/post deployment activities | 2 |
| 12. Documentation | Technical and user documentation | 2 |
| **Total** | | **37 days** |

---

## 7. Acceptance Criteria

1. Admin can add individual courses and bulk upload via Excel with validation errors displayed per row
2. Associate can browse active courses, fill out the registration form, select a Finance approver, attach documents, and submit
3. Direct Manager receives a task notification, can review all details inline, and can Approve, Reject, or take Additional Actions
4. Finance Approver receives a task after Level 1 approval with the same capabilities
5. All 5 additional actions (Ask More Info, Reassign, Return, Send Back, Prior Approval) function correctly
6. Reassign/delegation creates log entries visible in Request History
7. Reminder emails fire when approvals exceed configured days
8. Request History shows a complete audit trail of all actions with timestamps
9. Records view shows all requests with filtering by status, date, department, and course
10. Raw data report is exportable to Excel with all required columns
11. All UI layouts match the existing Decision Making Application patterns (progress tracker, collapsible sections, approver tables, document tables, action buttons)
12. Security groups restrict access appropriately (admins manage courses, users submit requests, approvers act on tasks)

---

## 8. Dependencies and Assumptions

### Dependencies
- Access to ALJ organizational hierarchy data for Direct Manager resolution
- Existing E Approval Appian site infrastructure and security model
- Appian environment with document management capabilities
- Email server configuration for notifications

### Assumptions
- The associate knows who their Finance approver is and can select them manually
- The Direct Manager is resolvable from a standard org hierarchy data source already available in Appian
- The existing Decision Making Application's standard actions (Additional Actions) pattern can be reused or adapted
- The application will be deployed to the same Appian environment as the E Approval site
- No integration with external LMS (Learning Management System) is required for this phase

---

## 9. Future Enhancements (Out of Scope for V1)

- Integration with external LMS for automatic enrollment upon final approval
- Budget tracking and cost center validation during Finance approval
- Automated Direct Manager resolution from HR system API
- Dashboard with charts and analytics
- Mobile-optimized interface
- Multi-language support (Arabic)
- Course waitlist management when capacity is reached
- Batch approval for managers with multiple pending requests

---

*Document generated from CR-3269 and existing Decision Making Application reference.*
*For use with Claude Code to build the Appian application.*
