# ALJHITCL Course Registration Application — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a complete Appian 25.4 application for ALJHITCL Course Registration with 2-level approval workflow, course catalog management, and records-first architecture.

**Architecture:** Records-first Appian 25.4 application with 5 Record Types (Data Sync enabled), 5 Process Models for the approval workflow, 6 SAIL interfaces mirroring the Decision Making Application pattern, 14 expression rules, and 4 security groups. All database-backed with MariaDB.

**Tech Stack:** Appian 25.4, MariaDB, SAIL, Record Types with Data Sync, Process Modeler, Smart Services

**Spec:** `docs/superpowers/specs/2026-04-05-aljhitcl-course-registration-design.md`

**Test Cases:** `ALJHITCL_Test_Cases_CR3269.xlsx` (78 test cases across 12 modules)

---

## File Structure

Since Appian is a low-code platform, "files" are Appian Designer objects. This plan produces copy-paste-ready pseudo-code files organized by object type that an Appian developer implements directly in Appian Designer.

```
src/
├── database/
│   └── ALJHITCL_DDL_Schema.sql              — All 5 table CREATE statements
│
├── record-types/
│   ├── ALJHITCL_TrainingCourse.md            — RT1 config + relationships + security
│   ├── ALJHITCL_RegistrationRequest.md       — RT2 config + relationships + security + actions
│   ├── ALJHITCL_ApproverDetail.md            — RT3 config
│   ├── ALJHITCL_RequestDocument.md           — RT4 config
│   └── ALJHITCL_RequestHistory.md            — RT5 config
│
├── expression-rules/
│   ├── ALJHITCL_getDirectManager.md          — ER1: Resolve manager from org hierarchy
│   ├── ALJHITCL_generateRequestId.md         — ER2: Auto-generate CR-YYYYMMDD-NNNN
│   ├── ALJHITCL_getActiveCourses.md          — ER3: Query active courses
│   ├── ALJHITCL_getCourseById.md             — ER4: Single course lookup
│   ├─�� ALJHITCL_getApproverDetails.md        — ER5: Primary approvers for request
│   ├── ALJHITCL_getAdditionalApprovers.md    — ER6: Prior approvers for request
│   ├── ALJHITCL_calculateApprovalDays.md     — ER7: Sum approval days
│   ├── ALJHITCL_getUserDisplayName.md        — ER8: Username → full name
│   ├── ALJHITCL_courseCodeExists.md           — ER9: Duplicate check
│   ├── ALJHITCL_suggestUsers.md              — ER10: User picker suggest function
│   ├── ALJHITCL_getSBUTemplate.md            — ER11: Department → template lookup
│   ├── ALJHITCL_validateExcelUpload.md       — ER12: Bulk upload row validation
│   ���── ALJHITCL_getRequestsByStatus.md       — ER13: Filter requests by status
│   └── ALJHITCL_getRequestHistory.md         — ER14: Request history query
│
├── interfaces/
│   ├── ALJHITCL_CourseRegistrationForm.md     — IF1: Registration submit form
│   ├── ALJHITCL_ApprovalTaskForm.md           — IF2: Approval task form
│   ├── ALJHITCL_AdditionalActionsForm.md      — IF3: Additional actions dialog
│   ├── ALJHITCL_AdminAddEditCourseForm.md     — IF4: Admin course CRUD
│   ├── ALJHITCL_BulkUploadForm.md             — IF5: Bulk Excel upload
│   └── ALJHITCL_RecordSummaryDashboard.md     — IF6: Records grid + filters
│
├── process-models/
│   ├── ALJHITCL_CourseRegistrationWorkflow.md — PM1: Main 2-level approval workflow
│   ├── ALJHITCL_AdditionalActionsSubProcess.md— PM2: 5 additional actions subprocess
│   ├── ALJHITCL_BulkCourseUpload.md           — PM3: Excel parse + validate + insert
│   ├── ALJHITCL_ReminderTimer.md              — PM4: Boundary timer reminder logic
│   └── ALJHITCL_TerminateRequest.md           — PM5: Requester cancellation
│
├── security/
│   └── ALJHITCL_SecurityConfig.md             — Groups, object security, record-level security
│
├── constants/
│   └── ALJHITCL_Constants.md                  — All 10 constants
│
└── email-templates/
    └��─ ALJHITCL_EmailTemplates.md             — All 5 email templates
```

---

## Phase 1: Foundation (Database + Security + Constants)

### Task 1: Create Database Schema

**Files:**
- Create: `src/database/ALJHITCL_DDL_Schema.sql`

- [ ] **Step 1: Create the DDL script file with all 5 tables**

```sql
-- ============================================================
-- ALJHITCL Course Registration - Database Schema
-- Target: MariaDB (Appian 25.4)
-- Run in: Appian Admin Console > Data Source > Execute DDL
-- ============================================================

-- Table 1: Training Course Catalog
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

-- Table 2: Registration Request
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

-- Table 3: Approver Detail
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

-- Table 4: Request Document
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

-- Table 5: Request History (Audit Trail)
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

- [ ] **Step 2: Verify DDL by reviewing table creation order**

Run the DDL script mentally or in a test DB to confirm:
1. `ALJHITCL_TrainingCourse` created first (no FK dependencies)
2. `ALJHITCL_RegistrationRequest` created second (FK to TrainingCourse)
3. `ALJHITCL_ApproverDetail` created third (FK to RegistrationRequest + self-ref)
4. `ALJHITCL_RequestDocument` created fourth (FK to RegistrationRequest)
5. `ALJHITCL_RequestHistory` created fifth (FK to RegistrationRequest)

Expected: All 5 tables created successfully with no FK errors.

- [ ] **Step 3: Commit**

```
feat: add DDL schema for 5 ALJHITCL database tables
```

---

### Task 2: Create Security Groups Configuration

**Files:**
- Create: `src/security/ALJHITCL_SecurityConfig.md`

- [ ] **Step 1: Write the security group configuration document**

```markdown
# ALJHITCL Security Configuration

## Appian Designer Steps

### Step 1: Create Security Groups

Navigate to: Appian Designer > New > Group

#### Group 1: ALJHITCL_Admins
- Name: ALJHITCL_Admins
- Description: Full admin access to ALJHITCL Course Registration app.
  Manages course catalog, views all records/reports, configures application.
- Group Type: Custom
- Parent Group: (Application root group)
- Default Members: ALJHITCL Admin staff usernames

#### Group 2: ALJHITCL_Users
- Name: ALJHITCL_Users
- Description: ALJ Associates who can submit course registration requests
  and view their own request records.
- Group Type: Custom
- Parent Group: (Application root group)
- Default Members: All ALJ Associates

#### Group 3: ALJHITCL_Approvers
- Name: ALJHITCL_Approvers
- Description: Managers and Finance staff who review and act on approval tasks.
  Can view requests assigned to them.
- Group Type: Custom
- Parent Group: (Application root group)
- Default Members: Management + Finance staff

#### Group 4: ALJHITCL_Viewers
- Name: ALJHITCL_Viewers
- Description: HR and Leadership with read-only access to all records and reports.
- Group Type: Custom
- Parent Group: (Application root group)
- Default Members: HR, Leadership

### Step 2: Configure Application Security

Navigate to: Application > Security

| Role | Group |
|------|-------|
| Administrator | ALJHITCL_Admins |
| Editor | (Developers only — not end users) |
| Viewer | ALJHITCL_Users, ALJHITCL_Approvers, ALJHITCL_Viewers |

### Step 3: Object Security (applied per object in later tasks)

| Object Type | ALJHITCL_Admins | ALJHITCL_Users | ALJHITCL_Approvers | ALJHITCL_Viewers |
|-------------|-----------------|----------------|---------------------|-------------------|
| Record Types | Administrator | Viewer | Viewer | Viewer |
| Process Models (PM1, PM5) | Administrator | Initiator | Viewer | — |
| Process Models (PM2, PM3) | Administrator | — | — | — |
| Interfaces | Administrator | Viewer | Viewer | Viewer |
| Expression Rules | Administrator | Viewer | Viewer | Viewer |
| Constants | Administrator | Viewer | Viewer | Viewer |

### Step 4: Record-Level Security (configured on each Record Type)

#### ALJHITCL_TrainingCourse
- ALJHITCL_Users: Source filter → `status = "Active"`
- ALJHITCL_Admins: No filter (all records)
- ALJHITCL_Viewers: No filter (all records, read-only)

#### ALJHITCL_RegistrationRequest
- ALJHITCL_Users: Source filter → `requestedBy = loggedInUser()`
- ALJHITCL_Approvers: Source filter → exists in ApproverDetail.approverUser for that request
- ALJHITCL_Admins: No filter (all records)
- ALJHITCL_Viewers: No filter (all records, read-only)
```

- [ ] **Step 2: Commit**

```
feat: add ALJHITCL security groups configuration
```

---

### Task 3: Create Constants

**Files:**
- Create: `src/constants/ALJHITCL_Constants.md`

- [ ] **Step 1: Write the constants configuration document**

```markdown
# ALJHITCL Constants

## Appian Designer Steps

Navigate to: Appian Designer > New > Constant

### Constant 1: ALJHITCL_REMINDER_DAYS
- Name: ALJHITCL_REMINDER_DAYS
- Type: Number (Integer)
- Value: 1
- Description: Number of days before sending approval reminder email.
  Used by PM1 boundary timer event.

### Constant 2: ALJHITCL_MAX_COMMENT_LENGTH
- Name: ALJHITCL_MAX_COMMENT_LENGTH
- Type: Number (Integer)
- Value: 2000
- Description: Maximum characters for all comment fields in approval
  and additional action forms.

### Constant 3: ALJHITCL_DEFAULT_APPROVAL_DAYS
- Name: ALJHITCL_DEFAULT_APPROVAL_DAYS
- Type: Number (Integer)
- Value: 1
- Description: Default number of days allocated per approver when
  creating ApproverDetail records.

### Constant 4: ALJHITCL_REQUEST_ID_PREFIX
- Name: ALJHITCL_REQUEST_ID_PREFIX
- Type: Text
- Value: "CR"
- Description: Prefix for auto-generated request IDs.
  Format: CR-YYYYMMDD-NNNN

### Constant 5: ALJHITCL_SITE_URL
- Name: ALJHITCL_SITE_URL
- Type: Text
- Value: "eapproval.alj.com"
- Description: Base URL for links in email notifications.

### Constant 6: ALJHITCL_BULK_UPLOAD_TEMPLATE
- Name: ALJHITCL_BULK_UPLOAD_TEMPLATE
- Type: Document
- Value: (Upload the Excel template to Appian and reference it)
- Description: Excel template document for bulk course upload.
  Template columns: courseCode, courseName, courseDescription,
  trainingProvider, courseCategory, durationValue, durationUnit,
  costSAR, startDate, endDate, location, maxCapacity

### Constant 7: ALJHITCL_USER_GUIDE_URL
- Name: ALJHITCL_USER_GUIDE_URL
- Type: Text
- Value: (URL to user guide video — set during deployment)
- Description: URL for the "Play User Guide" link on the approval form.

### Constant 8: ALJHITCL_DEFAULT_MANAGER
- Name: ALJHITCL_DEFAULT_MANAGER
- Type: Text
- Value: (Fallback manager username — set during deployment)
- Description: Fallback manager username if org hierarchy resolution fails.

### Constant 9: ALJHITCL_ADMIN_GROUP
- Name: ALJHITCL_ADMIN_GROUP
- Type: Group
- Value: (Reference to ALJHITCL_Admins group created in Task 2)
- Description: Reference to the ALJHITCL Admin security group.

### Constant 10: ALJHITCL_USERS_GROUP
- Name: ALJHITCL_USERS_GROUP
- Type: Group
- Value: (Reference to ALJHITCL_Users group created in Task 2)
- Description: Reference to the ALJHITCL Users security group.
```

- [ ] **Step 2: Create the Bulk Upload Excel Template**

Create an `.xlsx` file with the following headers in Row 1:

| A | B | C | D | E | F | G | H | I | J | K |
|---|---|---|---|---|---|---|---|---|---|---|
| courseCode | courseName | courseDescription | trainingProvider | courseCategory | durationValue | durationUnit | costSAR | startDate | endDate | location | maxCapacity |

Save as `ALJHITCL_BulkUploadTemplate.xlsx` and upload to Appian document management. Reference it in `ALJHITCL_BULK_UPLOAD_TEMPLATE` constant.

- [ ] **Step 3: Commit**

```
feat: add ALJHITCL constants and bulk upload template
```

---

## Phase 2: Record Types + Expression Rules

### Task 4: Create Record Types with Data Sync

**Files:**
- Create: `src/record-types/ALJHITCL_TrainingCourse.md`
- Create: `src/record-types/ALJHITCL_RegistrationRequest.md`
- Create: `src/record-types/ALJHITCL_ApproverDetail.md`
- Create: `src/record-types/ALJHITCL_RequestDocument.md`
- Create: `src/record-types/ALJHITCL_RequestHistory.md`

- [ ] **Step 1: Create RT1 — ALJHITCL_TrainingCourse**

```markdown
# Record Type: ALJHITCL_TrainingCourse

## Appian Designer Steps

Navigate to: Appian Designer > New > Record Type

### Basic Configuration
- Name: ALJHITCL_TrainingCourse
- Display Name (Singular): Training Course
- Display Name (Plural): Training Courses
- Description: Training course catalog managed by ALJHITCL administrators.

### Data Source
- Source Type: Database
- Data Source: (Select your Appian data source)
- Table: ALJHITCL_TrainingCourse
- Primary Key Field: id
- Data Sync: ENABLED

### Source Fields (auto-mapped from table)
All 18 columns from DDL are auto-mapped as source fields.

### Custom Fields
None required for this record type.

### Record List
- Default Sort: courseName ASC
- Columns: courseCode, courseName, trainingProvider, courseCategory,
           costSAR, status

### Record Views
- Summary View: Card showing courseName, provider, category, cost, status
- Detail View: Full record detail with all fields

### Record Actions
1. "Add Course" — Record Action (form-backed using IF4)
   - Form: ALJHITCL_AdminAddEditCourseForm (ri!course = null)
   - Visibility: ALJHITCL_Admins only
2. "Edit Course" — Related Action (form-backed using IF4)
   - Form: ALJHITCL_AdminAddEditCourseForm (ri!course = record data)
   - Visibility: ALJHITCL_Admins only
3. "Bulk Upload" — Record Action (process-backed via PM3)
   - Form: ALJHITCL_BulkUploadForm
   - Visibility: ALJHITCL_Admins only

### Record-Level Security
- ALJHITCL_Admins: No filter (see all)
- ALJHITCL_Users: Source filter → status = "Active"
- ALJHITCL_Viewers: No filter (see all, inherits Viewer object security)

### Object Security
- ALJHITCL_Admins: Administrator
- ALJHITCL_Users: Viewer
- ALJHITCL_Approvers: Viewer
- ALJHITCL_Viewers: Viewer
```

- [ ] **Step 2: Create RT2 — ALJHITCL_RegistrationRequest**

```markdown
# Record Type: ALJHITCL_RegistrationRequest

## Appian Designer Steps

### Basic Configuration
- Name: ALJHITCL_RegistrationRequest
- Display Name (Singular): Registration Request
- Display Name (Plural): Registration Requests
- Table: ALJHITCL_RegistrationRequest
- Primary Key: id
- Data Sync: ENABLED

### Relationships
1. course (Many-to-One)
   - Related Record Type: ALJHITCL_TrainingCourse
   - Relationship: This record's courseId = TrainingCourse.id
   - Common Fields: courseName, courseCode, trainingProvider, costSAR,
                     durationValue, durationUnit, startDate, endDate, location

2. approverDetails (One-to-Many)
   - Related Record Type: ALJHITCL_ApproverDetail
   - Relationship: This record's id = ApproverDetail.requestId

3. documents (One-to-Many)
   - Related Record Type: ALJHITCL_RequestDocument
   - Relationship: This record's id = RequestDocument.requestId

4. history (One-to-Many)
   - Related Record Type: ALJHITCL_RequestHistory
   - Relationship: This record's id = RequestHistory.requestId

### Record List (used by IF6)
- Default Sort: submittedOn DESC
- Columns: requestId (link), requestTitle, requestedBy, course.courseName,
           course.costSAR, submittedOn, status
- User Filter: status dropdown, date range, course picker

### Record Actions
1. "Submit Registration" — Record Action (process-backed via PM1)
   - Form: ALJHITCL_CourseRegistrationForm (IF1)
   - Visibility: ALJHITCL_Users
2. "Terminate Request" — Related Action (process-backed via PM5)
   - Visibility: Only visible when:
     a) loggedInUser() = record.requestedBy
     b) record.status IN ("Pending Approval", "Returned")

### Record-Level Security
- ALJHITCL_Users: requestedBy = loggedInUser()
- ALJHITCL_Approvers: Records where loggedInUser() appears in
  ApproverDetail.approverUser (requires security rule expression)
- ALJHITCL_Admins: No filter
- ALJHITCL_Viewers: No filter
```

- [ ] **Step 3: Create RT3 — ALJHITCL_ApproverDetail**

```markdown
# Record Type: ALJHITCL_ApproverDetail

## Appian Designer Steps

### Basic Configuration
- Name: ALJHITCL_ApproverDetail
- Display Name: Approver Detail
- Table: ALJHITCL_ApproverDetail
- Primary Key: id
- Data Sync: ENABLED

### Relationships
1. request (Many-to-One)
   - Related Record Type: ALJHITCL_RegistrationRequest
   - Relationship: This record's requestId = RegistrationRequest.id

2. parentApprover (Many-to-One, self-referencing)
   - Related Record Type: ALJHITCL_ApproverDetail
   - Relationship: This record's parentApproverId = ApproverDetail.id
   - Purpose: Links prior approvers to the approver who requested them

### Object Security
- Same pattern as RT2
```

- [ ] **Step 4: Create RT4 — ALJHITCL_RequestDocument**

```markdown
# Record Type: ALJHITCL_RequestDocument

## Appian Designer Steps

### Basic Configuration
- Name: ALJHITCL_RequestDocument
- Display Name: Request Document
- Table: ALJHITCL_RequestDocument
- Primary Key: id
- Data Sync: ENABLED

### Relationships
1. request (Many-to-One)
   - Related Record Type: ALJHITCL_RegistrationRequest
   - Relationship: requestId = RegistrationRequest.id
```

- [ ] **Step 5: Create RT5 — ALJHITCL_RequestHistory**

```markdown
# Record Type: ALJHITCL_RequestHistory

## Appian Designer Steps

### Basic Configuration
- Name: ALJHITCL_RequestHistory
- Display Name: Request History
- Table: ALJHITCL_RequestHistory
- Primary Key: id
- Data Sync: ENABLED

### Relationships
1. request (Many-to-One)
   - Related Record Type: ALJHITCL_RegistrationRequest
   - Relationship: requestId = RegistrationRequest.id
```

- [ ] **Step 6: Verify all 5 Record Types sync successfully**

In Appian Designer, for each Record Type:
1. Open the Record Type
2. Go to "Data Sync" tab
3. Click "Sync Now"
4. Verify status shows "Synced" with 0 errors
5. Verify all source fields are mapped correctly
6. Verify relationships show correct cardinality

Expected: All 5 Record Types synced with no errors.

- [ ] **Step 7: Commit**

```
feat: add 5 ALJHITCL Record Types with Data Sync and relationships
```

---

### Task 5: Create Utility Expression Rules (ER1, ER8, ER9, ER10, ER11)

**Files:**
- Create: `src/expression-rules/ALJHITCL_getDirectManager.md`
- Create: `src/expression-rules/ALJHITCL_getUserDisplayName.md`
- Create: `src/expression-rules/ALJHITCL_courseCodeExists.md`
- Create: `src/expression-rules/ALJHITCL_suggestUsers.md`
- Create: `src/expression-rules/ALJHITCL_getSBUTemplate.md`

These are foundational rules used by multiple interfaces and process models. Build them first so dependent objects can reference them.

- [ ] **Step 1: Create ER1 — ALJHITCL_getDirectManager**

```markdown
# Expression Rule: ALJHITCL_getDirectManager

## Appian Designer Steps
Navigate to: Appian Designer > New > Expression Rule

- Name: ALJHITCL_getDirectManager
- Description: Resolves the direct manager for a given user from
  the Appian org hierarchy. Returns fallback if hierarchy is empty.

### Rule Inputs
| Name | Type | Required |
|------|------|----------|
| userId | Text | Yes |

### Definition
```

```sail
if(
  a!isNullOrEmpty(ri!userId),
  cons!ALJHITCL_DEFAULT_MANAGER,
  a!localVariables(
    local!manager: supervisor(touser(ri!userId), true),
    if(
      a!isNotNullOrEmpty(local!manager),
      tostring(local!manager),
      cons!ALJHITCL_DEFAULT_MANAGER
    )
  )
)
```

```markdown
### Test Cases
| Input | Expected Output |
|-------|----------------|
| Valid user with manager | Manager's username |
| Valid user without manager | cons!ALJHITCL_DEFAULT_MANAGER value |
| null | cons!ALJHITCL_DEFAULT_MANAGER value |
| "" (empty) | cons!ALJHITCL_DEFAULT_MANAGER value |
```

- [ ] **Step 2: Create ER8 — ALJHITCL_getUserDisplayName**

```markdown
# Expression Rule: ALJHITCL_getUserDisplayName

- Name: ALJHITCL_getUserDisplayName
- Description: Converts a username to "FirstName LastName" display format.

### Rule Inputs
| Name | Type | Required |
|------|------|----------|
| username | Text | Yes |

### Definition
```

```sail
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

```markdown
### Test Cases
| Input | Expected Output |
|-------|----------------|
| "john.doe" | "John Doe" |
| null | "" |
| "" | "" |
```

- [ ] **Step 3: Create ER9 — ALJHITCL_courseCodeExists**

```markdown
# Expression Rule: ALJHITCL_courseCodeExists

- Name: ALJHITCL_courseCodeExists
- Description: Checks if a course code already exists in the catalog.
  Used by IF4 validation and ER12 bulk upload validation.

### Rule Inputs
| Name | Type | Required |
|------|------|----------|
| code | Text | Yes |

### Definition
```

```sail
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

```markdown
### Test Cases
| Input | Expected Output |
|-------|----------------|
| "TRN-001" (exists) | true |
| "TRN-999" (not exists) | false |
| null | false |
| "" | false |

Covers: TC-003 (duplicate course code validation)
```

- [ ] **Step 4: Create ER10 — ALJHITCL_suggestUsers**

```markdown
# Expression Rule: ALJHITCL_suggestUsers

- Name: ALJHITCL_suggestUsers
- Description: Suggest function for user picker fields.
  Returns matching users for typeahead search.

### Rule Inputs
| Name | Type | Required |
|------|------|----------|
| search | Text | Yes |

### Definition
```

```sail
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

- [ ] **Step 5: Create ER11 — ALJHITCL_getSBUTemplate**

```markdown
# Expression Rule: ALJHITCL_getSBUTemplate

- Name: ALJHITCL_getSBUTemplate
- Description: Resolves user's department to SBU template code.
  Returns "ALJM" as default.

### Rule Inputs
| Name | Type | Required |
|------|------|----------|
| userId | Text | Yes |

### Definition
```

```sail
a!localVariables(
  local!department: user(touser(ri!userId), "department"),
  if(
    a!isNullOrEmpty(local!department),
    "ALJM",
    /* Extend this mapping as department→template rules are defined */
    "ALJM"
  )
)
```

- [ ] **Step 6: Test all 5 utility rules in Appian expression editor**

For each rule, open it in Appian Designer and click "Test Rule":
1. `ALJHITCL_getDirectManager("your.username")` → returns a manager username
2. `ALJHITCL_getUserDisplayName("your.username")` → returns "First Last"
3. `ALJHITCL_courseCodeExists("NONEXISTENT")` → returns `false`
4. `ALJHITCL_suggestUsers("john")` → returns list of matching users
5. `ALJHITCL_getSBUTemplate("your.username")` �� returns "ALJM"

Expected: All return correct values with no errors.

- [ ] **Step 7: Commit**

```
feat: add 5 utility expression rules (manager, display name, course check, user suggest, SBU template)
```

---

### Task 6: Create Query Expression Rules (ER2–ER7, ER12–ER14)

**Files:**
- Create: `src/expression-rules/ALJHITCL_generateRequestId.md`
- Create: `src/expression-rules/ALJHITCL_getActiveCourses.md`
- Create: `src/expression-rules/ALJHITCL_getCourseById.md`
- Create: `src/expression-rules/ALJHITCL_getApproverDetails.md`
- Create: `src/expression-rules/ALJHITCL_getAdditionalApprovers.md`
- Create: `src/expression-rules/ALJHITCL_calculateApprovalDays.md`
- Create: `src/expression-rules/ALJHITCL_validateExcelUpload.md`
- Create: `src/expression-rules/ALJHITCL_getRequestsByStatus.md`
- Create: `src/expression-rules/ALJHITCL_getRequestHistory.md`

- [ ] **Step 1: Create ER2 — ALJHITCL_generateRequestId**

```sail
/* Rule: ALJHITCL_generateRequestId */
/* Inputs: none */
/* Returns: Text — e.g., "CR-20260405-0001" */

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

Test: Call in expression editor → should return e.g., `"CR-20260405-0001"`.
Covers: TC-013 (unique Request ID generation)

- [ ] **Step 2: Create ER3 — ALJHITCL_getActiveCourses**

```sail
/* Rule: ALJHITCL_getActiveCourses */
/* Inputs: none */
/* Returns: List of Records (active courses sorted by name) */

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

Test: Insert a test course with status "Active" → rule returns it. Insert one with "Inactive" → rule does NOT return it.
Covers: TC-007 (deactivated courses hidden from selection)

- [ ] **Step 3: Create ER4 �� ALJHITCL_getCourseById**

```sail
/* Rule: ALJHITCL_getCourseById */
/* Input: ri!courseId (Number) */
/* Returns: Record (single course) or null */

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

- [ ] **Step 4: Create ER5 — ALJHITCL_getApproverDetails**

```sail
/* Rule: ALJHITCL_getApproverDetails */
/* Input: ri!requestId (Number) */
/* Returns: List of Records (primary approvers sorted by sequence) */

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

Covers: TC-031 (approver details table display)

- [ ] **Step 5: Create ER6 — ALJHITCL_getAdditionalApprovers**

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

- [ ] **Step 6: Create ER7 — ALJHITCL_calculateApprovalDays**

```sail
/* Rule: ALJHITCL_calculateApprovalDays */
/* Input: ri!requestId (Number) */
/* Returns: Number (total approval days across primary approvers) */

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

Covers: TC-032 (approval days warning)

- [ ] **Step 7: Create ER12 — ALJHITCL_validateExcelUpload**

```sail
/* Rule: ALJHITCL_validateExcelUpload */
/* Input: ri!rows (List of Map — parsed Excel rows) */
/* Returns: List of Maps — error entries with rowNumber, field, message */
/*          Empty list = all rows valid */

a!localVariables(
  local!validCategories: {"Technical","Soft Skills","Compliance",
                          "Leadership","Other"},
  local!allErrors: {},

  a!flatten(
    a!forEach(
      items: ri!rows,
      expression: a!localVariables(
        local!rowNum: fv!index + 1,
        local!rowErrors: {},

        /* courseCode required */
        local!rowErrors: if(a!isNullOrEmpty(fv!item.courseCode),
          append(local!rowErrors, a!map(rowNumber: local!rowNum,
            field: "courseCode", message: "Course Code is required")),
          local!rowErrors),

        /* courseName required */
        local!rowErrors: if(a!isNullOrEmpty(fv!item.courseName),
          append(local!rowErrors, a!map(rowNumber: local!rowNum,
            field: "courseName", message: "Course Name is required")),
          local!rowErrors),

        /* trainingProvider required */
        local!rowErrors: if(a!isNullOrEmpty(fv!item.trainingProvider),
          append(local!rowErrors, a!map(rowNumber: local!rowNum,
            field: "trainingProvider",
            message: "Training Provider is required")),
          local!rowErrors),

        /* costSAR positive */
        local!rowErrors: if(
          and(a!isNotNullOrEmpty(fv!item.costSAR),
              todecimal(fv!item.costSAR) <= 0),
          append(local!rowErrors, a!map(rowNumber: local!rowNum,
            field: "costSAR",
            message: "Cost must be a positive number")),
          local!rowErrors),

        /* costSAR required */
        local!rowErrors: if(a!isNullOrEmpty(fv!item.costSAR),
          append(local!rowErrors, a!map(rowNumber: local!rowNum,
            field: "costSAR", message: "Cost is required")),
          local!rowErrors),

        /* courseCategory valid */
        local!rowErrors: if(
          and(a!isNotNullOrEmpty(fv!item.courseCategory),
              not(contains(local!validCategories, fv!item.courseCategory))),
          append(local!rowErrors, a!map(rowNumber: local!rowNum,
            field: "courseCategory",
            message: concat("Invalid category. Must be one of: ",
                            joinarray(local!validCategories, ", ")))),
          local!rowErrors),

        /* endDate >= startDate */
        local!rowErrors: if(
          and(a!isNotNullOrEmpty(fv!item.startDate),
              a!isNotNullOrEmpty(fv!item.endDate),
              todate(fv!item.endDate) < todate(fv!item.startDate)),
          append(local!rowErrors, a!map(rowNumber: local!rowNum,
            field: "endDate",
            message: "End Date must be on or after Start Date")),
          local!rowErrors),

        /* courseCode duplicate in DB */
        local!rowErrors: if(
          and(a!isNotNullOrEmpty(fv!item.courseCode),
              rule!ALJHITCL_courseCodeExists(fv!item.courseCode)),
          append(local!rowErrors, a!map(rowNumber: local!rowNum,
            field: "courseCode",
            message: concat("Course Code '", fv!item.courseCode,
                            "' already exists in catalog"))),
          local!rowErrors),

        local!rowErrors
      )
    )
  )
)
```

Covers: TC-009 (row-level errors), TC-010 (missing columns), TC-004/TC-005 (date/cost validation)

- [ ] **Step 8: Create ER13 — ALJHITCL_getRequestsByStatus**

```sail
/* Rule: ALJHITCL_getRequestsByStatus */
/* Inputs: ri!status (Text, optional), ri!userId (Text, optional) */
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

- [ ] **Step 9: Create ER14 — ALJHITCL_getRequestHistory**

```sail
/* Rule: ALJHITCL_getRequestHistory */
/* Input: ri!requestId (Number) */
/* Returns: Query result with pagination for grid display */

a!queryRecordType(
  recordType: recordType!ALJHITCL_RequestHistory,
  filters: a!queryFilter(
    field: recordType!ALJHITCL_RequestHistory.fields.requestId,
    operator: "=",
    value: ri!requestId
  ),
  pagingInfo: a!pagingInfo(
    startIndex: 1,
    batchSize: 10,
    sort: a!sortInfo(
      field: recordType!ALJHITCL_RequestHistory.fields.actionedOn,
      ascending: false
    )
  )
)
```

Covers: TC-062 (request history pagination — batchSize: 10)

- [ ] **Step 10: Test all query expression rules**

In Appian expression editor, test each rule:
1. `ALJHITCL_generateRequestId()` → returns `"CR-YYYYMMDD-0001"` format
2. `ALJHITCL_getActiveCourses()` → returns list (may be empty if no test data)
3. `ALJHITCL_getCourseById(1)` → returns course record or null
4. `ALJHITCL_getApproverDetails(1)` → returns list (empty if no test data)
5. `ALJHITCL_getAdditionalApprovers(1)` → returns list (empty)
6. `ALJHITCL_calculateApprovalDays(1)` → returns number or null
7. `ALJHITCL_validateExcelUpload({})` → returns empty list (no errors for empty input)
8. `ALJHITCL_getRequestsByStatus("Pending Approval", null)` → returns list
9. `ALJHITCL_getRequestHistory(1)` → returns query result

Expected: All rules execute without errors.

- [ ] **Step 11: Commit**

```
feat: add 9 query expression rules (request ID, courses, approvers, validation, history)
```

---

## Phase 3: Course Catalog Management (Admin Module)

### Task 7: Build Admin Add/Edit Course Form (IF4)

**Files:**
- Create: `src/interfaces/ALJHITCL_AdminAddEditCourseForm.md`

- [ ] **Step 1: Create the interface in Appian Designer**

Navigate to: Appian Designer > New > Interface
Name: `ALJHITCL_AdminAddEditCourseForm`

Rule Inputs:
| Name | Type | Required |
|------|------|----------|
| course | Map | No (null = new course, populated = edit) |

Paste the full SAIL code from spec Section 5.4 (IF4). The complete code is in the design spec at `docs/superpowers/specs/2026-04-05-aljhitcl-course-registration-design.md` under section "5.4 IF4: ALJHITCL_AdminAddEditCourseForm".

Key validations to verify:
- Course Code is read-only in edit mode (`readOnly: not(local!isNew)`)
- Course Code uniqueness check via `rule!ALJHITCL_courseCodeExists`
- Cost must be positive (`costSAR <= 0` → error)
- End Date must be >= Start Date
- Required fields: courseCode, courseName, trainingProvider, courseCategory, costSAR, status

- [ ] **Step 2: Test the interface — add new course**

1. Open ALJHITCL_AdminAddEditCourseForm with ri!course = null
2. Fill in: Code="TRN-001", Name="Project Management", Provider="ALJ Training",
   Category="Leadership", Cost=2500, Status="Active"
3. Click SAVE
4. Verify: No validation errors, form submits

Covers: TC-001

- [ ] **Step 3: Test the interface — validation errors**

1. Leave Course Name blank → should show "Course Name is required"
2. Enter Cost = -500 → should show "Cost must be a positive number"
3. Enter Start=10 May, End=05 May → should show "End Date must be on or after Start Date"

Covers: TC-002, TC-004, TC-005

- [ ] **Step 4: Wire Add Course as Record Action on RT1**

In ALJHITCL_TrainingCourse Record Type:
1. Go to Actions tab
2. Add Record Action: "Add Course"
3. Form: ALJHITCL_AdminAddEditCourseForm (ri!course = null)
4. On Submit: Write Records smart service → insert into ALJHITCL_TrainingCourse
5. Security: ALJHITCL_Admins only

- [ ] **Step 5: Wire Edit Course as Related Action on RT1**

1. Add Related Action: "Edit Course"
2. Form: ALJHITCL_AdminAddEditCourseForm (ri!course = record data)
3. On Submit: Write Records → update existing record
4. Security: ALJHITCL_Admins only

- [ ] **Step 6: Test duplicate course code (TC-003)**

1. Create course with Code="TRN-001"
2. Try to create another with Code="TRN-001"
3. Verify: "Course Code already exists" validation error

- [ ] **Step 7: Test deactivation (TC-007)**

1. Edit TRN-001, change Status to "Inactive"
2. Save
3. Verify: Course no longer appears in `ALJHITCL_getActiveCourses()` results

- [ ] **Step 8: Commit**

```
feat: add admin Add/Edit Course form (IF4) with validations and record actions
```

---

### Task 8: Build Bulk Upload Form and Process (IF5 + PM3)

**Files:**
- Create: `src/interfaces/ALJHITCL_BulkUploadForm.md`
- Create: `src/process-models/ALJHITCL_BulkCourseUpload.md`

- [ ] **Step 1: Create IF5 — ALJHITCL_BulkUploadForm**

Navigate to: Appian Designer > New > Interface
Name: `ALJHITCL_BulkUploadForm`

Paste the full SAIL code from spec Section 5.5 (IF5).

Key elements:
- Download template link → `cons!ALJHITCL_BULK_UPLOAD_TEMPLATE`
- File upload restricted to `.xlsx` only
- Validation error grid (shown when errors exist)
- Success message (shown on success)

- [ ] **Step 2: Create PM3 — ALJHITCL_BulkCourseUpload process model**

Navigate to: Appian Designer > New > Process Model
Name: `ALJHITCL_BulkCourseUpload`

Process Variables:
| Variable | Type | Direction |
|----------|------|-----------|
| uploadedDocument | Document | Input |
| uploadedBy | Text | Input |
| validationErrors | List of Map | Internal |
| validCourses | List of Map | Internal |
| resultMessage | Text | Output |

Flow (from spec Section 4.3 PM3):

```
Start Node
  → Script Task: "Parse Excel Document"
    Activity Class: Read Excel sheet or document parsing plugin
    Parse all rows into list of maps

  → Script Task: "Validate Structure"
    Check required columns: courseCode, courseName, trainingProvider,
    courseCategory, costSAR
    If missing → set resultMessage = "Required column '[name]' is missing"
    → End Node (error path)

  → Script Task: "Validate Each Row"
    Call: rule!ALJHITCL_validateExcelUpload(rows: pv!parsedRows)
    Separate valid rows from error rows

  → XOR Gateway: "Any Errors?"
    Condition: length(pv!validationErrors) > 0

    → YES branch:
      Script Task: set pv!resultMessage = concat(
        "Upload rejected. ", length(pv!validationErrors), " error(s) found.")
      → End Node

    → NO branch:
      Write Records: Bulk insert all valid courses into
        ALJHITCL_TrainingCourse (a!forEach loop)
        Set createdBy: pv!uploadedBy, createdOn: now(), status: "Active"
      Sync Records: a!syncRecords(recordType!ALJHITCL_TrainingCourse)
      Script Task: set pv!resultMessage = concat(
        length(pv!validCourses), " courses uploaded successfully.")
      → End Node
```

- [ ] **Step 3: Wire Bulk Upload as Record Action on RT1**

1. Add Record Action: "Bulk Upload Courses"
2. Type: Process-backed → ALJHITCL_BulkCourseUpload
3. Form: ALJHITCL_BulkUploadForm
4. Security: ALJHITCL_Admins only

- [ ] **Step 4: Test valid bulk upload (TC-008)**

1. Download template
2. Fill 5 rows with valid data
3. Upload → verify "5 courses uploaded successfully"
4. Check catalog → all 5 courses present

- [ ] **Step 5: Test invalid data bulk upload (TC-009)**

1. Create Excel with 3 valid rows + 2 invalid (missing name, duplicate code)
2. Upload → verify row-level errors displayed
3. Verify no courses inserted

- [ ] **Step 6: Test missing columns (TC-010)**

1. Create Excel missing "courseCode" column
2. Upload → verify "Required column 'Course Code' is missing"

- [ ] **Step 7: Test empty file (TC-011)**

1. Upload Excel with headers only
2. Verify "No data rows found in the uploaded file"

- [ ] **Step 8: Commit**

```
feat: add bulk course upload form (IF5) and process model (PM3) with validation
```

---

## Phase 4: Registration Form

### Task 9: Build Course Registration Form (IF1)

**Files:**
- Create: `src/interfaces/ALJHITCL_CourseRegistrationForm.md`

- [ ] **Step 1: Create IF1 — ALJHITCL_CourseRegistrationForm**

Navigate to: Appian Designer > New > Interface
Name: `ALJHITCL_CourseRegistrationForm`

Paste the full SAIL code from spec Section 5.1 (IF1).

Key sections to verify after pasting:
1. **Section 1 — Registration Details:**
   - "Request For" radio (Self/Other)
   - Beneficiary picker (visible only when "Other" selected)
   - Course dropdown with search (populated from `ALJHITCL_getActiveCourses()`)
   - Course info card (visible after selection, read-only)
   - Auto-generated Request Title

2. **Section 2 — Request Details:**
   - Justification (required paragraph)
   - Risk, Alternatives, Pros, Cons (optional paragraphs)
   - Financial impact radio
   - Decision Requested, Benefit Expected, Cost/Liability Expected
   - Scope, Timeline to Implement
   - Request Type dropdown + Other Request Type (conditional)

3. **Section 3 — Documents:**
   - Memo documents upload (max 10)
   - Supporting documents upload (max 10)

4. **Section 4 — Approval Details:**
   - Direct Manager (read-only, auto-resolved)
   - Finance Approver (required picker)
   - Selected Template (read-only)
   - Department Required = "Finance" (read-only)

5. **Buttons:** SUBMIT (primary, validates), CANCEL (secondary, skips validation)

- [ ] **Step 2: Test "Request For" toggle (TC-014, TC-015)**

1. Select "Self" → beneficiary picker hidden, beneficiaryUser = loggedInUser()
2. Select "Other" → beneficiary picker appears and is required

- [ ] **Step 3: Test course selection display (TC-016)**

1. Select a course from dropdown
2. Verify course info card appears with: Code, Provider, Category, Duration, Cost, Dates, Location
3. Verify auto-generated title: "Course Registration - [Course Name] - [Your Name]"

- [ ] **Step 4: Test required field validations (TC-017, TC-018)**

1. Click SUBMIT with empty course → validation error
2. Click SUBMIT with empty justification → validation error
3. Click SUBMIT with empty finance approver → validation error

- [ ] **Step 5: Test direct manager auto-resolution (TC-019)**

1. Open form
2. Verify Direct Manager field is populated and read-only
3. Verify it matches `ALJHITCL_getDirectManager(loggedInUser())`

- [ ] **Step 6: Wire as Record Action on RT2**

In ALJHITCL_RegistrationRequest Record Type:
1. Add Record Action: "Submit Registration"
2. Type: Process-backed → ALJHITCL_CourseRegistrationWorkflow (PM1, built in Task 11)
3. Form: ALJHITCL_CourseRegistrationForm
4. On Submit mapping:
   - requestId → `rule!ALJHITCL_generateRequestId()`
   - requestTitle → auto-generated
   - requestedBy → loggedInUser()
   - directManager → `rule!ALJHITCL_getDirectManager(loggedInUser())`
   - status → "Pending Approval"
   - submittedOn → now()
5. Security: ALJHITCL_Users

- [ ] **Step 7: Commit**

```
feat: add course registration form (IF1) with course selection, approval chain, and validations
```

---

## Phase 5: Approval Workflow

### Task 10: Build Approval Task Form (IF2) and Additional Actions Form (IF3)

**Files:**
- Create: `src/interfaces/ALJHITCL_ApprovalTaskForm.md`
- Create: `src/interfaces/ALJHITCL_AdditionalActionsForm.md`

- [ ] **Step 1: Create IF2 — ALJHITCL_ApprovalTaskForm**

Navigate to: Appian Designer > New > Interface
Name: `ALJHITCL_ApprovalTaskForm`

Rule Inputs:
| Name | Type |
|------|------|
| requestId | Number (Integer) |
| approverUser | Text |
| currentLevel | Number (Integer) |

Paste the full SAIL code from spec Section 5.2 (IF2).

Verify all sections are present (in order):
1. Header bar with REASSIGN button
2. Instruction banner
3. Play User Guide link
4. Progress Tracker (3 milestones)
5. Memorandum section (collapsible, document viewer/links)
6. Requester Details section (collapsible, all fields read-only)
7. Request Details section (collapsible, including Course Info Card)
8. Approver Details table (grid with decision icons)
9. Approval Days Warning (conditional)
10. Additional Approver Details table (conditional, shown when prior approvers exist)
11. Memo Documents table
12. Supporting Documents table (with Add Document link)
13. Request History table (paginated, 10 per page, sorted desc)
14. Comments field (2000 char limit, required for Reject)
15. Buttons: APPROVE, REJECT, SAVE, ADDITIONAL ACTIONS

- [ ] **Step 2: Create IF3 — ALJHITCL_AdditionalActionsForm**

Navigate to: Appian Designer > New > Interface
Name: `ALJHITCL_AdditionalActionsForm`

Rule Inputs:
| Name | Type |
|------|------|
| requestId | Number (Integer) |
| currentApprover | Text |

Paste the full SAIL code from spec Section 5.3 (IF3).

Verify:
1. Radio buttons with 5 action choices
2. Target user picker (visible for ReAssign and RequestPriorApproval)
3. Comments field (2000 char limit, required)
4. Buttons: SUBMIT, GO BACK, SAVE

- [ ] **Step 3: Test IF2 layout matches Decision Making App (TC-030)**

Open the form with test data and verify:
- All sections present and collapsible
- Progress tracker renders correctly
- Approver Details grid shows icons (check-circle, times-circle, clock-o)
- Comments counter shows "0/2000 characters has been entered"

- [ ] **Step 4: Test comment required for Reject (TC-028)**

1. Open approval form
2. Leave comments blank
3. Click REJECT
4. Verify: Validation error "Comment is required for rejection"

- [ ] **Step 5: Test IF3 action selection (TC-038-TC-043)**

1. Open Additional Actions form
2. Select "Ask More Information" → verify no target user picker shown
3. Select "Re Assign" → verify target user picker appears
4. Select "Request for Prior Approval" → verify picker appears
5. Select "Return to Requester" → no picker
6. Select "Send Back for Correction" → no picker

- [ ] **Step 6: Test Go Back button (TC-044)**

1. Select an action, enter some comments
2. Click GO BACK
3. Verify: Returns to main form, no action taken, no history entry

- [ ] **Step 7: Commit**

```
feat: add approval task form (IF2) and additional actions form (IF3)
```

---

### Task 11: Build Main Approval Workflow (PM1)

**Files:**
- Create: `src/process-models/ALJHITCL_CourseRegistrationWorkflow.md`
- Create: `src/process-models/ALJHITCL_ReminderTimer.md`

- [ ] **Step 1: Create PM1 — ALJHITCL_CourseRegistrationWorkflow**

Navigate to: Appian Designer > New > Process Model
Name: `ALJHITCL_CourseRegistrationWorkflow`

Process Variables (create all of these):
| Variable | Type | Direction | Default |
|----------|------|-----------|---------|
| requestId | Number (Integer) | Input | — |
| request | Map | Internal | — |
| currentLevel | Number (Integer) | Internal | 1 |
| approverUser | Text | Internal | — |
| approverDecision | Text | Internal | — |
| approverComments | Text | Internal | — |
| additionalAction | Text | Internal | — |
| targetUser | Text | Internal | — |
| isTerminated | Boolean | Internal | false |
| resumeAtLevel | Number (Integer) | Internal | — |

Build the flow exactly as described in spec Section 4.1 (PM1):

**Node 1: Script Task — "Initialize Request"**
```sail
pv!request = a!queryRecordType(
  recordType: recordType!ALJHITCL_RegistrationRequest,
  filters: a!queryFilter(
    field: recordType!ALJHITCL_RegistrationRequest.fields.id,
    operator: "=",
    value: pv!requestId
  )
).data[1]

pv!currentLevel = 1
pv!approverUser = pv!request.directManager
```

**Node 2: Write Records — "Create Approver Details"**
Insert 2 ApproverDetail records:
```sail
/* Level 1 */
a!writeRecords(
  recordType: recordType!ALJHITCL_ApproverDetail,
  records: {
    a!map(
      requestId: pv!requestId,
      approverUser: pv!request.directManager,
      sequenceLevel: 1,
      operation: "AND",
      actionType: "Approve/Reject",
      numberOfDays: cons!ALJHITCL_DEFAULT_APPROVAL_DAYS,
      decision: "Pending",
      isPriorApprover: false
    ),
    a!map(
      requestId: pv!requestId,
      approverUser: pv!request.financeApprover,
      sequenceLevel: 2,
      operation: "AND",
      actionType: "Approve/Reject",
      numberOfDays: cons!ALJHITCL_DEFAULT_APPROVAL_DAYS,
      decision: "Pending",
      isPriorApprover: false
    )
  }
)
```

**Node 3: Write Records — "Log History: Submitted"**
```sail
a!writeRecords(
  recordType: recordType!ALJHITCL_RequestHistory,
  records: a!map(
    requestId: pv!requestId,
    action: concat("Request submitted by ",
      rule!ALJHITCL_getUserDisplayName(pv!request.requestedBy)),
    actionedBy: pv!request.requestedBy,
    actionedOn: now()
  )
)
```

**Node 4: Sync Records**
```sail
a!syncRecords(
  recordType: recordType!ALJHITCL_ApproverDetail,
  identifiers: {} /* sync all */
)
a!syncRecords(
  recordType: recordType!ALJHITCL_RequestHistory,
  identifiers: {}
)
```

**Node 5: Send Email — "Notify Direct Manager"**
- To: `pv!request.directManager`
- Subject: `concat("Action Required: ", pv!request.requestTitle)`
- Body: Use email template from spec Section 10.1

**Node 6: User Input Task — "Approval Task" (with LABEL for loop back)**
- Form: ALJHITCL_ApprovalTaskForm
- Assigned To: `pv!approverUser`
- Task Inputs: requestId, approverUser, currentLevel
- Task Outputs: approverDecision, approverComments, additionalAction, targetUser
- **Boundary Timer (non-interrupting):**
  - Duration: `cons!ALJHITCL_REMINDER_DAYS` days
  - Repeat: true
  - On fire: Send reminder email (spec Section 10.5) + log history "System reminder sent"

**Node 7: XOR Gateway — "Decision?"**
- Condition on `pv!approverDecision`

**Approve Branch:**
- Write Records: Update ApproverDetail (decision="Approved", decisionDate=now())
- Write Records: Log history
- Sync Records
- XOR: currentLevel < 2?
  - YES: Advance level (currentLevel++, approverUser = financeApprover), send email, GOTO Node 6
  - NO: Update request (status="Approved", completedOn=now()), send final email, END

**Reject Branch:**
- Write Records: Update ApproverDetail (decision="Rejected")
- Write Records: Update Request (status="Rejected", completedOn=now())
- Write Records: Log history with rejection reason
- Send rejection email (spec Section 10.4)
- Sync Records → END

**Additional Action Branch:**
- Start Subprocess: ALJHITCL_AdditionalActionsSubProcess (PM2, sync)
- Script Task: Set approverUser based on returned resumeAtLevel + action type
- GOTO Node 6

**Save Branch:**
- GOTO Node 6 (form state preserved, task stays assigned)

**Terminate Branch (Receive Message Event):**
- Write Records: Update request status="Cancelled"
- Log history
- Send notification emails
- TERMINATE END

- [ ] **Step 2: Configure boundary timer reminder (PM4 logic)**

On the User Input Task node (Node 6):
1. Right-click > Add Boundary Event > Timer
2. Set to Non-Interrupting
3. Duration: `cons!ALJHITCL_REMINDER_DAYS` day(s)
4. Repeating: Yes
5. Connected to:
   - Send Email node (reminder template from spec 10.5)
   - Write Records node (log "System reminder sent to [approverUser]")

- [ ] **Step 3: Configure process security**

- Start Process: ALJHITCL_Users, ALJHITCL_Admins
- View Process: ALJHITCL_Admins, ALJHITCL_Approvers
- Cancel Process: ALJHITCL_Admins only

- [ ] **Step 4: Test happy path — L1 Approve (TC-026)**

1. Submit a registration request (triggers PM1)
2. Log in as Direct Manager
3. Open the task
4. Enter comment, click APPROVE
5. Verify: Task moves to Finance Approver, ApproverDetail L1 = "Approved"

- [ ] **Step 5: Test L1 Reject (TC-027)**

1. Submit request
2. Direct Manager clicks REJECT with comment
3. Verify: Status = "Rejected", requester gets email, no L2 task created

- [ ] **Step 6: Test Save draft (TC-029)**

1. Open approval task
2. Enter partial comments
3. Click SAVE
4. Close and reopen → verify comments retained

- [ ] **Step 7: Commit**

```
feat: add main approval workflow (PM1) with 2-level approval, reminders, and terminate handling
```

---

### Task 12: Build Additional Actions Subprocess (PM2)

**Files:**
- Create: `src/process-models/ALJHITCL_AdditionalActionsSubProcess.md`

- [ ] **Step 1: Create PM2 — ALJHITCL_AdditionalActionsSubProcess**

Navigate to: Appian Designer > New > Process Model
Name: `ALJHITCL_AdditionalActionsSubProcess`

Process Variables:
| Variable | Type | Direction |
|----------|------|-----------|
| requestId | Number (Integer) | Input |
| action | Text | Input |
| currentApprover | Text | Input |
| comments | Text | Input |
| targetUser | Text | Input |
| currentLevel | Number (Integer) | Input |
| resumeAtLevel | Number (Integer) | Output |

Build the XOR-switched flow exactly as described in spec Section 4.2 (PM2) with 5 branches:

**Branch 1: "AskMoreInfo"**
- Log history: "More information requested from requester by [currentApprover]"
- Send email to requester
- User Input Task assigned to requester with ALJHITCL_ProvideInfoForm:
  - Paragraph field for response
  - File upload for additional documents
- On response: Log history "Additional information provided"
- Save any uploaded documents to RequestDocument
- Send email to approver "Info received"
- Set resumeAtLevel = currentLevel

**Branch 2: "ReAssign"**
- Update ApproverDetail: approverUser = targetUser
- Log history: "Delegated to → [targetUser]. The Task has been assigned to both delegator and delegatee"
- Send email to both delegator and delegatee
- Set resumeAtLevel = currentLevel

**Branch 3: "ReturnToRequester"**
- Update Request: status = "Returned"
- Log history: "Request returned to requester for revision"
- Send email to requester
- User Input Task: ALJHITCL_CourseRegistrationForm (IF1 in edit mode)
  - Pre-populated with existing data, all fields editable
  - On submit: Update request, status back to "Pending Approval", reset currentApprovalLevel=1
- Log history: "Request revised and resubmitted"
- Send email to Direct Manager
- Set resumeAtLevel = 1 (restart from L1)

**Branch 4: "SendBackForCorrection"**
- Log history: "Sent back for correction by [currentApprover]: [comments]"
- Send email to requester with correction details
- User Input Task: Correction form showing approver comments (read-only) + editable fields
- On submit: Update request record with corrections
- Log history: "Corrections applied by [requester]"
- Send email to same approver
- Set resumeAtLevel = currentLevel (back to SAME approver)

**Branch 5: "RequestPriorApproval"**
- Write Records: Create new ApproverDetail (isPriorApprover=true, parentApproverId=current)
- Log history: "Prior approval requested from [targetUser]"
- Send email to targetUser
- User Input Task: Prior Approval form
  - Read-only request summary
  - Recommendation radio (Approve/Reject)
  - Comments field
- Update prior ApproverDetail with decision + decisionDate
- Log history: "Recommendation received from [targetUser]: [decision]"
- Send email to original approver
- Set resumeAtLevel = currentLevel

- [ ] **Step 2: Test Ask More Info flow (TC-038)**

1. Approver clicks Additional Actions → "Ask More Information"
2. Verify task goes to requester
3. Requester provides info and submits
4. Verify task returns to original approver
5. Verify history shows both entries

- [ ] **Step 3: Test Reassign (TC-039, TC-046)**

1. Approver clicks "Re Assign" → selects target user
2. Verify history: "Delegated to → [name]. The Task has been assigned to both delegator and delegatee"
3. Verify both users receive email notification

- [ ] **Step 4: Test Return to Requester (TC-040)**

1. Approver clicks "Return to Requester"
2. Requester edits and resubmits
3. Verify approval restarts from Level 1

- [ ] **Step 5: Test Send Back for Correction (TC-041)**

1. Approver sends back for correction with comments
2. Requester sees correction comments and applies changes
3. Verify task returns to SAME approver (not restart from L1)

- [ ] **Step 6: Test Prior Approval (TC-042, TC-074)**

1. Approver requests prior approval from another user
2. Prior approver submits recommendation
3. Verify recommendation visible in Additional Approver Details table
4. Original approver can now make their decision

- [ ] **Step 7: Commit**

```
feat: add additional actions subprocess (PM2) with 5 action branches
```

---

## Phase 6: Finance Approval + Terminate

### Task 13: Build Terminate Request Process (PM5) + L2 Testing

**Files:**
- Create: `src/process-models/ALJHITCL_TerminateRequest.md`

- [ ] **Step 1: Create PM5 — ALJHITCL_TerminateRequest**

Navigate to: Appian Designer > New > Process Model
Name: `ALJHITCL_TerminateRequest`

Process Variables:
| Variable | Type | Direction |
|----------|------|-----------|
| requestId | Number (Integer) | Input |
| reason | Text | Input |
| cancelledBy | Text | Input |

Flow (from spec Section 4.4 PM5):

```
Start Node
  → Script Task: "Validate Termination"
    Query request: get status and requestedBy
    Validate:
      1. status IN ("Pending Approval", "Returned")
      2. cancelledBy = request.requestedBy
    If invalid: set error → End

  → XOR: Valid?
    → NO: End (error message)
    → YES:
      → Write Records: Update request status="Cancelled", completedOn=now()
      → Write Records: Log history "Request terminated by [cancelledBy].
                        Reason: [reason]"
      → Send Message Event: Signal PM1 to trigger terminate branch
         (Process correlation on pv!requestId)
      → Send Email: Notify all approvers
      → Sync Records
      → End
```

- [ ] **Step 2: Wire Terminate as Related Action on RT2**

In ALJHITCL_RegistrationRequest Record Type:
1. Add Related Action: "Terminate Request"
2. Type: Process-backed → ALJHITCL_TerminateRequest
3. Form: Simple form with reason (paragraph, required) + CONFIRM/CANCEL buttons
4. Visibility expression:
```sail
and(
  loggedInUser() = rv!record[recordType!ALJHITCL_RegistrationRequest.fields.requestedBy],
  contains(
    {"Pending Approval", "Returned"},
    rv!record[recordType!ALJHITCL_RegistrationRequest.fields.status]
  )
)
```

- [ ] **Step 3: Test L2 Final Approve (TC-034)**

1. Submit request → L1 approves → task at Finance
2. Finance approver clicks APPROVE
3. Verify: Status = "Approved", Progress tracker = "Completed", requester gets email

- [ ] **Step 4: Test L2 Reject (TC-035)**

1. L1 approves → Finance rejects
2. Verify: Status = "Rejected", email sent, all tasks cleared

- [ ] **Step 5: Test L2 has same actions as L1 (TC-036)**

1. Verify L2 form has: Approve, Reject, Save, Additional Actions, Reassign
2. All buttons functional

- [ ] **Step 6: Test L1 decisions visible at L2 (TC-037)**

1. L1 approves with comment
2. Open L2 form
3. Verify: Approver Details table shows L1 green checkmark
4. Verify: Request History shows L1 approval entry

- [ ] **Step 7: Test Terminate pending request (TC-054)**

1. Submit request (status = Pending Approval)
2. As requester, navigate to record view
3. Click "Terminate" → enter reason → confirm
4. Verify: Status = Cancelled, task removed from approver's TO-DO

- [ ] **Step 8: Test Terminate not available for approved requests (TC-055)**

1. Navigate to an approved request
2. Verify: Terminate action is NOT visible

- [ ] **Step 9: Test Terminate not available for non-requester (TC-056)**

1. Log in as different user
2. Navigate to someone else's pending request
3. Verify: Terminate action is NOT visible

- [ ] **Step 10: Commit**

```
feat: add terminate request process (PM5), L2 approval flow, and related action security
```

---

## Phase 7: Records, Reports & Dashboard

### Task 14: Build Record Summary Dashboard (IF6) + Record Views

**Files:**
- Create: `src/interfaces/ALJHITCL_RecordSummaryDashboard.md`

- [ ] **Step 1: Create IF6 — ALJHITCL_RecordSummaryDashboard**

Navigate to: Appian Designer > New > Interface
Name: `ALJHITCL_RecordSummaryDashboard`

Paste the full SAIL code from spec Section 5.6 (IF6).

Key elements:
- Filter bar: Status dropdown, From/To date pickers, Course dropdown
- Grid columns: Request ID (link), Title, Requested By, Course, Cost (SAR), Submitted, Status (color-coded)
- Export button enabled (`showExportButton: true`) for Excel export
- Default sort: submittedOn DESC
- Pagination: 25 per page
- Request ID links to record detail view

- [ ] **Step 2: Configure RT2 Record List to use IF6**

In ALJHITCL_RegistrationRequest Record Type:
1. Go to Views > Record List
2. Set custom list view using ALJHITCL_RecordSummaryDashboard

- [ ] **Step 3: Configure Record Detail View**

For each request record, the detail view should show:
- Requester Details section
- Request Details section
- Course Info card
- Approver Details table
- Additional Approver Details table
- Documents tables
- Request History table
- Terminate action (conditional)

This reuses the same sections from IF2 but in read-only mode without action buttons.

- [ ] **Step 4: Configure RT1 (Course Catalog) Record List**

In ALJHITCL_TrainingCourse:
1. Record List columns: courseCode, courseName, trainingProvider, courseCategory, costSAR, durationValue+Unit, status
2. User Filters: Category dropdown, Status dropdown, Provider text search

- [ ] **Step 5: Test Records — View All Requests (TC-057)**

1. Create multiple requests with different statuses
2. Navigate to Records
3. Verify all filters work: Status, Date range, Course
4. Verify grid shows correct columns

- [ ] **Step 6: Test Course Catalog View (TC-058)**

1. Navigate to Training Course Catalog records
2. Verify: Code, Name, Provider, Category, Cost, Status columns
3. Verify: Inactive courses visible in catalog view (for admins)

- [ ] **Step 7: Test Request Detail View (TC-059)**

1. Click on a Request ID in the grid
2. Verify detail page shows all information

- [ ] **Step 8: Test Raw Data Report Export (TC-060, TC-061)**

1. Open the Records grid view
2. Click "Export to Excel"
3. Open downloaded file
4. Verify: All columns present, filters reflected

- [ ] **Step 9: Test Request History Pagination (TC-062)**

1. Open a request with 15+ history entries
2. Verify pagination: "1-10 of 15"
3. Click next page → shows entries 11-15
4. Verify sortable by "Actioned On"

- [ ] **Step 10: Commit**

```
feat: add records dashboard (IF6), record views, course catalog list, and Excel export
```

---

## Phase 8: Email Templates

### Task 15: Create Email Templates

**Files:**
- Create: `src/email-templates/ALJHITCL_EmailTemplates.md`

- [ ] **Step 1: Create all 5 email templates in Appian**

Navigate to: Appian Designer > New > Email Template (or configure inline in process models)

**Template 1: Request Submitted**
```
Subject: Action Required: Course Registration - #{pv!request.course.courseName} - #{rule!ALJHITCL_getUserDisplayName(pv!request.requestedBy)}
To: #{pv!request.directManager}
Body:
  Dear #{rule!ALJHITCL_getUserDisplayName(pv!request.directManager)},

  A new course registration request requires your review and approval.

  Request ID: #{pv!request.requestId}
  Request Title: #{pv!request.requestTitle}
  Submitted By: #{rule!ALJHITCL_getUserDisplayName(pv!request.requestedBy)}
  Course: #{pv!request.course.courseName} (#{pv!request.course.courseCode})
  Cost: #{pv!request.course.costSAR} SAR
  Provider: #{pv!request.course.trainingProvider}

  Please review and take action:
  #{cons!ALJHITCL_SITE_URL}/task/#{taskId}

  Regards,
  E Approval System
```

**Template 2: L1 Approved → Finance**
```
Subject: Action Required: #{pv!request.requestTitle} - Finance Review
To: #{pv!request.financeApprover}
Body:
  Dear #{rule!ALJHITCL_getUserDisplayName(pv!request.financeApprover)},

  The following course registration request has been approved by the
  Direct Manager and requires your Finance review.

  Request ID: #{pv!request.requestId}
  Request Title: #{pv!request.requestTitle}
  Submitted By: #{rule!ALJHITCL_getUserDisplayName(pv!request.requestedBy)}
  Course: #{pv!request.course.courseName} - #{pv!request.course.costSAR} SAR
  Approved By (Level 1): #{rule!ALJHITCL_getUserDisplayName(pv!approverUser)}

  Please review and take action:
  #{cons!ALJHITCL_SITE_URL}/task/#{taskId}

  Regards,
  E Approval System
```

**Template 3: Final Approval**
```
Subject: Approved: #{pv!request.requestTitle}
To: #{pv!request.requestedBy}
Body:
  Dear #{rule!ALJHITCL_getUserDisplayName(pv!request.requestedBy)},

  Your course registration request has been fully approved.

  Request ID: #{pv!request.requestId}
  Course: #{pv!request.course.courseName}
  Dates: #{pv!request.course.startDate} - #{pv!request.course.endDate}
  Location: #{pv!request.course.location}

  Approval Chain:
  - Level 1 (#{rule!ALJHITCL_getUserDisplayName(pv!request.directManager)}): Approved
  - Level 2 (#{rule!ALJHITCL_getUserDisplayName(pv!request.financeApprover)}): Approved

  Regards,
  E Approval System
```

**Template 4: Rejected**
```
Subject: Rejected: #{pv!request.requestTitle}
To: #{pv!request.requestedBy}
Body:
  Dear #{rule!ALJHITCL_getUserDisplayName(pv!request.requestedBy)},

  Your course registration request has been rejected.

  Request ID: #{pv!request.requestId}
  Rejected By: #{rule!ALJHITCL_getUserDisplayName(pv!approverUser)} at Level #{pv!currentLevel}
  Reason: #{pv!approverComments}

  Regards,
  E Approval System
```

**Template 5: Reminder**
```
Subject: Reminder: #{pv!request.requestTitle} awaiting your action
To: #{pv!approverUser}
Body:
  Dear #{rule!ALJHITCL_getUserDisplayName(pv!approverUser)},

  The following request has been pending your action.

  Request ID: #{pv!request.requestId}
  Request Title: #{pv!request.requestTitle}
  Submitted By: #{rule!ALJHITCL_getUserDisplayName(pv!request.requestedBy)}

  Please take action:
  #{cons!ALJHITCL_SITE_URL}/task/#{taskId}

  Regards,
  E Approval System
```

- [ ] **Step 2: Verify email templates reference correct process variables**

For each template, verify:
1. All `#{}` expressions resolve to valid process variables or expression rules
2. `cons!ALJHITCL_SITE_URL` is referenced correctly
3. Recipient field uses the correct variable

- [ ] **Step 3: Commit**

```
feat: add 5 ALJHITCL email templates for notifications and reminders
```

---

## Phase 9: Security Testing + E2E Validation

### Task 16: Security Group Validation

- [ ] **Step 1: Test Admin group access (TC-063)**

1. Log in as ALJHITCL_Admins member
2. Verify access to: Course catalog management, Bulk upload, All records, All reports
3. Verify: Can create/edit/deactivate courses

- [ ] **Step 2: Test User group access (TC-064)**

1. Log in as ALJHITCL_Users member (regular associate)
2. Verify: Can submit registrations, view own requests
3. Verify: CANNOT access admin functions (Add Course, Bulk Upload)
4. Verify: CANNOT see other users' requests

- [ ] **Step 3: Test Viewer group access (TC-065)**

1. Log in as ALJHITCL_Viewers member
2. Verify: Read-only access to records and reports
3. Verify: CANNOT submit registrations or take approval actions

- [ ] **Step 4: Test cross-user data isolation (TC-066)**

1. User A submits Request A
2. User B submits Request B
3. Log in as User A → verify can only see Request A
4. Log in as User B → verify can only see Request B

- [ ] **Step 5: Commit**

```
test: validate ALJHITCL security groups and record-level security
```

---

### Task 17: End-to-End Scenario Testing

- [ ] **Step 1: E2E Happy Path — Full Approval (TC-067)**

1. Ensure active course "Project Management Fundamentals" exists
2. Associate submits registration
3. Direct Manager receives task → reviews → APPROVES
4. Finance Approver receives task → reviews → APPROVES
5. Verify: Status progresses Pending → Approved → Completed
6. Verify: Progress tracker shows all 3 stages green
7. Verify: All emails sent at each step
8. Verify: Request History shows complete audit trail

- [ ] **Step 2: E2E Rejection at L1 (TC-068)**

1. Associate submits
2. Manager REJECTS with comment
3. Verify: Status = Rejected, no L2 task, requester gets rejection email

- [ ] **Step 3: E2E Rejection at L2 (TC-069)**

1. Submit → L1 approves → L2 rejects
2. Verify: History shows submit → L1 approve → L2 reject
3. Verify: Requester receives rejection email with L2 reason

- [ ] **Step 4: E2E Return and Resubmit (TC-070)**

1. Submit → Manager returns for correction → Associate corrects → Resubmit
2. Verify: Approval restarts from L1
3. Verify: History shows full flow

- [ ] **Step 5: E2E Ask More Info (TC-071)**

1. Submit → Manager asks for info → Associate provides → Manager approves → Finance approves
2. Verify: All history entries present

- [ ] **Step 6: E2E Terminate (TC-072)**

1. Submit → Requester terminates before approval
2. Verify: Cancelled, task removed from Manager's TO-DO

- [ ] **Step 7: E2E Multiple Concurrent Requests (TC-073)**

1. Same user submits Request A (Course X) and Request B (Course Y)
2. Verify: Each has unique ID, independent workflows
3. Approving A does not affect B

- [ ] **Step 8: E2E Prior Approval (TC-074)**

1. Submit → Manager requests prior approval from HR lead
2. HR lead provides recommendation
3. Verify: Recommendation visible in Additional Approver Details
4. Manager makes final decision

- [ ] **Step 9: Commit test results documentation**

```
test: complete E2E scenario validation for all 8 end-to-end test cases
```

---

### Task 18: Performance and Edge Case Testing

- [ ] **Step 1: Form load time (TC-075)**

1. Open approval task with 5+ documents and 10+ history entries
2. Measure page load time
3. Expected: Loads within 3 seconds

- [ ] **Step 2: Bulk upload 500 rows (TC-076)**

1. Create Excel with 500 valid rows
2. Upload and measure processing time
3. Expected: Completes within 30 seconds

- [ ] **Step 3: Comment 2000 character limit (TC-077)**

1. Enter exactly 2000 characters
2. Verify counter: "2000/2000 characters has been entered"
3. Attempt to type more → blocked

- [ ] **Step 4: Special characters (TC-078)**

1. Enter justification with: Arabic text, &, <, >, quotes
2. Submit and reopen
3. Verify: All characters displayed correctly, no corruption

- [ ] **Step 5: Final commit**

```
test: complete performance and edge case validation
```

---

## Summary

| Phase | Tasks | Description |
|-------|-------|-------------|
| 1 | 1-3 | Foundation: DDL, Security Groups, Constants |
| 2 | 4-6 | Record Types + 14 Expression Rules |
| 3 | 7-8 | Course Catalog: Add/Edit (IF4) + Bulk Upload (IF5/PM3) |
| 4 | 9 | Registration Form (IF1) |
| 5 | 10-12 | Approval: Task Form (IF2), Actions Form (IF3), Workflow (PM1), Subprocess (PM2) |
| 6 | 13 | Terminate (PM5) + L2 Approval Testing |
| 7 | 14 | Records Dashboard (IF6) + Record Views |
| 8 | 15 | Email Templates |
| 9 | 16-18 | Security, E2E, and Performance Testing |

**Total: 18 tasks across 9 phases**
**Test Coverage: All 78 test cases from ALJHITCL_Test_Cases_CR3269.xlsx**
