# Record Type: ALJHITCL_TrainingCourse

## Appian Designer Steps

Navigate to: Appian Designer > New > Record Type

### Basic Configuration
- **Name:** ALJHITCL_TrainingCourse
- **Display Name (Singular):** Training Course
- **Display Name (Plural):** Training Courses
- **Description:** Training course catalog managed by ALJHITCL administrators. Contains all available training courses with details like provider, cost, schedule, and capacity.

### Data Source
- **Source Type:** Database
- **Data Source:** (Select your Appian data source connected to MariaDB)
- **Table:** ALJHITCL_TrainingCourse
- **Primary Key Field:** id
- **Data Sync:** ENABLED

### Source Fields (auto-mapped from table)

| Field | Type | Notes |
|-------|------|-------|
| id | Number (Integer) | PK, auto-increment |
| courseCode | Text | Unique, required |
| courseName | Text | Required |
| courseDescription | Text | Paragraph |
| trainingProvider | Text | Required |
| courseCategory | Text | Technical/Soft Skills/Compliance/Leadership/Other |
| durationValue | Number (Integer) | |
| durationUnit | Text | Hours/Days |
| costSAR | Number (Decimal) | Required, > 0 |
| startDate | Date | |
| endDate | Date | Must be >= startDate |
| location | Text | Physical location or "Online" |
| maxCapacity | Number (Integer) | |
| status | Text | Active/Inactive, default Active |
| createdBy | Text | Username |
| createdOn | Date and Time | Auto-set |
| modifiedBy | Text | Username |
| modifiedOn | Date and Time | Auto-update |

### Custom Fields
None required.

### Relationships
None on this record type. (ALJHITCL_RegistrationRequest references this via courseId.)

---

### Record List Configuration
- **Default Sort:** courseName ASC
- **Columns Displayed:**
  - courseCode
  - courseName
  - trainingProvider
  - courseCategory
  - costSAR
  - durationValue + durationUnit (formatted as "N Hours/Days")
  - status

- **User Filters:**
  - Category (dropdown: Technical, Soft Skills, Compliance, Leadership, Other)
  - Status (dropdown: Active, Inactive)
  - Provider (text search)

---

### Record Views

#### Summary View
Card layout showing:
- courseName (title)
- trainingProvider
- courseCategory (badge)
- costSAR (formatted with "SAR" suffix)
- status (color-coded: Active=green, Inactive=grey)

#### Detail View
Full record detail with all 18 fields in organized sections:
- Section 1: Basic Info (code, name, description, provider, category)
- Section 2: Schedule (duration, dates, location, capacity)
- Section 3: Cost (costSAR)
- Section 4: Audit (createdBy, createdOn, modifiedBy, modifiedOn, status)

---

### Record Actions

#### 1. Add Course (Record Action)
- **Type:** Record Action (form-backed)
- **Label:** "Add Course"
- **Icon:** plus
- **Form:** ALJHITCL_AdminAddEditCourseForm (IF4)
- **Rule Input Mapping:** ri!course = null (new course)
- **On Submit:**
  - Write Records: Insert into ALJHITCL_TrainingCourse
  - Set createdBy = loggedInUser(), createdOn = now()
  - Sync Records: a!syncRecords(recordType!ALJHITCL_TrainingCourse)
- **Visibility:** ALJHITCL_Admins only
- **Location:** Record list header

#### 2. Edit Course (Related Action)
- **Type:** Related Action (form-backed)
- **Label:** "Edit Course"
- **Icon:** pencil
- **Form:** ALJHITCL_AdminAddEditCourseForm (IF4)
- **Rule Input Mapping:** ri!course = current record data
- **On Submit:**
  - Write Records: Update ALJHITCL_TrainingCourse
  - Set modifiedBy = loggedInUser(), modifiedOn = now()
  - Sync Records
- **Visibility:** ALJHITCL_Admins only
- **Location:** Record detail view

#### 3. Bulk Upload (Record Action)
- **Type:** Record Action (process-backed)
- **Label:** "Bulk Upload Courses"
- **Icon:** upload
- **Process Model:** ALJHITCL_BulkCourseUpload (PM3)
- **Form:** ALJHITCL_BulkUploadForm (IF5)
- **Visibility:** ALJHITCL_Admins only
- **Location:** Record list header

---

### Record-Level Security

| Group | Filter | Access |
|-------|--------|--------|
| ALJHITCL_Admins | No filter (all records) | Full access |
| ALJHITCL_Users | `status = "Active"` | Read-only (active courses only) |
| ALJHITCL_Approvers | `status = "Active"` | Read-only |
| ALJHITCL_Viewers | No filter (all records) | Read-only |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Test Cases Covered:** TC-001 to TC-012 (Course Catalog Management)
