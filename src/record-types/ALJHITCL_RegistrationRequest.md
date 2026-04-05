# Record Type: ALJHITCL_RegistrationRequest

## Appian Designer Steps

Navigate to: Appian Designer > New > Record Type

### Basic Configuration
- **Name:** ALJHITCL_RegistrationRequest
- **Display Name (Singular):** Registration Request
- **Display Name (Plural):** Registration Requests
- **Description:** Course registration requests submitted by ALJ associates. Tracks the full lifecycle from submission through 2-level approval to completion.

### Data Source
- **Source Type:** Database
- **Data Source:** (Select your Appian data source)
- **Table:** ALJHITCL_RegistrationRequest
- **Primary Key Field:** id
- **Data Sync:** ENABLED

### Source Fields (auto-mapped from table)

All 30 columns from the DDL are auto-mapped. Key fields:
- requestId (Text, unique, auto-generated CR-YYYYMMDD-NNNN)
- requestTitle (Text, auto-generated)
- status (Text: Draft/Pending Approval/Approved/Rejected/Returned/Cancelled)
- courseId (Number, FK to TrainingCourse)
- directManager (Text, auto-resolved)
- financeApprover (Text, manually selected)

---

### Relationships

#### 1. course (Many-to-One)
- **Related Record Type:** ALJHITCL_TrainingCourse
- **This Record's Field:** courseId
- **Related Record's Field:** id
- **Common Fields Available:**
  - courseName, courseCode, trainingProvider, costSAR
  - durationValue, durationUnit, startDate, endDate, location
- **Used by:** IF1 (course details card), IF2 (course info in approval form), IF6 (grid columns)

#### 2. approverDetails (One-to-Many)
- **Related Record Type:** ALJHITCL_ApproverDetail
- **This Record's Field:** id
- **Related Record's Field:** requestId
- **Used by:** IF2 (Approver Details table, Additional Approver Details table)

#### 3. documents (One-to-Many)
- **Related Record Type:** ALJHITCL_RequestDocument
- **This Record's Field:** id
- **Related Record's Field:** requestId
- **Used by:** IF2 (Memo Documents table, Supporting Documents table)

#### 4. history (One-to-Many)
- **Related Record Type:** ALJHITCL_RequestHistory
- **This Record's Field:** id
- **Related Record's Field:** requestId
- **Used by:** IF2 (Request History table with pagination)

---

### Record List Configuration (used by IF6)
- **Default Sort:** submittedOn DESC
- **Columns:**
  - requestId (link to detail view)
  - requestTitle
  - requestedBy (display name via relationship or expression)
  - course.courseName (via relationship)
  - course.costSAR (via relationship)
  - submittedOn (formatted dd MMM yyyy)
  - status (color-coded rich text)

- **User Filters:**
  - Status (dropdown: Pending Approval, Approved, Rejected, Returned, Cancelled)
  - Date range (From/To date pickers)
  - Course (dropdown from active courses)
  - Department/SBU (text)

- **Export:** Enabled (showExportButton: true) for TC-061

---

### Record Views

#### Summary View
Card showing: requestId, requestTitle, status badge, course name, submitted date

#### Detail View
Full request detail reusing sections from IF2 in read-only mode:
- Requester Details section
- Request Details section
- Course Info card
- Approver Details table
- Additional Approver Details table
- Memo Documents table
- Supporting Documents table
- Request History table (paginated, 10 per page)

---

### Record Actions

#### 1. Submit Registration (Record Action, process-backed)
- **Label:** "Submit Registration"
- **Icon:** paper-plane
- **Process Model:** ALJHITCL_CourseRegistrationWorkflow (PM1)
- **Form:** ALJHITCL_CourseRegistrationForm (IF1)
- **On Submit Field Mapping:**
  - requestId = rule!ALJHITCL_generateRequestId()
  - requestTitle = concat("Course Registration - ", courseName, " - ", displayName)
  - requestedBy = loggedInUser()
  - requestedForUser = selected beneficiary or loggedInUser()
  - directManager = rule!ALJHITCL_getDirectManager(loggedInUser())
  - selectedTemplate = rule!ALJHITCL_getSBUTemplate(loggedInUser())
  - status = "Pending Approval"
  - currentApprovalLevel = 1
  - departmentRequired = "Finance"
  - submittedOn = now()
  - createdBy = loggedInUser()
  - createdOn = now()
- **Visibility:** ALJHITCL_Users
- **Location:** Record list header

#### 2. Terminate Request (Related Action, process-backed)
- **Label:** "Terminate Request"
- **Icon:** times-circle
- **Process Model:** ALJHITCL_TerminateRequest (PM5)
- **Form:** Simple form with:
  - Reason paragraph field (required)
  - CONFIRM and CANCEL buttons
- **Visibility Expression:**
```sail
and(
  loggedInUser() = rv!record[recordType!ALJHITCL_RegistrationRequest.fields.requestedBy],
  contains(
    {"Pending Approval", "Returned"},
    rv!record[recordType!ALJHITCL_RegistrationRequest.fields.status]
  )
)
```
- **Location:** Record detail view

---

### Record-Level Security

| Group | Filter Expression | Access |
|-------|------------------|--------|
| ALJHITCL_Users | `requestedBy = loggedInUser()` | Own records only |
| ALJHITCL_Approvers | User appears in ApproverDetail.approverUser for the request | Assigned requests |
| ALJHITCL_Admins | No filter | All records |
| ALJHITCL_Viewers | No filter | All records (read-only via object security) |

#### Approver Security Rule Expression
```sail
/* Record-Level Security for ALJHITCL_Approvers group */
a!queryFilter(
  field: recordType!ALJHITCL_RegistrationRequest.relationships.approverDetails.fields.approverUser,
  operator: "=",
  value: loggedInUser()
)
```

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Test Cases Covered:** TC-013 to TC-025 (Registration), TC-057 to TC-062 (Records/Reports)
