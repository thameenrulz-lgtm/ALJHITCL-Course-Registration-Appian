# ALJHITCL Course Registration — Appian Designer Implementation Guide

**CR-3269 | Step-by-Step | Appian 25.4**

This guide walks you through implementing the complete ALJHITCL Course Registration application in Appian Designer. Follow the steps in exact order — each step depends on the previous ones.

---

## Prerequisites

Before you begin:
- [ ] Appian 25.4 environment access with System Administrator role
- [ ] MariaDB data source configured in Appian Admin Console
- [ ] Access to create applications, record types, process models
- [ ] At least one test user per group (Admin, Regular User, Approver, Viewer)

---

## PHASE 1: Foundation Setup

### Step 1.1: Create the Application

1. Open **Appian Designer**
2. Click **New** > **Application**
3. Fill in:
   - **Name:** `ALJHITCL Course Registration`
   - **Prefix:** `ALJHITCL`
   - **Description:** `Course registration and 2-level approval process for ALJ associates (CR-3269)`
4. Click **Create**
5. Inside the application, create these **folders** for organization:
   - `ALJHITCL > Record Types`
   - `ALJHITCL > Process Models`
   - `ALJHITCL > Interfaces`
   - `ALJHITCL > Expression Rules`
   - `ALJHITCL > Constants`
   - `ALJHITCL > Groups`

---

### Step 1.2: Execute Database DDL

1. Go to **Appian Admin Console** > **Data Sources**
2. Select your MariaDB data source
3. Click **Execute DDL** (or use a database admin tool like DBeaver/HeidiSQL)
4. Paste and execute the SQL from [ALJHITCL_DDL_Schema.sql](src/database/ALJHITCL_DDL_Schema.sql):

**Execute in this exact order** (FK dependencies):

```sql
-- 1. ALJHITCL_TrainingCourse (no FKs)
-- 2. ALJHITCL_RegistrationRequest (FK to TrainingCourse)
-- 3. ALJHITCL_ApproverDetail (FK to RegistrationRequest + self-ref)
-- 4. ALJHITCL_RequestDocument (FK to RegistrationRequest)
-- 5. ALJHITCL_RequestHistory (FK to RegistrationRequest)
```

5. **Verify:** Run `SHOW TABLES LIKE 'ALJHITCL%';` — should return 5 tables
6. **Verify:** Run `DESCRIBE ALJHITCL_TrainingCourse;` — should show 18 columns

---

### Step 1.3: Create Security Groups

For each of the 4 groups below:

1. In Appian Designer, click **New** > **Group**
2. Fill in the details, then click **Create**

| # | Name | Description | Default Members |
|---|------|-------------|-----------------|
| 1 | `ALJHITCL_Admins` | Full admin access: course management, all records, reports | ALJHITCL admin staff |
| 2 | `ALJHITCL_Users` | Submit registrations, view own records | All ALJ Associates |
| 3 | `ALJHITCL_Approvers` | Review and act on approval tasks | Managers + Finance staff |
| 4 | `ALJHITCL_Viewers` | Read-only access to reports and records | HR, Leadership |

3. After creating all 4, set **Application Security**:
   - Go to your Application > **Security** tab
   - Set `ALJHITCL_Admins` → **Administrator**
   - Set `ALJHITCL_Users`, `ALJHITCL_Approvers`, `ALJHITCL_Viewers` → **Viewer**

---

### Step 1.4: Create Constants

For each constant below, go to **New** > **Constant** in Appian Designer:

| # | Name | Type | Value | Notes |
|---|------|------|-------|-------|
| 1 | `ALJHITCL_REMINDER_DAYS` | Number (Integer) | `1` | Reminder timer interval |
| 2 | `ALJHITCL_MAX_COMMENT_LENGTH` | Number (Integer) | `2000` | Max comment chars |
| 3 | `ALJHITCL_DEFAULT_APPROVAL_DAYS` | Number (Integer) | `1` | Default days per approver |
| 4 | `ALJHITCL_REQUEST_ID_PREFIX` | Text | `CR` | Request ID prefix |
| 5 | `ALJHITCL_SITE_URL` | Text | `eapproval.alj.com` | Base URL for emails |
| 6 | `ALJHITCL_BULK_UPLOAD_TEMPLATE` | Document | *(see below)* | Excel template |
| 7 | `ALJHITCL_USER_GUIDE_URL` | Text | *(your URL)* | User guide video link |
| 8 | `ALJHITCL_DEFAULT_MANAGER` | Text | *(fallback username)* | Fallback manager |
| 9 | `ALJHITCL_ADMIN_GROUP` | Group | *(select ALJHITCL_Admins)* | Group reference |
| 10 | `ALJHITCL_USERS_GROUP` | Group | *(select ALJHITCL_Users)* | Group reference |

**For Constant 6 (Bulk Upload Template):**
1. Create an Excel file `ALJHITCL_BulkUploadTemplate.xlsx` with these column headers in Row 1:
   `courseCode | courseName | courseDescription | trainingProvider | courseCategory | durationValue | durationUnit | costSAR | startDate | endDate | location | maxCapacity`
2. Add data validation dropdowns for `courseCategory` (Technical, Soft Skills, Compliance, Leadership, Other) and `durationUnit` (Hours, Days)
3. Upload to Appian: **Admin Console** > **Document Management** > **Upload**
4. Reference the uploaded document in the constant

**Security for each constant:** Set `ALJHITCL_Admins` → Administrator, all others → Viewer

---

## PHASE 2: Record Types

### Step 2.1: Create RT1 — ALJHITCL_TrainingCourse

1. **New** > **Record Type**
2. **Basic Configuration:**
   - Name: `ALJHITCL_TrainingCourse`
   - Display Name (Singular): `Training Course`
   - Display Name (Plural): `Training Courses`
   - Description: `Training course catalog managed by ALJHITCL administrators`
3. **Data Source:**
   - Source Type: **Database**
   - Select your MariaDB data source
   - Table: `ALJHITCL_TrainingCourse`
   - Primary Key: `id`
4. **Enable Data Sync** → toggle ON
5. Click **Generate Record Type** — Appian auto-maps all 18 columns
6. **Verify** all fields mapped correctly (courseCode, courseName, etc.)

**Record List Configuration:**
1. Go to **List** tab
2. Default Sort: `courseName` ASC
3. Add columns: courseCode, courseName, trainingProvider, courseCategory, costSAR, status
4. Add **User Filters:**
   - Category dropdown: Technical, Soft Skills, Compliance, Leadership, Other
   - Status dropdown: Active, Inactive

**Record-Level Security:**
1. Go to **Security** tab > **Record-Level Security**
2. Add rule for `ALJHITCL_Users`:
   - Filter: `status = "Active"` (users only see active courses)
3. Add rule for `ALJHITCL_Admins`: No filter (all records)
4. Add rule for `ALJHITCL_Viewers`: No filter (all records)

**Object Security:**
- `ALJHITCL_Admins` → Administrator
- `ALJHITCL_Users` → Viewer
- `ALJHITCL_Approvers` → Viewer
- `ALJHITCL_Viewers` → Viewer

> **Reference:** [ALJHITCL_TrainingCourse.md](src/record-types/ALJHITCL_TrainingCourse.md)

---

### Step 2.2: Create RT2 — ALJHITCL_RegistrationRequest

1. **New** > **Record Type**
2. **Basic Configuration:**
   - Name: `ALJHITCL_RegistrationRequest`
   - Display Name (Singular): `Registration Request`
   - Display Name (Plural): `Registration Requests`
3. **Data Source:** Database > `ALJHITCL_RegistrationRequest` > PK: `id`
4. **Enable Data Sync** → ON
5. Verify all 30 columns mapped

**Relationships** (configure after all RTs exist — come back to this):
1. `course` (Many-to-One): This RT's `courseId` → `ALJHITCL_TrainingCourse.id`
2. `approverDetails` (One-to-Many): This RT's `id` → `ALJHITCL_ApproverDetail.requestId`
3. `documents` (One-to-Many): This RT's `id` → `ALJHITCL_RequestDocument.requestId`
4. `history` (One-to-Many): This RT's `id` → `ALJHITCL_RequestHistory.requestId`

**Record List:**
- Default Sort: `submittedOn` DESC
- Columns: requestId (link), requestTitle, requestedBy, course.courseName, course.costSAR, submittedOn, status
- User Filters: Status, Date Range (From/To), Course
- Export: Enable `showExportButton: true`

**Record-Level Security:**
- `ALJHITCL_Users`: `requestedBy = loggedInUser()` (own records only)
- `ALJHITCL_Approvers`: Use relationship filter:
  ```
  a!queryFilter(
    field: recordType!ALJHITCL_RegistrationRequest.relationships.approverDetails.fields.approverUser,
    operator: "=",
    value: loggedInUser()
  )
  ```
- `ALJHITCL_Admins`: No filter
- `ALJHITCL_Viewers`: No filter

> **Reference:** [ALJHITCL_RegistrationRequest.md](src/record-types/ALJHITCL_RegistrationRequest.md)

---

### Step 2.3: Create RT3 — ALJHITCL_ApproverDetail

1. **New** > **Record Type**
2. Name: `ALJHITCL_ApproverDetail`, Display: `Approver Detail` / `Approver Details`
3. Data Source: Database > `ALJHITCL_ApproverDetail` > PK: `id` > Data Sync ON
4. **Relationships:**
   - `request` (Many-to-One): `requestId` → `ALJHITCL_RegistrationRequest.id`
   - `parentApprover` (Many-to-One, self-ref): `parentApproverId` → `ALJHITCL_ApproverDetail.id`
5. Security: Inherits from parent RegistrationRequest

> **Reference:** [ALJHITCL_ApproverDetail.md](src/record-types/ALJHITCL_ApproverDetail.md)

---

### Step 2.4: Create RT4 — ALJHITCL_RequestDocument

1. **New** > **Record Type**
2. Name: `ALJHITCL_RequestDocument`, Display: `Request Document` / `Request Documents`
3. Data Source: Database > `ALJHITCL_RequestDocument` > PK: `id` > Data Sync ON
4. **Relationship:** `request` (Many-to-One): `requestId` → `ALJHITCL_RegistrationRequest.id`
5. Security: Inherits from parent

> **Reference:** [ALJHITCL_RequestDocument.md](src/record-types/ALJHITCL_RequestDocument.md)

---

### Step 2.5: Create RT5 — ALJHITCL_RequestHistory

1. **New** > **Record Type**
2. Name: `ALJHITCL_RequestHistory`, Display: `Request History`
3. Data Source: Database > `ALJHITCL_RequestHistory` > PK: `id` > Data Sync ON
4. Default Sort: `actionedOn` DESC, Batch Size: 10
5. **Relationship:** `request` (Many-to-One): `requestId` → `ALJHITCL_RegistrationRequest.id`
6. Security: Inherits from parent

> **Reference:** [ALJHITCL_RequestHistory.md](src/record-types/ALJHITCL_RequestHistory.md)

---

### Step 2.6: Configure Relationships on RT2

Now that all 5 Record Types exist, go back to **ALJHITCL_RegistrationRequest** and add the 4 relationships listed in Step 2.2.

1. Open the Record Type > **Related Record Types** tab
2. Click **Add Relationship** for each:
   - `course` → ALJHITCL_TrainingCourse (Many-to-One via courseId)
   - `approverDetails` → ALJHITCL_ApproverDetail (One-to-Many via requestId)
   - `documents` → ALJHITCL_RequestDocument (One-to-Many via requestId)
   - `history` → ALJHITCL_RequestHistory (One-to-Many via requestId)
3. **Sync Records** after saving

---

## PHASE 3: Expression Rules

### Step 3.1: Create Utility Expression Rules (ER1, ER8-ER11)

For each rule: **New** > **Expression Rule** > paste the SAIL code > Save

| # | Name | Inputs | Purpose |
|---|------|--------|---------|
| ER1 | `ALJHITCL_getDirectManager` | `ri!userId` (Text) | Resolves direct manager from org hierarchy |
| ER8 | `ALJHITCL_getUserDisplayName` | `ri!username` (Text) | Converts username to "First Last" |
| ER9 | `ALJHITCL_courseCodeExists` | `ri!code` (Text) | Checks if course code exists |
| ER10 | `ALJHITCL_suggestUsers` | `ri!search` (Text) | User picker suggest function |
| ER11 | `ALJHITCL_getSBUTemplate` | `ri!userId` (Text) | Department to SBU template lookup |

**For each rule:**
1. Click **New** > **Expression Rule**
2. Set **Name** (e.g., `ALJHITCL_getDirectManager`)
3. Set **Description** from the spec file
4. Add **Rule Inputs** (click + Add Input):
   - Set Name, Type, Required as specified
5. In the **Definition** editor, paste the SAIL code from the corresponding spec file
6. Click **Test Rule** to verify no syntax errors
7. Click **Save**
8. Set **Security**: `ALJHITCL_Admins` → Administrator, others → Viewer

> **Reference:** Files in [src/expression-rules/](src/expression-rules/) — ER1, ER8, ER9, ER10, ER11

**Test each rule after creation:**
- `ALJHITCL_getDirectManager("your.username")` → returns a manager username
- `ALJHITCL_getUserDisplayName("your.username")` → returns "First Last"
- `ALJHITCL_courseCodeExists("NONEXISTENT")` → returns `false`
- `ALJHITCL_suggestUsers("john")` → returns list of maps
- `ALJHITCL_getSBUTemplate("your.username")` → returns "ALJM"

---

### Step 3.2: Create Query Expression Rules (ER2-ER7, ER12-ER14)

Same process: **New** > **Expression Rule** > Add Inputs > Paste SAIL > Test > Save

| # | Name | Inputs | Purpose |
|---|------|--------|---------|
| ER2 | `ALJHITCL_generateRequestId` | *(none)* | Generates CR-YYYYMMDD-NNNN |
| ER3 | `ALJHITCL_getActiveCourses` | *(none)* | Returns active courses sorted by name |
| ER4 | `ALJHITCL_getCourseById` | `ri!courseId` (Number) | Gets single course by ID |
| ER5 | `ALJHITCL_getApproverDetails` | `ri!requestId` (Number) | Primary approvers for request |
| ER6 | `ALJHITCL_getAdditionalApprovers` | `ri!requestId` (Number) | Prior/additional approvers |
| ER7 | `ALJHITCL_calculateApprovalDays` | `ri!requestId` (Number) | Total approval days (SUM) |
| ER12 | `ALJHITCL_validateExcelUpload` | `ri!rows` (List of Map) | Bulk upload row validation |
| ER13 | `ALJHITCL_getRequestsByStatus` | `ri!status` (Text), `ri!userId` (Text) | Filter requests by status/user |
| ER14 | `ALJHITCL_getRequestHistory` | `ri!requestId` (Number) | Paginated history query |

> **Reference:** Files in [src/expression-rules/](src/expression-rules/) — each has complete SAIL code

**Test each rule:**
- `ALJHITCL_generateRequestId()` → returns format like `"CR-20260405-0001"`
- `ALJHITCL_getActiveCourses()` → returns list (empty if no test data yet)
- Others: test with sample IDs after inserting test data

---

## PHASE 4: SAIL Interfaces

### Step 4.1: Create IF4 — Admin Add/Edit Course Form

1. **New** > **Interface**
2. Name: `ALJHITCL_AdminAddEditCourseForm`
3. Add **Rule Input**: `ri!course` (Map, not required)
4. Paste the SAIL code from [ALJHITCL_AdminAddEditCourseForm.md](src/interfaces/ALJHITCL_AdminAddEditCourseForm.md)
5. **Test:** Preview in Designer — verify form renders with all fields
6. **Save**

**Wire to Record Type (Record Actions):**
1. Go to `ALJHITCL_TrainingCourse` Record Type > **Actions** tab
2. **Add Record Action** — "Add Course":
   - Label: `Add Course`, Icon: `plus`
   - Type: Form-backed
   - Form: `ALJHITCL_AdminAddEditCourseForm`
   - Rule Input Mapping: `ri!course = null`
   - On Submit: **Write Records** → Insert into `ALJHITCL_TrainingCourse`
     - Map all form fields to record fields
     - Set `createdBy = loggedInUser()`, `createdOn = now()`
   - After Write: `a!syncRecords(recordType!ALJHITCL_TrainingCourse)`
   - Visibility: `ALJHITCL_Admins` only
   - Location: Record list header

3. **Add Related Action** — "Edit Course":
   - Label: `Edit Course`, Icon: `pencil`
   - Form: `ALJHITCL_AdminAddEditCourseForm`
   - Rule Input Mapping: `ri!course = current record data`
   - On Submit: **Write Records** → Update
     - Set `modifiedBy = loggedInUser()`, `modifiedOn = now()`
   - Visibility: `ALJHITCL_Admins` only
   - Location: Record detail view

---

### Step 4.2: Create IF5 — Bulk Upload Form

1. **New** > **Interface**
2. Name: `ALJHITCL_BulkUploadForm`
3. Paste SAIL from [ALJHITCL_BulkUploadForm.md](src/interfaces/ALJHITCL_BulkUploadForm.md)
4. Save

**Note:** This form is used by a process-backed Record Action (PM3). Wire it in Step 5.3.

---

### Step 4.3: Create IF1 — Course Registration Form

1. **New** > **Interface**
2. Name: `ALJHITCL_CourseRegistrationForm`
3. Paste SAIL from [ALJHITCL_CourseRegistrationForm.md](src/interfaces/ALJHITCL_CourseRegistrationForm.md)
4. **Test:** Preview — verify:
   - "Request For" radio (Self/Other) works
   - Course dropdown populates from active courses
   - Course info card appears after selection
   - Auto-generated request title shows
   - Document upload fields work
   - Direct Manager auto-populated
   - Finance Approver picker works
5. Save

**Wire to Record Type (Record Action):**
1. Go to `ALJHITCL_RegistrationRequest` > **Actions** tab
2. **Add Record Action** — "Submit Registration":
   - Label: `Submit Registration`, Icon: `paper-plane`
   - Type: Process-backed
   - Process Model: `ALJHITCL_CourseRegistrationWorkflow` (PM1, created in Phase 5)
   - Form: `ALJHITCL_CourseRegistrationForm`
   - On Submit Field Mapping:
     - `requestId = rule!ALJHITCL_generateRequestId()`
     - `requestTitle = concat("Course Registration - ", courseName, " - ", displayName)`
     - `requestedBy = loggedInUser()`
     - `status = "Pending Approval"`
     - `currentApprovalLevel = 1`
     - `submittedOn = now()`
     - *(map all other fields from form)*
   - Visibility: `ALJHITCL_Users`
   - Location: Record list header

---

### Step 4.4: Create IF2 — Approval Task Form

1. **New** > **Interface**
2. Name: `ALJHITCL_ApprovalTaskForm`
3. Add **Rule Inputs**:
   - `ri!requestId` (Number, required)
   - `ri!approverUser` (Text, required)
   - `ri!currentLevel` (Number, required)
4. Paste SAIL from [ALJHITCL_ApprovalTaskForm.md](src/interfaces/ALJHITCL_ApprovalTaskForm.md)
5. **Test:** Preview with test requestId — verify all 8 sections render
6. Save

---

### Step 4.5: Create IF3 — Additional Actions Form

1. **New** > **Interface**
2. Name: `ALJHITCL_AdditionalActionsForm`
3. Add **Rule Inputs**:
   - `ri!requestId` (Number, required)
   - `ri!currentApprover` (Text, required)
4. Paste SAIL from [ALJHITCL_AdditionalActionsForm.md](src/interfaces/ALJHITCL_AdditionalActionsForm.md)
5. **Test:** Verify all 5 radio options display, user picker shows/hides correctly
6. Save

---

### Step 4.6: Create IF6 — Record Summary Dashboard

1. **New** > **Interface**
2. Name: `ALJHITCL_RecordSummaryDashboard`
3. Paste SAIL from [ALJHITCL_RecordSummaryDashboard.md](src/interfaces/ALJHITCL_RecordSummaryDashboard.md)
4. **Test:** Verify filter bar + grid renders, export button visible
5. Save

**Wire to Record Type:**
1. Go to `ALJHITCL_RegistrationRequest` > **Views** tab
2. Set the **Record List** to use this interface (or configure the Record List directly with the filter/grid pattern from the SAIL code)

---

## PHASE 5: Process Models

### Step 5.1: Create PM1 — Course Registration Workflow

This is the **main workflow**. Follow carefully.

1. **New** > **Process Model**
2. Name: `ALJHITCL_CourseRegistrationWorkflow`
3. Add **Process Variables** (PVs):

| Variable | Type | Parameter | Default |
|----------|------|-----------|---------|
| `pv!requestId` | Number | Input | - |
| `pv!request` | Map | - | - |
| `pv!currentLevel` | Number | - | `1` |
| `pv!approverUser` | Text | - | - |
| `pv!approverDecision` | Text | - | - |
| `pv!approverComments` | Text | - | - |
| `pv!additionalAction` | Text | - | - |
| `pv!targetUser` | Text | - | - |
| `pv!isTerminated` | Boolean | - | `false` |

4. **Build the flow** node by node (refer to [ALJHITCL_CourseRegistrationWorkflow.md](src/process-models/ALJHITCL_CourseRegistrationWorkflow.md)):

**Node 1: Script Task — "Initialize Request"**
- Query the RegistrationRequest record by `pv!requestId`
- Store result in `pv!request`
- Set `pv!currentLevel = 1`
- Set `pv!approverUser = pv!request.directManager`

**Node 2: Write Records — "Create Approver Details"**
- Insert 2 ApproverDetail records:
  - Level 1: `approverUser = pv!request.directManager, sequenceLevel = 1, operation = "AND", numberOfDays = 1`
  - Level 2: `approverUser = pv!request.financeApprover, sequenceLevel = 2, operation = "AND", numberOfDays = 1`

**Node 3: Write Records — "Log History: Request Submitted"**
- Insert into RequestHistory: `action = "Request submitted by [requestedBy]"`, `actionedBy = pv!request.requestedBy`

**Node 4: Sync Records**
- `a!syncRecords` for RegistrationRequest, ApproverDetail, RequestHistory

**Node 5: Send Email — "Notify Direct Manager"**
- To: `pv!request.directManager`
- Subject: `"Action Required: [requestTitle]"`
- Body: Use Template 1 from [email templates](src/email-templates/ALJHITCL_EmailTemplates.md)

**Node 6: User Input Task — "Approval Task"** (APPROVAL_LOOP label)
- Assigned To: `pv!approverUser`
- Form: `ALJHITCL_ApprovalTaskForm` (IF2)
- Task Inputs: `ri!requestId = pv!requestId`, `ri!approverUser = pv!approverUser`, `ri!currentLevel = pv!currentLevel`
- Task Outputs: map to `pv!approverDecision`, `pv!approverComments`, `pv!additionalAction`, `pv!targetUser`
- **Add Boundary Timer** (non-interrupting):
  - Duration: `cons!ALJHITCL_REMINDER_DAYS` days
  - Repeat: Yes
  - On Fire: Send reminder email + log history
- **Add Receive Message Event** (non-interrupting):
  - Listens for terminate signal (correlation: `pv!requestId`)
  - Sets `pv!isTerminated = true`

**Node 7: XOR Gateway — "Terminated?"**
- YES → Go to Terminate End nodes
- NO → Continue to Decision gateway

**Node 8: XOR Gateway — "Decision?"**
Branch on `pv!approverDecision`:

**Branch A: "Approve"**
1. Write Records: Update ApproverDetail (`decision = "Approved"`, `decisionDate = now()`)
2. Write Records: Log History
3. Sync Records
4. XOR: `pv!currentLevel < 2`?
   - **YES (advance to L2):**
     - Script Task: `pv!currentLevel = 2`, `pv!approverUser = pv!request.financeApprover`
     - Write Records: Update request `currentApprovalLevel = 2`
     - Send Email: Notify Finance Approver (Template 2)
     - Send Email: Notify Requester L1 Approved (Template 3)
     - **Loop back to Node 6** (APPROVAL_LOOP)
   - **NO (Final Approval):**
     - Write Records: Update request `status = "Approved"`, `completedOn = now()`
     - Send Email: Notify Requester Final (Template 4)
     - Sync Records
     - **END**

**Branch B: "Reject"**
1. Write Records: Update ApproverDetail (`decision = "Rejected"`)
2. Write Records: Update request (`status = "Rejected"`, `completedOn = now()`)
3. Write Records: Log History
4. Send Email: Notify Requester Rejected (Template 5)
5. Sync Records
6. **END**

**Branch C: "AdditionalAction"**
1. Start Subprocess: `ALJHITCL_AdditionalActionsSubProcess` (PM2, synchronous)
   - Pass: `pv!requestId`, `pv!additionalAction`, `pv!approverUser`, `pv!approverComments`, `pv!targetUser`, `pv!currentLevel`
   - Receive: `pv!resumeAtLevel`
2. Script Task: Set approver based on action type:
   - ReturnToRequester → `pv!currentLevel = 1`, `pv!approverUser = directManager`
   - ReAssign → `pv!approverUser = pv!targetUser`
   - Others → keep same
3. **Loop back to Node 6** (APPROVAL_LOOP)

**Branch D: "Save"**
- **Loop back to Node 6** (task stays, form state saved)

**Terminate End Nodes:**
1. Write Records: Update request `status = "Cancelled"`
2. Write Records: Log History
3. Send Email: Notify all parties (Template 8)
4. Sync Records
5. **Terminate Process End** (kills all threads including timer)

**Security:** `ALJHITCL_Admins` → Administrator, `ALJHITCL_Users` → Initiator

> **Reference:** [ALJHITCL_CourseRegistrationWorkflow.md](src/process-models/ALJHITCL_CourseRegistrationWorkflow.md)

---

### Step 5.2: Create PM2 — Additional Actions SubProcess

1. **New** > **Process Model**
2. Name: `ALJHITCL_AdditionalActionsSubProcess`
3. Add PVs: `pv!requestId`, `pv!action`, `pv!currentApprover`, `pv!comments`, `pv!targetUser`, `pv!currentLevel` (all Input), `pv!resumeAtLevel` (Output)
4. Build 5 branches from XOR gateway based on `pv!action`:
   - **AskMoreInfo:** Log → Email requester → User task (provide info) → Log → Email approver
   - **ReAssign:** Update ApproverDetail → Log → Email both parties
   - **ReturnToRequester:** Update status → Log → Email → User task (revise) → Log → Email
   - **SendBackForCorrection:** Log → Email → User task (correct) → Log → Email
   - **RequestPriorApproval:** Create ApproverDetail → Log → Email → User task (recommend) → Update → Log → Email

**Security:** `ALJHITCL_Admins` → Administrator only

> **Reference:** [ALJHITCL_AdditionalActionsSubProcess.md](src/process-models/ALJHITCL_AdditionalActionsSubProcess.md)

---

### Step 5.3: Create PM3 — Bulk Course Upload

1. **New** > **Process Model**
2. Name: `ALJHITCL_BulkCourseUpload`
3. Add PVs: `pv!uploadedDocument` (Document, Input), `pv!uploadedBy` (Text, Input), `pv!validationErrors` (List of Map), `pv!validCourses` (List of Map), `pv!resultMessage` (Text, Output)
4. Build flow: Parse Excel → Validate columns → Validate rows (via `rule!ALJHITCL_validateExcelUpload`) → XOR (errors?) → Insert or return errors

**Wire to Record Type:**
- Go to `ALJHITCL_TrainingCourse` > **Actions** > Add "Bulk Upload Courses"
  - Type: Process-backed
  - Process: `ALJHITCL_BulkCourseUpload`
  - Form: `ALJHITCL_BulkUploadForm` (IF5)
  - Visibility: `ALJHITCL_Admins` only

> **Reference:** [ALJHITCL_BulkCourseUpload.md](src/process-models/ALJHITCL_BulkCourseUpload.md)

---

### Step 5.4: Create PM5 — Terminate Request

1. **New** > **Process Model**
2. Name: `ALJHITCL_TerminateRequest`
3. Add PVs: `pv!requestId` (Number, Input), `pv!reason` (Text, Input), `pv!cancelledBy` (Text, Input)
4. Build flow: Validate → Update status to "Cancelled" → Log history → Send message event to PM1 → Email approvers → Sync

**Wire to Record Type:**
- Go to `ALJHITCL_RegistrationRequest` > **Actions** > Add "Terminate Request"
  - Type: Process-backed (Related Action)
  - Process: `ALJHITCL_TerminateRequest`
  - Form: Simple form with reason field + CONFIRM/CANCEL buttons
  - Visibility Expression:
    ```sail
    and(
      loggedInUser() = rv!record[recordType!ALJHITCL_RegistrationRequest.fields.requestedBy],
      contains(
        {"Pending Approval", "Returned"},
        rv!record[recordType!ALJHITCL_RegistrationRequest.fields.status]
      )
    )
    ```
  - Location: Record detail view

> **Reference:** [ALJHITCL_TerminateRequest.md](src/process-models/ALJHITCL_TerminateRequest.md)

---

## PHASE 6: Record Views & Site

### Step 6.1: Configure Record Views

**ALJHITCL_TrainingCourse:**
1. Go to Record Type > **Views** tab
2. **Summary View:** Card showing courseName, trainingProvider, courseCategory (badge), costSAR, status (color-coded)
3. **Detail View:** 4 sections — Basic Info, Schedule, Cost, Audit

**ALJHITCL_RegistrationRequest:**
1. **Summary View:** requestId, requestTitle, status badge, course name, submitted date
2. **Detail View:** Reuses sections from IF2 in read-only mode:
   - Requester Details, Request Details, Course Info card
   - Approver Details table, Additional Approver Details
   - Memo Documents, Supporting Documents
   - Request History (paginated, 10/page)

### Step 6.2: Create the Site

1. Go to **Appian Designer** > **New** > **Site**
2. Name: `ALJHITCL E Approval`
3. Add pages:
   - **My Requests:** Record list for ALJHITCL_RegistrationRequest (filtered to current user)
   - **Course Catalog:** Record list for ALJHITCL_TrainingCourse
   - **Dashboard:** IF6 (RecordSummaryDashboard)
4. Set site URL path to match `eapproval.alj.com` configuration

---

## PHASE 7: Testing

### Step 7.1: Insert Test Data

1. Add 3-5 test courses via the "Add Course" action or directly in DB
2. Verify courses appear in record list

### Step 7.2: Test Happy Path (TC-067)

1. Login as regular user (ALJHITCL_Users member)
2. Submit a registration for a course
3. Verify: Request ID generated, status = "Pending Approval"
4. Login as the Direct Manager
5. Find the approval task in Tempo > Tasks
6. Review and click **APPROVE**
7. Verify: L1 approved, Finance Approver gets task
8. Login as Finance Approver
9. Review and click **APPROVE**
10. Verify: Status = "Approved", requester gets email

### Step 7.3: Test All Scenarios

Follow the test plans in:
- [ALJHITCL_SecurityValidation.md](src/testing/ALJHITCL_SecurityValidation.md) — TC-063 to TC-066
- [ALJHITCL_E2EScenarios.md](src/testing/ALJHITCL_E2EScenarios.md) — TC-067 to TC-074
- [ALJHITCL_PerformanceEdgeCases.md](src/testing/ALJHITCL_PerformanceEdgeCases.md) — TC-075 to TC-078

---

## PHASE 8: Deployment Checklist

Before promoting to UAT/PROD:

- [ ] All 5 database tables created
- [ ] All 4 security groups created and populated
- [ ] All 10 constants configured (environment-specific values updated)
- [ ] All 5 Record Types with Data Sync enabled and relationships configured
- [ ] All 14 Expression Rules tested
- [ ] All 6 Interfaces rendering correctly
- [ ] All 4 Process Models deployed and tested
- [ ] Record Actions wired (3 on TrainingCourse, 2 on RegistrationRequest)
- [ ] Record-Level Security verified per group
- [ ] Email templates verified
- [ ] Bulk upload template Excel uploaded
- [ ] Import Customization File (ICF) prepared for environment-specific constants
- [ ] All 78 test cases passed

---

## Quick Reference: Object Inventory

| # | Object | Type | Spec File |
|---|--------|------|-----------|
| 1 | ALJHITCL_TrainingCourse | Record Type | [src/record-types/ALJHITCL_TrainingCourse.md](src/record-types/ALJHITCL_TrainingCourse.md) |
| 2 | ALJHITCL_RegistrationRequest | Record Type | [src/record-types/ALJHITCL_RegistrationRequest.md](src/record-types/ALJHITCL_RegistrationRequest.md) |
| 3 | ALJHITCL_ApproverDetail | Record Type | [src/record-types/ALJHITCL_ApproverDetail.md](src/record-types/ALJHITCL_ApproverDetail.md) |
| 4 | ALJHITCL_RequestDocument | Record Type | [src/record-types/ALJHITCL_RequestDocument.md](src/record-types/ALJHITCL_RequestDocument.md) |
| 5 | ALJHITCL_RequestHistory | Record Type | [src/record-types/ALJHITCL_RequestHistory.md](src/record-types/ALJHITCL_RequestHistory.md) |
| 6 | ALJHITCL_getDirectManager | Expression Rule | [src/expression-rules/ALJHITCL_getDirectManager.md](src/expression-rules/ALJHITCL_getDirectManager.md) |
| 7 | ALJHITCL_generateRequestId | Expression Rule | [src/expression-rules/ALJHITCL_generateRequestId.md](src/expression-rules/ALJHITCL_generateRequestId.md) |
| 8 | ALJHITCL_getActiveCourses | Expression Rule | [src/expression-rules/ALJHITCL_getActiveCourses.md](src/expression-rules/ALJHITCL_getActiveCourses.md) |
| 9 | ALJHITCL_getCourseById | Expression Rule | [src/expression-rules/ALJHITCL_getCourseById.md](src/expression-rules/ALJHITCL_getCourseById.md) |
| 10 | ALJHITCL_getApproverDetails | Expression Rule | [src/expression-rules/ALJHITCL_getApproverDetails.md](src/expression-rules/ALJHITCL_getApproverDetails.md) |
| 11 | ALJHITCL_getAdditionalApprovers | Expression Rule | [src/expression-rules/ALJHITCL_getAdditionalApprovers.md](src/expression-rules/ALJHITCL_getAdditionalApprovers.md) |
| 12 | ALJHITCL_calculateApprovalDays | Expression Rule | [src/expression-rules/ALJHITCL_calculateApprovalDays.md](src/expression-rules/ALJHITCL_calculateApprovalDays.md) |
| 13 | ALJHITCL_getUserDisplayName | Expression Rule | [src/expression-rules/ALJHITCL_getUserDisplayName.md](src/expression-rules/ALJHITCL_getUserDisplayName.md) |
| 14 | ALJHITCL_courseCodeExists | Expression Rule | [src/expression-rules/ALJHITCL_courseCodeExists.md](src/expression-rules/ALJHITCL_courseCodeExists.md) |
| 15 | ALJHITCL_suggestUsers | Expression Rule | [src/expression-rules/ALJHITCL_suggestUsers.md](src/expression-rules/ALJHITCL_suggestUsers.md) |
| 16 | ALJHITCL_getSBUTemplate | Expression Rule | [src/expression-rules/ALJHITCL_getSBUTemplate.md](src/expression-rules/ALJHITCL_getSBUTemplate.md) |
| 17 | ALJHITCL_validateExcelUpload | Expression Rule | [src/expression-rules/ALJHITCL_validateExcelUpload.md](src/expression-rules/ALJHITCL_validateExcelUpload.md) |
| 18 | ALJHITCL_getRequestsByStatus | Expression Rule | [src/expression-rules/ALJHITCL_getRequestsByStatus.md](src/expression-rules/ALJHITCL_getRequestsByStatus.md) |
| 19 | ALJHITCL_getRequestHistory | Expression Rule | [src/expression-rules/ALJHITCL_getRequestHistory.md](src/expression-rules/ALJHITCL_getRequestHistory.md) |
| 20 | ALJHITCL_CourseRegistrationForm | Interface (IF1) | [src/interfaces/ALJHITCL_CourseRegistrationForm.md](src/interfaces/ALJHITCL_CourseRegistrationForm.md) |
| 21 | ALJHITCL_ApprovalTaskForm | Interface (IF2) | [src/interfaces/ALJHITCL_ApprovalTaskForm.md](src/interfaces/ALJHITCL_ApprovalTaskForm.md) |
| 22 | ALJHITCL_AdditionalActionsForm | Interface (IF3) | [src/interfaces/ALJHITCL_AdditionalActionsForm.md](src/interfaces/ALJHITCL_AdditionalActionsForm.md) |
| 23 | ALJHITCL_AdminAddEditCourseForm | Interface (IF4) | [src/interfaces/ALJHITCL_AdminAddEditCourseForm.md](src/interfaces/ALJHITCL_AdminAddEditCourseForm.md) |
| 24 | ALJHITCL_BulkUploadForm | Interface (IF5) | [src/interfaces/ALJHITCL_BulkUploadForm.md](src/interfaces/ALJHITCL_BulkUploadForm.md) |
| 25 | ALJHITCL_RecordSummaryDashboard | Interface (IF6) | [src/interfaces/ALJHITCL_RecordSummaryDashboard.md](src/interfaces/ALJHITCL_RecordSummaryDashboard.md) |
| 26 | ALJHITCL_CourseRegistrationWorkflow | Process Model (PM1) | [src/process-models/ALJHITCL_CourseRegistrationWorkflow.md](src/process-models/ALJHITCL_CourseRegistrationWorkflow.md) |
| 27 | ALJHITCL_AdditionalActionsSubProcess | Process Model (PM2) | [src/process-models/ALJHITCL_AdditionalActionsSubProcess.md](src/process-models/ALJHITCL_AdditionalActionsSubProcess.md) |
| 28 | ALJHITCL_BulkCourseUpload | Process Model (PM3) | [src/process-models/ALJHITCL_BulkCourseUpload.md](src/process-models/ALJHITCL_BulkCourseUpload.md) |
| 29 | ALJHITCL_ReminderTimer | Boundary Timer (PM4) | [src/process-models/ALJHITCL_ReminderTimer.md](src/process-models/ALJHITCL_ReminderTimer.md) |
| 30 | ALJHITCL_TerminateRequest | Process Model (PM5) | [src/process-models/ALJHITCL_TerminateRequest.md](src/process-models/ALJHITCL_TerminateRequest.md) |
| 31 | Email Templates | 8 templates | [src/email-templates/ALJHITCL_EmailTemplates.md](src/email-templates/ALJHITCL_EmailTemplates.md) |
