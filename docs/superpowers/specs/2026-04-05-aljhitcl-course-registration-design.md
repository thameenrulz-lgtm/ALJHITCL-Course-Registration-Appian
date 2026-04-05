# ALJHITCL Course Registration Application - Design Specification

**CR-3269 | Version 1.0 | 05 April 2026**
**Platform:** Appian 25.4 | **Database:** MariaDB | **Site:** E Approval (eapproval.alj.com)

---

## 1. Architecture Overview

### 1.1 Design Approach: Records-First with Data Sync

This application follows Appian 25.4 **records-first architecture**. All data access flows through Record Types with Data Sync enabled, replacing the legacy CDT-centric approach.

**Key principles:**
- Record Types are the single source of truth for data, views, actions, and security
- `a!queryRecordType` used everywhere (no legacy `a!queryEntity`)
- Record Actions for simple CRUD (no unnecessary process models)
- Record relationships for cross-entity data traversal (no manual joins)
- Record-Level Security for data isolation per user role
- All objects prefixed with `ALJHITCL_`

### 1.2 Application Object Inventory

| Object Type | Count | Details |
|-------------|-------|---------|
| Database Tables | 5 | MariaDB with FK indexes |
| Record Types | 5 | All with Data Sync enabled |
| Process Models | 5 | Main workflow + subprocesses |
| SAIL Interfaces | 6 | Forms, approval, admin, dashboard |
| Expression Rules | 14 | Queries, validation, utilities |
| Security Groups | 4 | Admin, Users, Approvers, Viewers |
| Constants | 10 | Configuration values |

### 1.3 High-Level Flow

```
Associate submits Registration Form (IF1)
  → Record Action creates RegistrationRequest record
  → Triggers PM1: CourseRegistrationWorkflow
    → Level 1: Direct Manager reviews via Approval Form (IF2)
      → Approve → Level 2: Finance Approver reviews via IF2
        → Approve → Status = Approved → Notify Requester → END
        → Reject → Status = Rejected → Notify Requester → END
        → Additional Action → PM2 subprocess → returns to approver
      → Reject → Status = Rejected → Notify Requester → END
      → Additional Action → PM2 subprocess → returns to approver
    → Termination (via PM5) → Status = Cancelled → END
```

---

## 2. Data Model — Record Types & Database Schema

### 2.1 Entity Relationship Diagram

```
ALJHITCL_TrainingCourse (1) ──── (N) ALJHITCL_RegistrationRequest
                                        │
                                        ├── (1) ──── (N) ALJHITCL_ApproverDetail
                                        │                    │
                                        │                    └── (self-ref) parentApproverId
                                        ├── (1) ──── (N) ALJHITCL_RequestDocument
                                        └── (1) ──── (N) ALJHITCL_RequestHistory
```

### 2.2 RT1: ALJHITCL_TrainingCourse

**Purpose:** Stores the training course catalog managed by ALJHITCL admins.

| Field | Type | Constraints | Notes |
|-------|------|-------------|-------|
| id | Number (PK) | Auto-increment | Primary key |
| courseCode | Text(50) | Unique, required | e.g., "TRN-001" |
| courseName | Text(255) | Required | |
| courseDescription | Text | | Paragraph |
| trainingProvider | Text(255) | Required | |
| courseCategory | Text(50) | Required | Technical / Soft Skills / Compliance / Leadership / Other |
| durationValue | Number (Integer) | | Numeric part of duration |
| durationUnit | Text(10) | | Hours / Days |
| costSAR | Number (Decimal 12,2) | Required, > 0 | Saudi Riyal |
| startDate | Date | | |
| endDate | Date | >= startDate | |
| location | Text(255) | | Physical location or "Online" |
| maxCapacity | Number (Integer) | | |
| status | Text(20) | Required, default "Active" | Active / Inactive |
| createdBy | Text(255) | | Username |
| createdOn | Date and Time | Auto | |
| modifiedBy | Text(255) | | Username |
| modifiedOn | Date and Time | Auto-update | |

**Data Sync:** Enabled
**Record Actions:** Add Course (IF4), Edit Course (IF4), Bulk Upload (PM3)
**Record-Level Security:**
- ALJHITCL_Admins: All records
- ALJHITCL_Users: Records where status = "Active" only
- ALJHITCL_Viewers: All records (read-only)

### 2.3 RT2: ALJHITCL_RegistrationRequest

**Purpose:** Stores each course registration request submitted by an associate.

| Field | Type | Constraints | Notes |
|-------|------|-------------|-------|
| id | Number (PK) | Auto-increment | Primary key |
| requestId | Text(20) | Unique, auto-generated | Format: CR-YYYYMMDD-NNNN |
| requestTitle | Text(500) | Auto-generated | "Course Registration - [Course] - [Associate]" |
| requestFor | Text(10) | Required, default "Self" | Self / Other |
| requestedBy | Text(255) | Required | Submitting associate username |
| requestedForUser | Text(255) | Required | Beneficiary username |
| courseId | Number (FK) | Required | → ALJHITCL_TrainingCourse.id |
| justification | Text | Required | Paragraph |
| riskDescription | Text | | |
| alternatives | Text | | |
| pros | Text | | |
| cons | Text | | |
| hasFinancialImpact | Boolean | Default false | |
| decisionRequested | Text | | |
| benefitExpected | Text | | |
| costLiabilityExpected | Text | | |
| scope | Text | | |
| timelineToImplement | Date | | |
| selectedTemplate | Text(50) | | SBU template code (e.g., "ALJM") |
| departmentRequired | Text(50) | Default "Finance" | |
| requestType | Text(50) | | Technical / Soft Skills / etc. |
| otherRequestType | Text(255) | | If requestType = "Others" |
| status | Text(30) | Required, default "Draft" | Draft / Pending Approval / Approved / Rejected / Returned / Cancelled |
| currentApprovalLevel | Number (Integer) | Default 1 | |
| directManager | Text(255) | | Auto-resolved from org hierarchy |
| financeApprover | Text(255) | | Manually selected by associate |
| submittedOn | Date and Time | | |
| completedOn | Date and Time | | |
| createdBy | Text(255) | | |
| createdOn | Date and Time | Auto | |
| modifiedBy | Text(255) | | |
| modifiedOn | Date and Time | Auto-update | |

**Relationships:**
- `course` → ALJHITCL_TrainingCourse (Many-to-One via courseId)
- `approverDetails` → ALJHITCL_ApproverDetail (One-to-Many via requestId)
- `documents` → ALJHITCL_RequestDocument (One-to-Many via requestId)
- `history` → ALJHITCL_RequestHistory (One-to-Many via requestId)

**Data Sync:** Enabled
**Record Actions:**
- Submit Registration (process-backed → PM1)
- Terminate Request (process-backed → PM5) — Related Action, visible only to requestedBy when status IN ("Pending Approval", "Returned")

**Record-Level Security:**
- ALJHITCL_Users: `requestedBy = loggedInUser()` (own records only)
- ALJHITCL_Approvers: records where loggedInUser() appears in ApproverDetail.approverUser
- ALJHITCL_Admins: All records
- ALJHITCL_Viewers: All records (read-only)

### 2.4 RT3: ALJHITCL_ApproverDetail

**Purpose:** Tracks each approver in the approval chain for a request, including prior/additional approvers.

| Field | Type | Constraints | Notes |
|-------|------|-------------|-------|
| id | Number (PK) | Auto-increment | |
| requestId | Number (FK) | Required | → ALJHITCL_RegistrationRequest.id |
| approverUser | Text(255) | Required | Username |
| sequenceLevel | Number (Integer) | Required | 1 = Manager, 2 = Finance |
| operation | Text(5) | Default "AND" | AND / OR |
| actionType | Text(20) | | Approve / Reject |
| numberOfDays | Number (Integer) | Default 1 | Days allocated for approval |
| decision | Text(20) | | Pending / Approved / Rejected / null |
| decisionDate | Date and Time | | |
| comments | Text | | |
| isPriorApprover | Boolean | Default false | true for prior approval/recommend |
| parentApproverId | Number (FK) | | Self-ref → ALJHITCL_ApproverDetail.id |

**Data Sync:** Enabled
**Relationship:** `request` → ALJHITCL_RegistrationRequest (Many-to-One)

### 2.5 RT4: ALJHITCL_RequestDocument

**Purpose:** Stores document metadata for memo and supporting documents attached to requests.

| Field | Type | Constraints | Notes |
|-------|------|-------------|-------|
| id | Number (PK) | Auto-increment | |
| requestId | Number (FK) | Required | → ALJHITCL_RegistrationRequest.id |
| documentType | Text(20) | Required | Memo / Supporting |
| documentName | Text(255) | | |
| description | Text | | |
| classification | Text(50) | | Invoice / PO / Estimation / Others |
| appianDocumentId | Number | | Appian Document reference |
| version | Number (Integer) | Default 1 | |
| uploadedBy | Text(255) | | Username |
| uploadedOn | Date and Time | Auto | |

**Data Sync:** Enabled

### 2.6 RT5: ALJHITCL_RequestHistory

**Purpose:** Audit trail logging every action taken on a request.

| Field | Type | Constraints | Notes |
|-------|------|-------------|-------|
| id | Number (PK) | Auto-increment | |
| requestId | Number (FK) | Required | → ALJHITCL_RegistrationRequest.id |
| action | Text | Required | Description of action taken |
| actionedBy | Text(255) | Required | Username or "System" |
| actionedOn | Date and Time | Auto | |
| comments | Text | | |

**Data Sync:** Enabled

---

## 3. DDL Scripts (MariaDB)

```sql
-- ============================================================
-- ALJHITCL Course Registration - Database Schema
-- Target: MariaDB (Appian 25.4)
-- ============================================================

CREATE TABLE ALJHITCL_TrainingCourse (
  id                  INT AUTO_INCREMENT PRIMARY KEY,
  courseCode          VARCHAR(50)   NOT NULL,
  courseName         VARCHAR(255)  NOT NULL,
  courseDescription   TEXT,
  trainingProvider   VARCHAR(255)  NOT NULL,
  courseCategory      VARCHAR(50)   NOT NULL,
  durationValue       INT,
  durationUnit        VARCHAR(10),
  costSAR             DECIMAL(12,2) NOT NULL,
  startDate           DATE,
  endDate             DATE,
  location            VARCHAR(255),
  maxCapacity         INT,
  status              VARCHAR(20)   NOT NULL DEFAULT 'Active',
  createdBy           VARCHAR(255),
  createdOn           DATETIME      DEFAULT CURRENT_TIMESTAMP,
  modifiedBy          VARCHAR(255),
  modifiedOn          DATETIME      DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT uq_course_code UNIQUE (courseCode),
  INDEX idx_course_status (status),
  INDEX idx_course_category (courseCategory)
);

CREATE TABLE ALJHITCL_RegistrationRequest (
  id                    INT AUTO_INCREMENT PRIMARY KEY,
  requestId             VARCHAR(20)   NOT NULL,
  requestTitle          VARCHAR(500),
  requestFor            VARCHAR(10)   NOT NULL DEFAULT 'Self',
  requestedBy           VARCHAR(255)  NOT NULL,
  requestedForUser      VARCHAR(255)  NOT NULL,
  courseId               INT           NOT NULL,
  justification         TEXT          NOT NULL,
  riskDescription       TEXT,
  alternatives          TEXT,
  pros                  TEXT,
  cons                  TEXT,
  hasFinancialImpact    TINYINT(1)    DEFAULT 0,
  decisionRequested     TEXT,
  benefitExpected       TEXT,
  costLiabilityExpected TEXT,
  scope                 TEXT,
  timelineToImplement   DATE,
  selectedTemplate      VARCHAR(50),
  departmentRequired    VARCHAR(50)   DEFAULT 'Finance',
  requestType           VARCHAR(50),
  otherRequestType      VARCHAR(255),
  status                VARCHAR(30)   NOT NULL DEFAULT 'Draft',
  currentApprovalLevel  INT           DEFAULT 1,
  directManager         VARCHAR(255),
  financeApprover       VARCHAR(255),
  submittedOn           DATETIME,
  completedOn           DATETIME,
  createdBy             VARCHAR(255),
  createdOn             DATETIME      DEFAULT CURRENT_TIMESTAMP,
  modifiedBy            VARCHAR(255),
  modifiedOn            DATETIME      DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT uq_request_id UNIQUE (requestId),
  CONSTRAINT fk_request_course FOREIGN KEY (courseId)
    REFERENCES ALJHITCL_TrainingCourse(id),
  INDEX idx_request_status (status),
  INDEX idx_request_by (requestedBy),
  INDEX idx_request_submitted (submittedOn)
);

CREATE TABLE ALJHITCL_ApproverDetail (
  id                  INT AUTO_INCREMENT PRIMARY KEY,
  requestId           INT           NOT NULL,
  approverUser        VARCHAR(255)  NOT NULL,
  sequenceLevel       INT           NOT NULL,
  operation           VARCHAR(5)    DEFAULT 'AND',
  actionType          VARCHAR(20),
  numberOfDays        INT           DEFAULT 1,
  decision            VARCHAR(20),
  decisionDate        DATETIME,
  comments            TEXT,
  isPriorApprover     TINYINT(1)    DEFAULT 0,
  parentApproverId    INT,

  CONSTRAINT fk_approver_request FOREIGN KEY (requestId)
    REFERENCES ALJHITCL_RegistrationRequest(id),
  CONSTRAINT fk_approver_parent FOREIGN KEY (parentApproverId)
    REFERENCES ALJHITCL_ApproverDetail(id),
  INDEX idx_approver_request (requestId),
  INDEX idx_approver_user (approverUser)
);

CREATE TABLE ALJHITCL_RequestDocument (
  id                  INT AUTO_INCREMENT PRIMARY KEY,
  requestId           INT           NOT NULL,
  documentType        VARCHAR(20)   NOT NULL,
  documentName        VARCHAR(255),
  description         TEXT,
  classification      VARCHAR(50),
  appianDocumentId    INT,
  version             INT           DEFAULT 1,
  uploadedBy          VARCHAR(255),
  uploadedOn          DATETIME      DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT fk_doc_request FOREIGN KEY (requestId)
    REFERENCES ALJHITCL_RegistrationRequest(id),
  INDEX idx_doc_request (requestId)
);

CREATE TABLE ALJHITCL_RequestHistory (
  id                  INT AUTO_INCREMENT PRIMARY KEY,
  requestId           INT           NOT NULL,
  action              TEXT          NOT NULL,
  actionedBy          VARCHAR(255)  NOT NULL,
  actionedOn          DATETIME      DEFAULT CURRENT_TIMESTAMP,
  comments            TEXT,

  CONSTRAINT fk_history_request FOREIGN KEY (requestId)
    REFERENCES ALJHITCL_RegistrationRequest(id),
  INDEX idx_history_request (requestId),
  INDEX idx_history_date (actionedOn)
);
```

---

## 4. Process Models

### 4.1 PM1: ALJHITCL_CourseRegistrationWorkflow (Main Process)

**Trigger:** Process-backed Record Action on ALJHITCL_RegistrationRequest submit.

#### Process Variables

| Variable | Type | Direction | Purpose |
|----------|------|-----------|---------|
| pv!requestId | Number | Input | RegistrationRequest.id |
| pv!request | Map | Internal | Full request record (queried at start) |
| pv!currentLevel | Number | Internal | Current approval level (1 or 2) |
| pv!approverUser | Text | Internal | Current approver username |
| pv!approverDecision | Text | Internal | Approve / Reject / AdditionalAction / Save |
| pv!approverComments | Text | Internal | Comments from approver |
| pv!additionalAction | Text | Internal | Selected additional action |
| pv!targetUser | Text | Internal | Target for reassign / prior approval |
| pv!isTerminated | Boolean | Internal | Termination flag (default false) |

#### Flow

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
  │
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
  │   │   cons!ALJHITCL_REMINDER_DAYS days (PM4 logic)
  │   │
  │   │ Task Inputs: ri!requestId = pv!requestId,
  │   │              ri!approverUser = pv!approverUser,
  │   │              ri!currentLevel = pv!currentLevel
  │   │ Task Outputs: pv!approverDecision, pv!approverComments,
  │   │               pv!additionalAction, pv!targetUser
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
  │   │   │   → decision: "Approved"
  │   │   │   → decisionDate: now()
  │   │   │   → comments: pv!approverComments
  │   │   │
  │   │   ├─ [Write Records] "Log History: Approved at Level N"
  │   │   │   → action: "The request has been approved by [approverUser]
  │   │   │             and sent to next level for further approval(s)"
  │   │   │             OR "The request has been approved (Final)"
  │   │   │
  │   │   ├─ [Sync Records]
  │   │   │
  │   │   ├─ [XOR Gateway] "More Levels? (currentLevel < 2)"
  │   │   │   │
  │   │   │   ├─ [YES: currentLevel < 2]
  │   │   │   │   ├─ [Script Task] "Advance to Next Level"
  │   │   │   │   │   → pv!currentLevel = pv!currentLevel + 1
  │   │   │   │   │   → pv!approverUser = pv!request.financeApprover
  │   │   │   │   │
  │   │   │   │   ├─ [Write Records] "Update Request: currentApprovalLevel"
  │   │   │   │   │
  │   │   │   │   ├─ [Send Email] "Notify Finance Approver"
  │   │   │   │   │   → To: pv!request.financeApprover
  │   │   │   │   │   → Subject: "Action Required: [requestTitle]"
  │   │   │   │   │
  │   │   │   │   ├─ [Send Email] "Notify Requester: L1 Approved"
  │   │   │   │   │   → To: pv!request.requestedBy
  │   │   │   │   │   → Subject: "Update: [requestTitle] approved at Level 1"
  │   │   │   │   │
  │   │   │   │   └─ → GOTO APPROVAL_LOOP
  │   │   │   │
  │   │   │   └─ [NO: currentLevel = 2 — Final Approval]
  │   │   │       ├─ [Write Records] "Update Request"
  │   │   │       │   → status: "Approved"
  │   │   │       │   → completedOn: now()
  │   │   │       │
  │   │   │       ├─ [Send Email] "Notify Requester: Final Approval"
  │   │   │       │   → To: pv!request.requestedBy
  │   │   │       │   → Subject: "Approved: [requestTitle]"
  │   │   │       │   → Body: Full approval chain summary
  │   │   │       │
  │   │   │       ├─ [Sync Records]
  │   │   │       └─ END
  │   │
  │   ├── [Branch: approverDecision = "Reject"]
  │   │   ├─ [Write Records] "Update ApproverDetail"
  │   │   │   → decision: "Rejected", decisionDate: now()
  │   │   │
  │   │   ├─ [Write Records] "Update Request"
  │   │   │   → status: "Rejected"
  │   │   │   → completedOn: now()
  │   │   │
  │   │   ├─ [Write Records] "Log History: Rejected"
  │   │   │   → action: "The request has been rejected by [approverUser]
  │   │   │             at Level [currentLevel]. Reason: [comments]"
  │   │   │
  │   │   ├─ [Send Email] "Notify Requester: Rejected"
  │   │   │   → To: pv!request.requestedBy
  │   │   │   → Subject: "Rejected: [requestTitle]"
  │   │   │   → Body: Rejection reason + approver
  │   │   │
  │   │   ├─ [Sync Records]
  │   │   └─ END
  │   │
  │   ├── [Branch: approverDecision = "AdditionalAction"]
  │   │   ├─ [Start Subprocess] "ALJHITCL_AdditionalActionsSubProcess" (PM2)
  │   │   │   Mode: SYNCHRONOUS
  │   │   │   Inputs: pv!requestId, pv!additionalAction,
  │   │   │           pv!approverUser (as currentApprover),
  │   │   │           pv!approverComments, pv!targetUser,
  │   │   │           pv!currentLevel
  │   │   │   Output: pv!resumeAtLevel (Number)
  │   │   │
  │   │   ├─ [Script Task] "Set Approver After SubProcess Return"
  │   │   │   → If additionalAction = "ReturnToRequester":
  │   │   │       pv!currentLevel = 1
  │   │   │       pv!approverUser = pv!request.directManager
  │   │   │   → If additionalAction = "ReAssign":
  │   │   │       pv!approverUser = pv!targetUser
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

#### Boundary Timer (Reminder)

```
Attached to: "Approval Task" User Input
Type: Non-interrupting Boundary Timer Event
Duration: cons!ALJHITCL_REMINDER_DAYS (1 day)
Repeat: Yes (fires every interval until task completed)

ON FIRE:
  ├─ [Send Email] "Reminder: Pending Approval"
  │   → To: pv!approverUser
  │   → Subject: "Reminder: [requestTitle] awaiting your action"
  │   → Body: Days pending, request summary, task link
  │
  └─ [Write Records] "Log History: Reminder Sent"
      → action: "System reminder sent to [approverUser]"
      → actionedBy: "System"
```

### 4.2 PM2: ALJHITCL_AdditionalActionsSubProcess

**Trigger:** Called synchronously from PM1 when approver selects an Additional Action.

#### Process Variables

| Variable | Type | Direction | Purpose |
|----------|------|-----------|---------|
| pv!requestId | Number | Input | |
| pv!action | Text | Input | AskMoreInfo / ReAssign / ReturnToRequester / SendBackForCorrection / RequestPriorApproval |
| pv!currentApprover | Text | Input | Who initiated the action |
| pv!comments | Text | Input | Approver's comments |
| pv!targetUser | Text | Input | For ReAssign / PriorApproval |
| pv!currentLevel | Number | Input | |
| pv!resumeAtLevel | Number | Output | Which level to resume at |

#### Flow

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
  │   │   Assigned To: request.requestedBy
  │   │   Form: ALJHITCL_ProvideInfoForm
  │   │     → Shows: approver's question, paragraph response field,
  │   │              file upload for additional docs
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
  │   │             assigned to both delegator and delegatee"
  │   ├─ [Sync Records]
  │   ├─ [Send Email] "Notify Delegator" → confirmation
  │   ├─ [Send Email] "Notify Delegatee" → task link
  │   ├─ Set pv!resumeAtLevel = pv!currentLevel
  │   └─ END
  │
  │── [Branch: "ReturnToRequester"]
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
  │   │     → Reset currentApprovalLevel to 1
  │   ├─ [Write Records] "Log History: Resubmitted"
  │   │   → action: "Request revised and resubmitted by [requestedBy]"
  │   ├─ [Sync Records]
  │   ├─ [Send Email] "Notify Direct Manager: Resubmitted"
  │   ├─ Set pv!resumeAtLevel = 1 (restart from Level 1)
  │   └─ END
  │
  │── [Branch: "SendBackForCorrection"]
  │   ├─ [Write Records] "Log History"
  │   │   → action: "Sent back for correction by [currentApprover]:
  │   │             [comments]"
  │   ├─ [Sync Records]
  │   ├─ [Send Email] "Notify Requester: Corrections Needed"
  │   │   → Body: Approver's correction comments highlighted
  │   ├─ [User Input Task] "Apply Corrections"
  │   │   Assigned To: request.requestedBy
  │   │   Form: ALJHITCL_CorrectionForm
  │   │     → Shows: approver's correction comments (read-only, highlighted)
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
      │   → parentApproverId: current approver's detail id
      │   → sequenceLevel: pv!currentLevel
      │   → numberOfDays: cons!ALJHITCL_DEFAULT_APPROVAL_DAYS
      ├─ [Write Records] "Log History"
      │   → action: "Prior approval requested from [targetUser]
      │             by [currentApprover]"
      ├─ [Sync Records]
      ├─ [Send Email] "Notify Prior Approver"
      │   → Subject: "Recommendation Requested: [requestTitle]"
      ├─ [User Input Task] "Provide Recommendation"
      │   Assigned To: pv!targetUser
      │   Form: ALJHITCL_PriorApprovalForm
      │     → Shows: request summary (read-only)
      │     → Recommendation: Approve / Reject radio
      │     → Comments field
      │   Outputs: recommendation, recommendComments
      ├─ [Write Records] "Update Prior ApproverDetail"
      │   → decision: recommendation
      │   → decisionDate: now()
      │   → comments: recommendComments
      ├─ [Write Records] "Log History: Recommendation Received"
      │   → action: "Recommendation received from [targetUser]:
      │             [recommendation]"
      ├─ [Sync Records]
      ├─ [Send Email] "Notify Original Approver: Recommendation Ready"
      ├─ Set pv!resumeAtLevel = pv!currentLevel
      └─ END
```

### 4.3 PM3: ALJHITCL_BulkCourseUpload

**Trigger:** Process-backed Record Action from Admin Bulk Upload form.

#### Process Variables

| Variable | Type | Direction | Purpose |
|----------|------|-----------|---------|
| pv!uploadedDocument | Document | Input | Excel file |
| pv!uploadedBy | Text | Input | Admin username |
| pv!validationErrors | List of Map | Internal | Row-level errors |
| pv!validCourses | List of Map | Internal | Valid rows |
| pv!resultMessage | Text | Output | Success/error summary |

#### Flow

```
START (Admin uploads Excel via IF5)
  │
  ├─ [Script Task] "Parse Excel Document"
  │   → Use readexcelsheet() or document parsing plugin
  │   → Extract all rows into list of maps
  │   → If file is empty (headers only):
  │       pv!resultMessage = "No data rows found in the uploaded file"
  │       GOTO END
  │
  ├─ [Script Task] "Validate Column Structure"
  │   → Required columns: courseCode, courseName, trainingProvider,
  │                        courseCategory, costSAR
  │   → If any required column missing:
  │       pv!resultMessage = "Required column '[name]' is missing"
  │       GOTO END
  │
  ├─ [Script Task] "Validate Each Row"
  │   → a!forEach on rows:
  │     Row-level checks:
  │       - courseCode: not blank, not duplicate within file
  │       - courseCode: not duplicate against existing records
  │         (via rule!ALJHITCL_courseCodeExists)
  │       - courseName: not blank
  │       - trainingProvider: not blank
  │       - courseCategory: must be in valid list
  │       - costSAR: must be positive number
  │       - endDate >= startDate (if both provided)
  │   → Separate into pv!validCourses and pv!validationErrors
  │
  ├─ [XOR Gateway] "Any Errors?"
  │   │
  │   ├─ [YES: length(pv!validationErrors) > 0]
  │   │   → pv!resultMessage = concat(
  │   │       "Upload rejected. ",
  │   │       length(pv!validationErrors),
  │   │       " error(s) found."
  │   │     )
  │   │   → Return pv!validationErrors for display in IF5
  │   │   └─ END
  │   │
  │   └─ [NO: All Valid]
  │       ├─ [Write Records] "Bulk Insert Courses"
  │       │   → a!forEach on pv!validCourses:
  │       │     Insert into ALJHITCL_TrainingCourse:
  │       │       All mapped fields + createdBy: pv!uploadedBy,
  │       │       createdOn: now(), status: "Active"
  │       │
  │       ├─ [Sync Records] recordType!ALJHITCL_TrainingCourse
  │       │
  │       ├─ pv!resultMessage = concat(
  │       │     length(pv!validCourses),
  │       │     " courses uploaded successfully."
  │       │   )
  │       └─ END
```

### 4.4 PM5: ALJHITCL_TerminateRequest

**Trigger:** Related Action on ALJHITCL_RegistrationRequest record view.

#### Process Variables

| Variable | Type | Direction | Purpose |
|----------|------|-----------|---------|
| pv!requestId | Number | Input | RegistrationRequest.id |
| pv!reason | Text | Input | Termination reason |
| pv!cancelledBy | Text | Input | loggedInUser() |

#### Flow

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
  │       │
  │       ├─ [Send Message Event] → Signal to PM1 (terminate branch)
  │       │   → Process correlation: pv!requestId
  │       │
  │       ├─ [Send Email] "Notify Approvers: Request Terminated"
  │       │   → To: all approvers from ApproverDetail
  │       │
  │       ├─ [Sync Records]
  │       └─ END
```

---

## 5. SAIL Interfaces

### 5.1 IF1: ALJHITCL_CourseRegistrationForm

**Purpose:** Associate submits a new course registration request.
**Used by:** Record Action (Create) on ALJHITCL_RegistrationRequest.
**Complexity:** Medium.

```sail
a!localVariables(
  local!requestFor: "Self",
  local!beneficiaryUser: loggedInUser(),
  local!selectedCourseId: null,
  local!selectedCourse: null,
  local!justification: "",
  local!riskDescription: "",
  local!alternatives: "",
  local!pros: "",
  local!cons: "",
  local!hasFinancialImpact: null,
  local!decisionRequested: "",
  local!benefitExpected: "",
  local!costLiabilityExpected: "",
  local!scope: "",
  local!timelineToImplement: null,
  local!requestType: "",
  local!otherRequestType: "",
  local!financeApprover: null,
  local!memoDocuments: {},
  local!supportingDocuments: {},
  local!directManager: rule!ALJHITCL_getDirectManager(loggedInUser()),
  local!selectedTemplate: rule!ALJHITCL_getSBUTemplate(loggedInUser()),

  a!formLayout(
    label: "Course Registration Request",
    instructions: "Submit a request to register for a training course.",
    contents: {

      /* ─── Section 1: Registration Details ─── */
      a!sectionLayout(
        label: "Registration Details",
        contents: {
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!radioButtonField(
                label: "Request For",
                choiceLabels: {"Self", "Other"},
                choiceValues: {"Self", "Other"},
                value: local!requestFor,
                saveInto: {
                  local!requestFor,
                  a!save(local!beneficiaryUser,
                    if(save!value = "Self", loggedInUser(), null))
                },
                required: true
              )
            }),
            a!columnLayout(contents: {
              a!pickerField(
                label: "Select Beneficiary",
                maxSelections: 1,
                value: local!beneficiaryUser,
                saveInto: local!beneficiaryUser,
                required: true,
                suggestFunction: rule!ALJHITCL_suggestUsers(search: _),
                showWhen: local!requestFor = "Other"
              )
            })
          }),

          /* Course selection dropdown with search */
          a!dropdownField(
            label: "Select Course",
            placeholder: "--- Search and select a course ---",
            choiceLabels: rule!ALJHITCL_getActiveCourses().courseName,
            choiceValues: rule!ALJHITCL_getActiveCourses().id,
            value: local!selectedCourseId,
            saveInto: {
              local!selectedCourseId,
              a!save(local!selectedCourse,
                rule!ALJHITCL_getCourseById(courseId: save!value))
            },
            required: true,
            searchDisplay: "AUTO"
          ),

          /* Course info card (read-only, visible after selection) */
          a!cardLayout(
            contents: {
              a!columnsLayout(columns: {
                a!columnLayout(contents: {
                  a!textField(label: "Course Code",
                    value: local!selectedCourse.courseCode, readOnly: true),
                  a!textField(label: "Provider",
                    value: local!selectedCourse.trainingProvider, readOnly: true),
                  a!textField(label: "Category",
                    value: local!selectedCourse.courseCategory, readOnly: true)
                }),
                a!columnLayout(contents: {
                  a!textField(label: "Duration",
                    value: concat(local!selectedCourse.durationValue, " ",
                           local!selectedCourse.durationUnit), readOnly: true),
                  a!textField(label: "Cost (SAR)",
                    value: local!selectedCourse.costSAR, readOnly: true),
                  a!textField(label: "Dates",
                    value: concat(
                      text(local!selectedCourse.startDate, "dd MMM yyyy"),
                      " - ",
                      text(local!selectedCourse.endDate, "dd MMM yyyy")),
                    readOnly: true)
                }),
                a!columnLayout(contents: {
                  a!textField(label: "Location",
                    value: local!selectedCourse.location, readOnly: true),
                  a!textField(label: "Max Capacity",
                    value: local!selectedCourse.maxCapacity, readOnly: true)
                })
              })
            },
            style: "INFO",
            showWhen: a!isNotNullOrEmpty(local!selectedCourseId)
          ),

          /* Auto-generated request title */
          a!textField(
            label: "Request Title",
            value: concat("Course Registration - ",
                   local!selectedCourse.courseName, " - ",
                   rule!ALJHITCL_getUserDisplayName(local!beneficiaryUser)),
            readOnly: true,
            showWhen: a!isNotNullOrEmpty(local!selectedCourseId)
          )
        }
      ),

      /* ─── Section 2: Request Details ─── */
      a!sectionLayout(
        label: "Request Details",
        isCollapsible: true,
        contents: {
          a!paragraphField(
            label: "Justification / Context",
            instructions: "Why is this training needed?",
            value: local!justification,
            saveInto: local!justification,
            required: true,
            height: "MEDIUM"
          ),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!paragraphField(label: "Risk",
                value: local!riskDescription,
                saveInto: local!riskDescription, height: "SHORT"),
              a!paragraphField(label: "Alternatives",
                value: local!alternatives,
                saveInto: local!alternatives, height: "SHORT"),
              a!paragraphField(label: "Pros",
                value: local!pros,
                saveInto: local!pros, height: "SHORT")
            }),
            a!columnLayout(contents: {
              a!paragraphField(label: "Cons",
                value: local!cons,
                saveInto: local!cons, height: "SHORT"),
              a!paragraphField(label: "Benefit Expected",
                value: local!benefitExpected,
                saveInto: local!benefitExpected, height: "SHORT",
                instructions: "Expected benefits from this training"),
              a!paragraphField(label: "Cost/Liability Expected",
                value: local!costLiabilityExpected,
                saveInto: local!costLiabilityExpected, height: "SHORT")
            })
          }),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!radioButtonField(
                label: "Does the request have financial impact?",
                choiceLabels: {"Yes", "No"},
                choiceValues: {true, false},
                value: local!hasFinancialImpact,
                saveInto: local!hasFinancialImpact
              )
            }),
            a!columnLayout(contents: {
              a!paragraphField(label: "Decision Requested",
                value: local!decisionRequested,
                saveInto: local!decisionRequested, height: "SHORT")
            })
          }),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!paragraphField(label: "Scope",
                value: local!scope,
                saveInto: local!scope, height: "SHORT",
                instructions: "Scope of the training impact")
            }),
            a!columnLayout(contents: {
              a!dateField(
                label: "Timeline to Implement Decision",
                value: local!timelineToImplement,
                saveInto: local!timelineToImplement)
            })
          }),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!dropdownField(label: "Request Type",
                choiceLabels: {"Technical", "Soft Skills", "Compliance",
                               "Leadership", "Others"},
                choiceValues: {"Technical", "Soft Skills", "Compliance",
                               "Leadership", "Others"},
                value: local!requestType,
                saveInto: local!requestType)
            }),
            a!columnLayout(contents: {
              a!textField(label: "Other Request Type",
                value: local!otherRequestType,
                saveInto: local!otherRequestType,
                showWhen: local!requestType = "Others",
                required: local!requestType = "Others")
            })
          })
        }
      ),

      /* ─── Section 3: Documents ─── */
      a!sectionLayout(
        label: "Documents",
        isCollapsible: true,
        contents: {
          a!fileUploadField(
            label: "Memorandum Documents",
            instructions: "Attach approval memos",
            value: local!memoDocuments,
            saveInto: local!memoDocuments,
            maxSelections: 10),
          a!fileUploadField(
            label: "Supporting Documents",
            instructions: "Attach course brochures, invoices, etc.",
            value: local!supportingDocuments,
            saveInto: local!supportingDocuments,
            maxSelections: 10)
        }
      ),

      /* ─── Section 4: Approval Chain ─── */
      a!sectionLayout(
        label: "Approval Details",
        isCollapsible: true,
        contents: {
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!textField(
                label: "Direct Manager (Level 1)",
                value: rule!ALJHITCL_getUserDisplayName(local!directManager),
                readOnly: true,
                instructions: "Auto-resolved from org hierarchy")
            }),
            a!columnLayout(contents: {
              a!pickerField(
                label: "Finance Approver (Level 2)",
                maxSelections: 1,
                value: local!financeApprover,
                saveInto: local!financeApprover,
                required: true,
                suggestFunction: rule!ALJHITCL_suggestUsers(search: _))
            })
          }),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!textField(label: "Selected Template",
                value: local!selectedTemplate, readOnly: true)
            }),
            a!columnLayout(contents: {
              a!textField(label: "Decision Required From Department",
                value: "Finance", readOnly: true)
            })
          })
        }
      )
    },

    buttons: a!buttonLayout(
      primaryButtons: {
        a!buttonWidget(label: "SUBMIT", style: "PRIMARY",
          submit: true, validate: true)
      },
      secondaryButtons: {
        a!buttonWidget(label: "CANCEL", style: "LINK",
          submit: true, skipValidation: true)
      }
    )
  )
)
```

### 5.2 IF2: ALJHITCL_ApprovalTaskForm

**Purpose:** Approver reviews request and takes action (Approve/Reject/Additional Actions).
**Used by:** User Input Task in PM1.
**Complexity:** Medium. Mirrors existing Decision Making Application layout.
**Rule Inputs:** ri!requestId (Number), ri!approverUser (Text), ri!currentLevel (Number)

```sail
a!localVariables(
  /* ─── Load request with all relationships ─── */
  local!request: a!queryRecordType(
    recordType: recordType!ALJHITCL_RegistrationRequest,
    fields: {
      /* all RegistrationRequest fields */
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.courseName,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.courseCode,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.trainingProvider,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.costSAR,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.durationValue,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.durationUnit,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.startDate,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.endDate,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.location
    },
    filters: a!queryFilter(
      field: recordType!ALJHITCL_RegistrationRequest.fields.id,
      operator: "=", value: ri!requestId)
  ).data[1],

  /* ─── Load related data ─── */
  local!approverDetails: rule!ALJHITCL_getApproverDetails(ri!requestId),
  local!additionalApprovers: rule!ALJHITCL_getAdditionalApprovers(ri!requestId),
  local!documents: a!queryRecordType(
    recordType: recordType!ALJHITCL_RequestDocument,
    filters: a!queryFilter(
      field: recordType!ALJHITCL_RequestDocument.fields.requestId,
      operator: "=", value: ri!requestId)
  ).data,

  /* ─── Form state ─── */
  local!comments: "",
  local!decision: null,
  local!showAdditionalActions: false,
  local!additionalAction: null,
  local!targetUser: null,

  /* ─── Approval days warning calculation ─── */
  local!totalApprovalDays: rule!ALJHITCL_calculateApprovalDays(ri!requestId),
  local!timelineExceeded: and(
    a!isNotNullOrEmpty(local!request.timelineToImplement),
    local!totalApprovalDays > todecimal(
      local!request.timelineToImplement - todate(local!request.submittedOn))
  ),

  a!formLayout(
    label: "",
    headerBar: a!headerBarLayout(
      title: concat("Review | Course Registration | Approval | ",
                     local!request.requestId),
      actions: {
        a!buttonWidget(label: "REASSIGN", style: "SECONDARY",
          saveInto: {
            a!save(local!showAdditionalActions, true),
            a!save(local!additionalAction, "ReAssign")
          })
      }
    ),
    contents: {

      /* ─── Instruction Banner ─── */
      a!richTextDisplayField(
        value: a!richTextItem(
          text: "Kindly review the form and provide necessary action",
          style: "EMPHASIS")
      ),

      /* ─── Play User Guide ─── */
      a!richTextDisplayField(
        value: {
          a!richTextIcon(icon: "play-circle"),
          " ",
          a!richTextItem(text: "Play User Guide",
            link: a!safeLink(uri: cons!ALJHITCL_USER_GUIDE_URL))
        }
      ),

      /* ─── Progress Tracker ─── */
      a!columnsLayout(
        columns: a!forEach(
          items: {"Request Initiation", "Approval", "Completed"},
          expression: a!columnLayout(
            contents: a!stampLayout(
              icon: if(fv!index < 2, "check-circle",
                    if(fv!index = 2, "arrow-circle-down", "circle-o")),
              text: fv!item,
              backgroundColor: if(fv!index < 2, "POSITIVE",
                               if(fv!index = 2, "ACCENT", "SECONDARY"))
            )
          )
        )
      ),

      /* ─── Memorandum Section ─── */
      a!sectionLayout(
        label: "Memorandum",
        isCollapsible: true,
        contents: {
          a!forEach(
            items: index(local!documents,
              where(property(local!documents, "documentType", {}) = "Memo"), {}),
            expression: a!linkField(
              links: a!documentDownloadLink(
                label: fv!item.documentName,
                document: fv!item.appianDocumentId))
          ),
          a!richTextDisplayField(
            value: a!richTextItem(
              text: "Click on link(s) to download the document(s)",
              color: "SECONDARY"))
        }
      ),

      /* ─── Requester Details Section ─── */
      a!sectionLayout(
        label: "Requester Details",
        isCollapsible: true,
        contents: {
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!textField(label: "Request For",
                value: local!request.requestFor, readOnly: true),
              a!textField(label: "Decision Requested By",
                value: rule!ALJHITCL_getUserDisplayName(
                  local!request.requestedBy), readOnly: true),
              a!textField(label: "Request Type",
                value: local!request.requestType, readOnly: true),
              a!textField(label: "Selected Template",
                value: local!request.selectedTemplate, readOnly: true)
            }),
            a!columnLayout(contents: {
              a!textField(label: "Decision Initiated On",
                value: text(local!request.submittedOn,
                  "dd MMM yyyy hh:mm a"), readOnly: true),
              a!textField(label: "Request Title",
                value: local!request.requestTitle, readOnly: true),
              a!textField(label: "Decision Required From Department",
                value: local!request.departmentRequired, readOnly: true),
              a!textField(label: "Decision Requested For",
                value: rule!ALJHITCL_getUserDisplayName(
                  local!request.requestedForUser), readOnly: true)
            })
          })
        }
      ),

      /* ─── Request Details Section ─── */
      a!sectionLayout(
        label: "Request Details",
        isCollapsible: true,
        contents: {
          a!paragraphField(label: "Context",
            value: local!request.justification, readOnly: true),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!textField(label: "Risk",
                value: local!request.riskDescription, readOnly: true),
              a!textField(label: "Alternatives",
                value: local!request.alternatives, readOnly: true),
              a!textField(label: "Pros",
                value: local!request.pros, readOnly: true),
              a!textField(label: "Benefit Expected",
                value: local!request.benefitExpected, readOnly: true,
                instructions: "Expected benefits from this training")
            }),
            a!columnLayout(contents: {
              a!textField(label: "Cons",
                value: local!request.cons, readOnly: true),
              a!textField(label: "Financial Impact?",
                value: if(local!request.hasFinancialImpact, "Yes", "No"),
                readOnly: true),
              a!textField(label: "Decision Requested",
                value: local!request.decisionRequested, readOnly: true),
              a!textField(label: "Cost/Liability Expected",
                value: local!request.costLiabilityExpected, readOnly: true)
            })
          }),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!textField(label: "Scope",
                value: local!request.scope, readOnly: true,
                instructions: "Scope of impact")
            }),
            a!columnLayout(contents: {
              a!textField(label: "Timeline to Implement Decision",
                value: text(local!request.timelineToImplement,
                  "dd MMM yyyy"), readOnly: true)
            })
          }),

          /* Course Info Card */
          a!cardLayout(
            contents: a!columnsLayout(columns: {
              a!columnLayout(contents: {
                a!textField(label: "Course",
                  value: local!request.course.courseName, readOnly: true),
                a!textField(label: "Provider",
                  value: local!request.course.trainingProvider, readOnly: true)
              }),
              a!columnLayout(contents: {
                a!textField(label: "Cost (SAR)",
                  value: local!request.course.costSAR, readOnly: true),
                a!textField(label: "Duration",
                  value: concat(local!request.course.durationValue, " ",
                         local!request.course.durationUnit), readOnly: true)
              }),
              a!columnLayout(contents: {
                a!textField(label: "Dates",
                  value: concat(
                    text(local!request.course.startDate, "dd MMM yyyy"), " - ",
                    text(local!request.course.endDate, "dd MMM yyyy")),
                  readOnly: true),
                a!textField(label: "Location",
                  value: local!request.course.location, readOnly: true)
              })
            }),
            style: "INFO"
          )
        }
      ),

      /* ─── Approver Details Table ─── */
      a!sectionLayout(
        label: "Approver Details",
        isCollapsible: true,
        contents: {
          a!gridField(
            label: "",
            data: local!approverDetails,
            columns: {
              a!gridColumn(label: "Associate Name",
                value: rule!ALJHITCL_getUserDisplayName(fv!row.approverUser)),
              a!gridColumn(label: "Sequence", value: fv!row.sequenceLevel),
              a!gridColumn(label: "Operation", value: fv!row.operation),
              a!gridColumn(label: "Action Type", value: fv!row.actionType),
              a!gridColumn(label: "Number of Days",
                value: fv!row.numberOfDays),
              a!gridColumn(label: "Decision",
                value: a!richTextDisplayField(
                  value: if(
                    fv!row.decision = "Approved",
                    a!richTextIcon(icon: "check-circle", color: "POSITIVE"),
                    if(fv!row.decision = "Rejected",
                      a!richTextIcon(icon: "times-circle", color: "NEGATIVE"),
                      a!richTextIcon(icon: "clock-o", color: "SECONDARY")))))
            },
            rowHeader: 1
          ),
          a!richTextDisplayField(
            value: a!richTextItem(
              text: concat(
                "No of Days to approve is exceeding the Timeline ",
                "to implement decision. Kindly review and change accordingly"),
              color: "NEGATIVE", style: "STRONG"),
            showWhen: local!timelineExceeded)
        }
      ),

      /* ─── Additional Approver Details ─── */
      a!sectionLayout(
        label: "Additional Approver Details",
        isCollapsible: true,
        showWhen: length(local!additionalApprovers) > 0,
        contents: {
          a!gridField(
            data: local!additionalApprovers,
            columns: {
              a!gridColumn(label: "Associate Name",
                value: rule!ALJHITCL_getUserDisplayName(fv!row.approverUser)),
              a!gridColumn(label: "Sequence", value: fv!row.sequenceLevel),
              a!gridColumn(label: "Action Type", value: "Prior Approver"),
              a!gridColumn(label: "Number of Days",
                value: fv!row.numberOfDays),
              a!gridColumn(label: "Decision",
                value: a!richTextDisplayField(
                  value: if(
                    fv!row.decision = "Approved",
                    a!richTextIcon(icon: "check-circle", color: "POSITIVE"),
                    if(fv!row.decision = "Rejected",
                      a!richTextIcon(icon: "times-circle", color: "NEGATIVE"),
                      a!richTextIcon(icon: "clock-o", color: "SECONDARY"))))),
              a!gridColumn(label: "Comments", value: fv!row.comments)
            }
          )
        }
      ),

      /* ─── Memo Documents ─── */
      a!sectionLayout(
        label: "Memo Documents",
        isCollapsible: true,
        contents: {
          a!gridField(
            data: index(local!documents,
              where(property(local!documents, "documentType", {}) = "Memo"), {}),
            columns: {
              a!gridColumn(label: "Document",
                value: a!linkField(links: a!documentDownloadLink(
                  label: fv!row.documentName,
                  document: fv!row.appianDocumentId))),
              a!gridColumn(label: "Version", value: fv!row.version),
              a!gridColumn(label: "Uploaded By",
                value: rule!ALJHITCL_getUserDisplayName(fv!row.uploadedBy)),
              a!gridColumn(label: "Uploaded On",
                value: text(fv!row.uploadedOn, "dd MMM yyyy hh:mm a"))
            }
          )
        }
      ),

      /* ─── Supporting Documents ─── */
      a!sectionLayout(
        label: "Supporting Documents",
        isCollapsible: true,
        contents: {
          a!gridField(
            data: index(local!documents,
              where(property(local!documents, "documentType", {}) = "Supporting"),
              {}),
            columns: {
              a!gridColumn(label: "Document",
                value: a!linkField(links: a!documentDownloadLink(
                  label: fv!row.documentName,
                  document: fv!row.appianDocumentId))),
              a!gridColumn(label: "Name", value: fv!row.documentName),
              a!gridColumn(label: "Description", value: fv!row.description),
              a!gridColumn(label: "Classification",
                value: fv!row.classification),
              a!gridColumn(label: "Uploaded By",
                value: rule!ALJHITCL_getUserDisplayName(fv!row.uploadedBy)),
              a!gridColumn(label: "Uploaded On",
                value: text(fv!row.uploadedOn, "dd MMM yyyy hh:mm a")),
              a!gridColumn(label: "Actions",
                value: a!richTextDisplayField(value: {
                  a!richTextIcon(icon: "eye",
                    link: a!documentDownloadLink(
                      document: fv!row.appianDocumentId)),
                  "  ",
                  a!richTextIcon(icon: "download",
                    link: a!documentDownloadLink(
                      document: fv!row.appianDocumentId))
                }))
            }
          ),
          a!linkField(links: a!dynamicLink(
            label: "+ Add Document",
            saveInto: { /* opens upload dialog */ }))
        }
      ),

      /* ─── Request History ─── */
      a!sectionLayout(
        label: "Request History",
        isCollapsible: true,
        contents: {
          a!gridField(
            data: a!queryRecordType(
              recordType: recordType!ALJHITCL_RequestHistory,
              filters: a!queryFilter(
                field: recordType!ALJHITCL_RequestHistory.fields.requestId,
                operator: "=", value: ri!requestId),
              pagingInfo: a!pagingInfo(startIndex: 1, batchSize: 10,
                sort: a!sortInfo(
                  field: recordType!ALJHITCL_RequestHistory.fields.actionedOn,
                  ascending: false))
            ),
            columns: {
              a!gridColumn(label: "Action", value: fv!row.action),
              a!gridColumn(label: "Actioned By", value: fv!row.actionedBy),
              a!gridColumn(label: "Actioned On",
                value: text(fv!row.actionedOn, "dd MMM yyyy hh:mm a")),
              a!gridColumn(label: "Comments", value: fv!row.comments)
            },
            pageSize: 10
          )
        }
      ),

      /* ─── Comments ─── */
      a!paragraphField(
        label: "Comments",
        value: local!comments,
        saveInto: local!comments,
        height: "MEDIUM",
        characterLimit: 2000,
        instructions: concat(len(local!comments),
          "/2000 characters has been entered"),
        required: local!decision = "Reject"
      )
    },

    buttons: a!buttonLayout(
      primaryButtons: {
        a!buttonWidget(label: "APPROVE", style: "PRIMARY",
          value: "Approve", saveInto: local!decision,
          submit: true, validate: true),
        a!buttonWidget(label: "REJECT", style: "DESTRUCTIVE",
          value: "Reject", saveInto: local!decision,
          submit: true, validate: true)
      },
      secondaryButtons: {
        a!buttonWidget(label: "SAVE", style: "SECONDARY",
          value: "Save", saveInto: local!decision,
          submit: false, skipValidation: true),
        a!buttonWidget(label: "ADDITIONAL ACTIONS", style: "SECONDARY",
          value: "AdditionalAction",
          saveInto: {local!decision,
            a!save(local!showAdditionalActions, true)},
          submit: false)
      }
    )
  )
)
```

### 5.3 IF3: ALJHITCL_AdditionalActionsForm

**Purpose:** Overlay form for selecting and submitting additional actions.
**Used by:** Triggered from IF2 when "Additional Actions" button clicked.
**Rule Inputs:** ri!requestId, ri!currentApprover

```sail
a!localVariables(
  local!selectedAction: null,
  local!comments: "",
  local!targetUser: null,

  a!formLayout(
    label: "Additional Actions",
    contents: {
      a!radioButtonField(
        label: "Select an Action",
        choiceLabels: {
          "Ask More Information",
          "Re Assign",
          "Return to Requester",
          "Send Back for Correction",
          "Request for Prior Approval / Recommend"
        },
        choiceValues: {
          "AskMoreInfo", "ReAssign", "ReturnToRequester",
          "SendBackForCorrection", "RequestPriorApproval"
        },
        value: local!selectedAction,
        saveInto: local!selectedAction,
        required: true
      ),

      /* Target user picker for ReAssign and PriorApproval */
      a!pickerField(
        label: if(local!selectedAction = "ReAssign",
          "Reassign To", "Request Prior Approval From"),
        maxSelections: 1,
        value: local!targetUser,
        saveInto: local!targetUser,
        required: true,
        suggestFunction: rule!ALJHITCL_suggestUsers(search: _),
        showWhen: or(
          local!selectedAction = "ReAssign",
          local!selectedAction = "RequestPriorApproval")
      ),

      a!paragraphField(
        label: "Comments",
        value: local!comments,
        saveInto: local!comments,
        characterLimit: 2000,
        instructions: concat(len(local!comments),
          "/2000 characters has been entered"),
        required: true,
        height: "MEDIUM"
      )
    },

    buttons: a!buttonLayout(
      primaryButtons: {
        a!buttonWidget(label: "SUBMIT", style: "PRIMARY",
          submit: true, validate: true)
      },
      secondaryButtons: {
        a!buttonWidget(label: "GO BACK", style: "LINK",
          submit: true, skipValidation: true),
        a!buttonWidget(label: "SAVE", style: "SECONDARY",
          submit: false, skipValidation: true)
      }
    )
  )
)
```

### 5.4 IF4: ALJHITCL_AdminAddEditCourseForm

**Purpose:** Admin adds or edits a single training course.
**Used by:** Record Actions on ALJHITCL_TrainingCourse.
**Rule Inputs:** ri!course (Map — empty for new, populated for edit)

```sail
a!localVariables(
  local!isNew: a!isNullOrEmpty(ri!course.id),
  local!course: a!defaultValue(ri!course, a!map(
    courseCode: "", courseName: "", courseDescription: "",
    trainingProvider: "", courseCategory: null,
    durationValue: null, durationUnit: null,
    costSAR: null, startDate: null, endDate: null,
    location: "", maxCapacity: null, status: "Active"
  )),

  a!formLayout(
    label: if(local!isNew, "Add New Course", "Edit Course"),
    contents: {
      a!columnsLayout(columns: {
        a!columnLayout(contents: {
          a!textField(label: "Course Code",
            value: local!course.courseCode,
            saveInto: local!course.courseCode,
            required: true,
            readOnly: not(local!isNew),
            validations: if(local!isNew,
              if(rule!ALJHITCL_courseCodeExists(local!course.courseCode),
                "Course Code already exists", null), {})),
          a!textField(label: "Course Name",
            value: local!course.courseName,
            saveInto: local!course.courseName, required: true),
          a!textField(label: "Training Provider",
            value: local!course.trainingProvider,
            saveInto: local!course.trainingProvider, required: true)
        }),
        a!columnLayout(contents: {
          a!dropdownField(label: "Category",
            choiceLabels: {"Technical","Soft Skills","Compliance",
                           "Leadership","Other"},
            choiceValues: {"Technical","Soft Skills","Compliance",
                           "Leadership","Other"},
            value: local!course.courseCategory,
            saveInto: local!course.courseCategory, required: true),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!integerField(label: "Duration",
                value: local!course.durationValue,
                saveInto: local!course.durationValue)
            }),
            a!columnLayout(contents: {
              a!dropdownField(label: "Unit",
                choiceLabels: {"Hours", "Days"},
                choiceValues: {"Hours", "Days"},
                value: local!course.durationUnit,
                saveInto: local!course.durationUnit)
            })
          }),
          a!floatingPointField(label: "Cost (SAR)",
            value: local!course.costSAR,
            saveInto: local!course.costSAR, required: true,
            validations: if(a!isNotNullOrEmpty(local!course.costSAR),
              if(local!course.costSAR <= 0,
                "Cost must be a positive number", null), {}))
        })
      }),
      a!columnsLayout(columns: {
        a!columnLayout(contents: {
          a!dateField(label: "Start Date",
            value: local!course.startDate,
            saveInto: local!course.startDate),
          a!textField(label: "Location",
            value: local!course.location,
            saveInto: local!course.location)
        }),
        a!columnLayout(contents: {
          a!dateField(label: "End Date",
            value: local!course.endDate,
            saveInto: local!course.endDate,
            validations: if(
              and(a!isNotNullOrEmpty(local!course.startDate),
                  a!isNotNullOrEmpty(local!course.endDate),
                  local!course.endDate < local!course.startDate),
              "End Date must be on or after Start Date", null)),
          a!integerField(label: "Max Capacity",
            value: local!course.maxCapacity,
            saveInto: local!course.maxCapacity)
        })
      }),
      a!paragraphField(label: "Description",
        value: local!course.courseDescription,
        saveInto: local!course.courseDescription, height: "MEDIUM"),
      a!dropdownField(label: "Status",
        choiceLabels: {"Active", "Inactive"},
        choiceValues: {"Active", "Inactive"},
        value: local!course.status,
        saveInto: local!course.status, required: true)
    },
    buttons: a!buttonLayout(
      primaryButtons: {
        a!buttonWidget(label: "SAVE", style: "PRIMARY",
          submit: true, validate: true)
      },
      secondaryButtons: {
        a!buttonWidget(label: "CANCEL", style: "LINK",
          submit: true, skipValidation: true)
      }
    )
  )
)
```

### 5.5 IF5: ALJHITCL_BulkUploadForm

**Purpose:** Admin uploads Excel file for bulk course creation.
**Used by:** Process-backed Record Action triggering PM3.

```sail
a!localVariables(
  local!uploadedFile: null,
  local!validationErrors: {},
  local!uploadResult: null,

  a!formLayout(
    label: "Bulk Course Upload",
    contents: {
      a!linkField(
        label: "Step 1: Download Template",
        links: a!documentDownloadLink(
          label: "Download Excel Template",
          document: cons!ALJHITCL_BULK_UPLOAD_TEMPLATE)),

      a!fileUploadField(
        label: "Step 2: Upload Completed Excel File",
        value: local!uploadedFile,
        saveInto: local!uploadedFile,
        required: true,
        maxSelections: 1,
        validFileExtensions: {"xlsx"}),

      /* Validation error results */
      a!sectionLayout(
        label: "Validation Results",
        showWhen: length(local!validationErrors) > 0,
        contents: {
          a!richTextDisplayField(
            value: a!richTextItem(
              text: concat(length(local!validationErrors),
                " error(s) found. Upload rejected."),
              color: "NEGATIVE", style: "STRONG")),
          a!gridField(
            data: local!validationErrors,
            columns: {
              a!gridColumn(label: "Row", value: fv!row.rowNumber),
              a!gridColumn(label: "Field", value: fv!row.field),
              a!gridColumn(label: "Error", value: fv!row.message)
            })
        }
      ),

      /* Success message */
      a!richTextDisplayField(
        value: a!richTextItem(
          text: local!uploadResult,
          color: "POSITIVE", style: "STRONG"),
        showWhen: a!isNotNullOrEmpty(local!uploadResult))
    },
    buttons: a!buttonLayout(
      primaryButtons: {
        a!buttonWidget(label: "UPLOAD", style: "PRIMARY",
          submit: true, validate: true)
      },
      secondaryButtons: {
        a!buttonWidget(label: "CANCEL", style: "LINK",
          submit: true, skipValidation: true)
      }
    )
  )
)
```

### 5.6 IF6: ALJHITCL_RecordSummaryDashboard

**Purpose:** Records list view with filters for ALJHITCL_RegistrationRequest.
**Used by:** Record Type list view.

```sail
a!localVariables(
  local!statusFilter: null,
  local!dateFrom: null,
  local!dateTo: null,
  local!courseFilter: null,

  {
    /* ─── Filter Bar ─── */
    a!columnsLayout(columns: {
      a!columnLayout(contents: {
        a!dropdownField(label: "Status", placeholder: "All Statuses",
          choiceLabels: {"Pending Approval","Approved","Rejected",
                         "Returned","Cancelled"},
          choiceValues: {"Pending Approval","Approved","Rejected",
                         "Returned","Cancelled"},
          value: local!statusFilter, saveInto: local!statusFilter)
      }),
      a!columnLayout(contents: {
        a!dateField(label: "From Date",
          value: local!dateFrom, saveInto: local!dateFrom)
      }),
      a!columnLayout(contents: {
        a!dateField(label: "To Date",
          value: local!dateTo, saveInto: local!dateTo)
      }),
      a!columnLayout(contents: {
        a!dropdownField(label: "Course", placeholder: "All Courses",
          choiceLabels: rule!ALJHITCL_getActiveCourses().courseName,
          choiceValues: rule!ALJHITCL_getActiveCourses().id,
          value: local!courseFilter, saveInto: local!courseFilter,
          searchDisplay: "AUTO")
      })
    }),

    /* ─── Records Grid ─── */
    a!gridField(
      data: a!queryRecordType(
        recordType: recordType!ALJHITCL_RegistrationRequest,
        fields: {
          recordType!ALJHITCL_RegistrationRequest.fields.requestId,
          recordType!ALJHITCL_RegistrationRequest.fields.requestTitle,
          recordType!ALJHITCL_RegistrationRequest.fields.requestedBy,
          recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
          recordType!ALJHITCL_RegistrationRequest.fields.status,
          recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.courseName,
          recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.costSAR
        },
        filters: a!queryLogicalExpression(
          operator: "AND",
          filters: {
            a!queryFilter(
              field: recordType!ALJHITCL_RegistrationRequest.fields.status,
              operator: "=", value: local!statusFilter,
              isValid: a!isNotNullOrEmpty(local!statusFilter)),
            a!queryFilter(
              field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
              operator: ">=", value: local!dateFrom,
              isValid: a!isNotNullOrEmpty(local!dateFrom)),
            a!queryFilter(
              field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
              operator: "<=", value: local!dateTo,
              isValid: a!isNotNullOrEmpty(local!dateTo)),
            a!queryFilter(
              field: recordType!ALJHITCL_RegistrationRequest.fields.courseId,
              operator: "=", value: local!courseFilter,
              isValid: a!isNotNullOrEmpty(local!courseFilter))
          }
        ),
        pagingInfo: a!pagingInfo(startIndex: 1, batchSize: 25,
          sort: a!sortInfo(
            field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
            ascending: false))
      ),
      columns: {
        a!gridColumn(label: "Request ID",
          value: a!linkField(links: a!recordLink(
            label: fv!row.requestId,
            recordType: recordType!ALJHITCL_RegistrationRequest,
            identifier: fv!identifier))),
        a!gridColumn(label: "Title", value: fv!row.requestTitle),
        a!gridColumn(label: "Requested By",
          value: rule!ALJHITCL_getUserDisplayName(fv!row.requestedBy)),
        a!gridColumn(label: "Course",
          value: fv!row[recordType!ALJHITCL_RegistrationRequest
            .relationships.course.fields.courseName]),
        a!gridColumn(label: "Cost (SAR)",
          value: fv!row[recordType!ALJHITCL_RegistrationRequest
            .relationships.course.fields.costSAR]),
        a!gridColumn(label: "Submitted",
          value: text(fv!row.submittedOn, "dd MMM yyyy")),
        a!gridColumn(label: "Status",
          value: a!richTextDisplayField(
            value: a!richTextItem(
              text: fv!row.status,
              color: if(fv!row.status = "Approved", "POSITIVE",
                     if(fv!row.status = "Rejected", "NEGATIVE",
                     if(fv!row.status = "Pending Approval", "ACCENT",
                        "SECONDARY"))))))
      },
      showExportButton: true
    )
  }
)
```

---

## 6. Expression Rules

### 6.1 ALJHITCL_getDirectManager

```sail
/* Rule: ALJHITCL_getDirectManager */
/* Input: ri!userId (Text - username) */
/* Returns: Text (manager username) */

a!localVariables(
  local!manager: supervisor(touser(ri!userId), true),
  if(
    a!isNotNullOrEmpty(local!manager),
    tostring(local!manager),
    cons!ALJHITCL_DEFAULT_MANAGER
  )
)
```

### 6.2 ALJHITCL_generateRequestId

```sail
/* Rule: ALJHITCL_generateRequestId */
/* Returns: Text (e.g., "CR-20260405-0001") */

a!localVariables(
  local!todayStr: datetext(today(), "yyyyMMdd"),
  local!todayCount: a!queryRecordType(
    recordType: recordType!ALJHITCL_RegistrationRequest,
    fields: a!aggregationFields(
      measures: a!measure(
        field: recordType!ALJHITCL_RegistrationRequest.fields.id,
        function: "COUNT",
        alias: "cnt"
      )
    ),
    filters: a!queryLogicalExpression(
      operator: "AND",
      filters: {
        a!queryFilter(
          field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
          operator: ">=",
          value: todatetime(concat(local!todayStr, " 00:00:00"))
        ),
        a!queryFilter(
          field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
          operator: "<",
          value: todatetime(concat(
            datetext(caladddays(today(), 1), "yyyyMMdd"),
            " 00:00:00"))
        )
      }
    )
  ).data[1].cnt,

  concat(
    cons!ALJHITCL_REQUEST_ID_PREFIX, "-",
    local!todayStr, "-",
    text(local!todayCount + 1, "0000")
  )
)
```

### 6.3 ALJHITCL_getActiveCourses

```sail
/* Rule: ALJHITCL_getActiveCourses */
/* Returns: List of Records (active courses, sorted by name) */

a!queryRecordType(
  recordType: recordType!ALJHITCL_TrainingCourse,
  fields: {
    recordType!ALJHITCL_TrainingCourse.fields.id,
    recordType!ALJHITCL_TrainingCourse.fields.courseCode,
    recordType!ALJHITCL_TrainingCourse.fields.courseName,
    recordType!ALJHITCL_TrainingCourse.fields.trainingProvider,
    recordType!ALJHITCL_TrainingCourse.fields.courseCategory,
    recordType!ALJHITCL_TrainingCourse.fields.costSAR,
    recordType!ALJHITCL_TrainingCourse.fields.durationValue,
    recordType!ALJHITCL_TrainingCourse.fields.durationUnit,
    recordType!ALJHITCL_TrainingCourse.fields.startDate,
    recordType!ALJHITCL_TrainingCourse.fields.endDate,
    recordType!ALJHITCL_TrainingCourse.fields.location,
    recordType!ALJHITCL_TrainingCourse.fields.maxCapacity
  },
  filters: a!queryFilter(
    field: recordType!ALJHITCL_TrainingCourse.fields.status,
    operator: "=",
    value: "Active"
  ),
  pagingInfo: a!pagingInfo(
    startIndex: 1,
    batchSize: 1000,
    sort: a!sortInfo(
      field: recordType!ALJHITCL_TrainingCourse.fields.courseName,
      ascending: true
    )
  )
).data
```

### 6.4 ALJHITCL_getCourseById

```sail
/* Rule: ALJHITCL_getCourseById */
/* Input: ri!courseId (Number) */
/* Returns: Record (single course) */

a!queryRecordType(
  recordType: recordType!ALJHITCL_TrainingCourse,
  filters: a!queryFilter(
    field: recordType!ALJHITCL_TrainingCourse.fields.id,
    operator: "=",
    value: ri!courseId
  ),
  pagingInfo: a!pagingInfo(startIndex: 1, batchSize: 1)
).data[1]
```

### 6.5 ALJHITCL_getApproverDetails

```sail
/* Rule: ALJHITCL_getApproverDetails */
/* Input: ri!requestId (Number) */
/* Returns: List of Records (primary approvers, sorted by sequence) */

a!queryRecordType(
  recordType: recordType!ALJHITCL_ApproverDetail,
  filters: a!queryLogicalExpression(
    operator: "AND",
    filters: {
      a!queryFilter(
        field: recordType!ALJHITCL_ApproverDetail.fields.requestId,
        operator: "=",
        value: ri!requestId
      ),
      a!queryFilter(
        field: recordType!ALJHITCL_ApproverDetail.fields.isPriorApprover,
        operator: "=",
        value: false
      )
    }
  ),
  pagingInfo: a!pagingInfo(
    startIndex: 1,
    batchSize: 50,
    sort: a!sortInfo(
      field: recordType!ALJHITCL_ApproverDetail.fields.sequenceLevel,
      ascending: true
    )
  )
).data
```

### 6.6 ALJHITCL_getAdditionalApprovers

```sail
/* Rule: ALJHITCL_getAdditionalApprovers */
/* Input: ri!requestId (Number) */
/* Returns: List of Records (prior/additional approvers) */

a!queryRecordType(
  recordType: recordType!ALJHITCL_ApproverDetail,
  filters: a!queryLogicalExpression(
    operator: "AND",
    filters: {
      a!queryFilter(
        field: recordType!ALJHITCL_ApproverDetail.fields.requestId,
        operator: "=",
        value: ri!requestId
      ),
      a!queryFilter(
        field: recordType!ALJHITCL_ApproverDetail.fields.isPriorApprover,
        operator: "=",
        value: true
      )
    }
  ),
  pagingInfo: a!pagingInfo(startIndex: 1, batchSize: 50)
).data
```

### 6.7 ALJHITCL_calculateApprovalDays

```sail
/* Rule: ALJHITCL_calculateApprovalDays */
/* Input: ri!requestId (Number) */
/* Returns: Number (total approval days across all primary approvers) */

a!queryRecordType(
  recordType: recordType!ALJHITCL_ApproverDetail,
  fields: a!aggregationFields(
    measures: a!measure(
      field: recordType!ALJHITCL_ApproverDetail.fields.numberOfDays,
      function: "SUM",
      alias: "totalDays"
    )
  ),
  filters: a!queryLogicalExpression(
    operator: "AND",
    filters: {
      a!queryFilter(
        field: recordType!ALJHITCL_ApproverDetail.fields.requestId,
        operator: "=",
        value: ri!requestId
      ),
      a!queryFilter(
        field: recordType!ALJHITCL_ApproverDetail.fields.isPriorApprover,
        operator: "=",
        value: false
      )
    }
  )
).data[1].totalDays
```

### 6.8 ALJHITCL_getUserDisplayName

```sail
/* Rule: ALJHITCL_getUserDisplayName */
/* Input: ri!username (Text) */
/* Returns: Text (full name) */

if(
  a!isNullOrEmpty(ri!username),
  "",
  concat(
    user(touser(ri!username), "firstName"),
    " ",
    user(touser(ri!username), "lastName")
  )
)
```

### 6.9 ALJHITCL_courseCodeExists

```sail
/* Rule: ALJHITCL_courseCodeExists */
/* Input: ri!code (Text) */
/* Returns: Boolean */

if(
  a!isNullOrEmpty(ri!code),
  false,
  a!queryRecordType(
    recordType: recordType!ALJHITCL_TrainingCourse,
    fields: a!aggregationFields(
      measures: a!measure(
        field: recordType!ALJHITCL_TrainingCourse.fields.id,
        function: "COUNT",
        alias: "cnt"
      )
    ),
    filters: a!queryFilter(
      field: recordType!ALJHITCL_TrainingCourse.fields.courseCode,
      operator: "=",
      value: ri!code
    )
  ).data[1].cnt > 0
)
```

### 6.10 ALJHITCL_suggestUsers

```sail
/* Rule: ALJHITCL_suggestUsers */
/* Input: ri!search (Text) */
/* Returns: List of Maps for picker */

a!localVariables(
  local!users: getdistinctusers(ri!search),
  a!forEach(
    items: local!users,
    expression: a!map(
      id: fv!item,
      label: concat(
        user(fv!item, "firstName"), " ",
        user(fv!item, "lastName"),
        " (", user(fv!item, "username"), ")"
      )
    )
  )
)
```

### 6.11 ALJHITCL_getSBUTemplate

```sail
/* Rule: ALJHITCL_getSBUTemplate */
/* Input: ri!userId (Text) */
/* Returns: Text (SBU template code, e.g., "ALJM") */

a!localVariables(
  local!department: user(touser(ri!userId), "department"),
  /* Decision table or lookup mapping department → template */
  if(
    a!isNullOrEmpty(local!department),
    "ALJM",  /* default */
    /* Add department-to-template mapping as needed */
    "ALJM"
  )
)
```

### 6.12 ALJHITCL_validateExcelUpload

```sail
/* Rule: ALJHITCL_validateExcelUpload */
/* Input: ri!rows (List of Map - parsed Excel rows) */
/* Returns: Map(validRows: List of Map, errors: List of Map) */

a!localVariables(
  local!requiredColumns: {"courseCode","courseName","trainingProvider",
                          "courseCategory","costSAR"},
  local!validCategories: {"Technical","Soft Skills","Compliance",
                          "Leadership","Other"},
  local!errors: {},
  local!validRows: {},
  local!seenCodes: {},

  a!forEach(
    items: ri!rows,
    expression: a!localVariables(
      local!rowNum: fv!index + 1,
      local!rowErrors: {},

      /* Required field checks */
      local!rowErrors: if(a!isNullOrEmpty(fv!item.courseCode),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "courseCode", message: "Course Code is required")),
        local!rowErrors),
      local!rowErrors: if(a!isNullOrEmpty(fv!item.courseName),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "courseName", message: "Course Name is required")),
        local!rowErrors),
      local!rowErrors: if(a!isNullOrEmpty(fv!item.trainingProvider),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "trainingProvider", message: "Training Provider is required")),
        local!rowErrors),

      /* Cost positive check */
      local!rowErrors: if(
        and(a!isNotNullOrEmpty(fv!item.costSAR),
            todecimal(fv!item.costSAR) <= 0),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "costSAR", message: "Cost must be a positive number")),
        local!rowErrors),

      /* Category valid check */
      local!rowErrors: if(
        and(a!isNotNullOrEmpty(fv!item.courseCategory),
            not(contains(local!validCategories, fv!item.courseCategory))),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "courseCategory", message: "Invalid category")),
        local!rowErrors),

      /* Date range check */
      local!rowErrors: if(
        and(a!isNotNullOrEmpty(fv!item.startDate),
            a!isNotNullOrEmpty(fv!item.endDate),
            todate(fv!item.endDate) < todate(fv!item.startDate)),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "endDate",
          message: "End Date must be on or after Start Date")),
        local!rowErrors),

      /* Duplicate code check (against DB) */
      local!rowErrors: if(
        and(a!isNotNullOrEmpty(fv!item.courseCode),
            rule!ALJHITCL_courseCodeExists(fv!item.courseCode)),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "courseCode",
          message: concat("Course Code '", fv!item.courseCode,
                          "' already exists"))),
        local!rowErrors),

      /* Return errors or mark as valid */
      if(length(local!rowErrors) > 0,
        local!rowErrors,
        a!map(valid: true, data: fv!item)
      )
    )
  )
  /* Caller separates valid rows from error rows */
)
```

### 6.13 ALJHITCL_getRequestsByStatus

```sail
/* Rule: ALJHITCL_getRequestsByStatus */
/* Inputs: ri!status (Text), ri!userId (Text - optional) */
/* Returns: List of Records */

a!queryRecordType(
  recordType: recordType!ALJHITCL_RegistrationRequest,
  fields: {
    recordType!ALJHITCL_RegistrationRequest.fields.requestId,
    recordType!ALJHITCL_RegistrationRequest.fields.requestTitle,
    recordType!ALJHITCL_RegistrationRequest.fields.requestedBy,
    recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
    recordType!ALJHITCL_RegistrationRequest.fields.status,
    recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.courseName,
    recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.costSAR
  },
  filters: a!queryLogicalExpression(
    operator: "AND",
    filters: {
      a!queryFilter(
        field: recordType!ALJHITCL_RegistrationRequest.fields.status,
        operator: "=",
        value: ri!status,
        isValid: a!isNotNullOrEmpty(ri!status)
      ),
      a!queryFilter(
        field: recordType!ALJHITCL_RegistrationRequest.fields.requestedBy,
        operator: "=",
        value: ri!userId,
        isValid: a!isNotNullOrEmpty(ri!userId)
      )
    }
  ),
  pagingInfo: a!pagingInfo(
    startIndex: 1,
    batchSize: 100,
    sort: a!sortInfo(
      field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
      ascending: false
    )
  )
).data
```

---

## 7. Security Configuration

### 7.1 Security Groups

| Group | Type | Purpose | Default Members |
|-------|------|---------|-----------------|
| `ALJHITCL_Admins` | Custom | Full admin access: course management, all records, reports, config | ALJHITCL Admin staff |
| `ALJHITCL_Users` | Custom | Submit registrations, view own records | All ALJ Associates |
| `ALJHITCL_Approvers` | Custom | Review and act on approval tasks | Managers, Finance staff |
| `ALJHITCL_Viewers` | Custom | Read-only access to reports and records | HR, Leadership |

### 7.2 Object Security

| Object | ALJHITCL_Admins | ALJHITCL_Users | ALJHITCL_Approvers | ALJHITCL_Viewers |
|--------|-----------------|----------------|---------------------|-------------------|
| Application | Administrator | Viewer | Viewer | Viewer |
| RT: TrainingCourse | Administrator | Viewer | Viewer | Viewer |
| RT: RegistrationRequest | Administrator | Viewer | Viewer | Viewer |
| RT: ApproverDetail | Administrator | Viewer | Viewer | Viewer |
| RT: RequestDocument | Administrator | Viewer | Viewer | Viewer |
| RT: RequestHistory | Administrator | Viewer | Viewer | Viewer |
| PM: CourseRegistrationWorkflow | Administrator | Initiator | Viewer | — |
| PM: AdditionalActionsSubProcess | Administrator | — | — | — |
| PM: BulkCourseUpload | Administrator | — | — | — |
| PM: TerminateRequest | Administrator | Initiator | — | — |
| All Interfaces | Administrator | Viewer | Viewer | Viewer |
| All Expression Rules | Administrator | Viewer | Viewer | Viewer |

### 7.3 Record-Level Security

**ALJHITCL_TrainingCourse:**
- ALJHITCL_Users: `status = "Active"` (only see active courses)
- ALJHITCL_Admins: No filter (see all)
- ALJHITCL_Viewers: No filter (see all)

**ALJHITCL_RegistrationRequest:**
- ALJHITCL_Users: `requestedBy = loggedInUser()` (own records only)
- ALJHITCL_Approvers: Records where `loggedInUser()` appears in ApproverDetail.approverUser for that request
- ALJHITCL_Admins: No filter (see all)
- ALJHITCL_Viewers: No filter (see all, read-only)

---

## 8. Constants

| Constant Name | Type | Value | Description |
|---------------|------|-------|-------------|
| `ALJHITCL_REMINDER_DAYS` | Number (Integer) | 1 | Days before sending approval reminder email |
| `ALJHITCL_MAX_COMMENT_LENGTH` | Number (Integer) | 2000 | Maximum characters for comments fields |
| `ALJHITCL_DEFAULT_APPROVAL_DAYS` | Number (Integer) | 1 | Default number of days per approver |
| `ALJHITCL_REQUEST_ID_PREFIX` | Text | "CR" | Prefix for auto-generated request IDs |
| `ALJHITCL_SITE_URL` | Text | "eapproval.alj.com" | Base URL for email links |
| `ALJHITCL_BULK_UPLOAD_TEMPLATE` | Document | (reference) | Excel template for bulk course upload |
| `ALJHITCL_USER_GUIDE_URL` | Text | (URL) | User guide video link |
| `ALJHITCL_DEFAULT_MANAGER` | Text | (username) | Fallback manager if hierarchy resolution fails |
| `ALJHITCL_ADMIN_GROUP` | Group | (reference) | ALJHITCL_Admins group reference |
| `ALJHITCL_USERS_GROUP` | Group | (reference) | ALJHITCL_Users group reference |

---

## 9. Test Case Mapping

| Module (Test Cases) | Components Covered |
|---------------------|-------------------|
| TC-001 to TC-012: Course Catalog Management | RT1, IF4, IF5, PM3, ER3/ER4/ER8/ER9/ER12 |
| TC-013 to TC-025: Registration Request | RT2, IF1, PM1 (start), ER1/ER2/ER3/ER10/ER11 |
| TC-026 to TC-033: L1 Approval (Direct Manager) | IF2, PM1 (Level 1 branch), ER5/ER6/ER7 |
| TC-034 to TC-037: L2 Approval (Finance) | IF2, PM1 (Level 2 branch), ER5/ER6 |
| TC-038 to TC-045: Additional Actions | IF3, PM2 (all 5 branches) |
| TC-046 to TC-047: Reassign & Delegation | IF2 (Reassign header), PM2 (ReAssign branch) |
| TC-048 to TC-053: Notifications & Reminders | PM1/PM2 (Send Email nodes), PM4 (boundary timer) |
| TC-054 to TC-056: Terminate Request | PM5, RT2 Related Action |
| TC-057 to TC-062: Records & Reports | IF6, RT1/RT2 Record Views |
| TC-063 to TC-066: Security & Access Control | Security Groups, Record-Level Security |
| TC-067 to TC-074: End-to-End Scenarios | Full stack — all components integrated |
| TC-075 to TC-078: Performance & Edge Cases | Data Sync config, query optimization, field validations |

---

## 10. Email Templates

### 10.1 Request Submitted (to Direct Manager)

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

### 10.2 Approved at Level 1 (to Finance Approver)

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

### 10.3 Final Approval (to Requester)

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

### 10.4 Rejected (to Requester)

```
Subject: Rejected: [requestTitle]
Body:
  Dear [requesterName],

  Your course registration request has been rejected.

  Request ID: [requestId]
  Rejected By: [approverName] at Level [level]
  Reason: [comments]
```

### 10.5 Reminder (to Approver)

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

*Generated from PRD-ALJHITCL-Course-Registration.md (CR-3269) and ALJHITCL_Test_Cases_CR3269.xlsx*
*Appian Skills Used: appian-records, appian-process-modeling, appian-sail, appian-expressions, appian-security*
