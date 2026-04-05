# ALJHITCL Security Configuration

## Appian Designer Steps

### Step 1: Create Security Groups

Navigate to: Appian Designer > New > Group

#### Group 1: ALJHITCL_Admins
- **Name:** ALJHITCL_Admins
- **Description:** Full admin access to ALJHITCL Course Registration app. Manages course catalog, views all records/reports, configures application.
- **Group Type:** Custom
- **Parent Group:** (Application root group)
- **Default Members:** ALJHITCL Admin staff usernames

#### Group 2: ALJHITCL_Users
- **Name:** ALJHITCL_Users
- **Description:** ALJ Associates who can submit course registration requests and view their own request records.
- **Group Type:** Custom
- **Parent Group:** (Application root group)
- **Default Members:** All ALJ Associates

#### Group 3: ALJHITCL_Approvers
- **Name:** ALJHITCL_Approvers
- **Description:** Managers and Finance staff who review and act on approval tasks. Can view requests assigned to them.
- **Group Type:** Custom
- **Parent Group:** (Application root group)
- **Default Members:** Management + Finance staff

#### Group 4: ALJHITCL_Viewers
- **Name:** ALJHITCL_Viewers
- **Description:** HR and Leadership with read-only access to all records and reports.
- **Group Type:** Custom
- **Parent Group:** (Application root group)
- **Default Members:** HR, Leadership

---

### Step 2: Configure Application Security

Navigate to: Application > Security

| Role | Group |
|------|-------|
| Administrator | ALJHITCL_Admins |
| Editor | (Developers only -- not end users) |
| Viewer | ALJHITCL_Users, ALJHITCL_Approvers, ALJHITCL_Viewers |

---

### Step 3: Object Security (applied per object in later tasks)

| Object Type | ALJHITCL_Admins | ALJHITCL_Users | ALJHITCL_Approvers | ALJHITCL_Viewers |
|-------------|-----------------|----------------|---------------------|-------------------|
| Record Types | Administrator | Viewer | Viewer | Viewer |
| Process Models (PM1, PM5) | Administrator | Initiator | Viewer | -- |
| Process Models (PM2, PM3) | Administrator | -- | -- | -- |
| Interfaces | Administrator | Viewer | Viewer | Viewer |
| Expression Rules | Administrator | Viewer | Viewer | Viewer |
| Constants | Administrator | Viewer | Viewer | Viewer |

---

### Step 4: Record-Level Security (configured on each Record Type)

#### ALJHITCL_TrainingCourse
- **ALJHITCL_Users:** Source filter -> `status = "Active"` (only see active courses)
- **ALJHITCL_Admins:** No filter (all records)
- **ALJHITCL_Viewers:** No filter (all records, read-only)

#### ALJHITCL_RegistrationRequest
- **ALJHITCL_Users:** Source filter -> `requestedBy = loggedInUser()` (own records only)
- **ALJHITCL_Approvers:** Source filter -> exists in ApproverDetail.approverUser for that request
- **ALJHITCL_Admins:** No filter (all records)
- **ALJHITCL_Viewers:** No filter (all records, read-only)

#### ALJHITCL_ApproverDetail
- Inherits visibility from parent RegistrationRequest record-level security

#### ALJHITCL_RequestDocument
- Inherits visibility from parent RegistrationRequest record-level security

#### ALJHITCL_RequestHistory
- Inherits visibility from parent RegistrationRequest record-level security

---

### Step 5: Security Verification Checklist

Before deployment, verify:

- [ ] All 4 groups created with correct members
- [ ] Application security roles assigned
- [ ] All Record Types have record-level security configured
- [ ] Process Models restrict "Start" to appropriate groups
- [ ] Admin functions (Add Course, Bulk Upload) restricted to ALJHITCL_Admins
- [ ] Regular users can only see their own requests
- [ ] Viewers have read-only access (no action buttons visible)
- [ ] Test with non-admin user to verify security works as expected

**Test Cases Covered:** TC-063, TC-064, TC-065, TC-066
