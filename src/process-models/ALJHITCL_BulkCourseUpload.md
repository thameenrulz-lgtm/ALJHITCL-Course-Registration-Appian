# Process Model: ALJHITCL_BulkCourseUpload (PM3)

## Appian Designer Steps

Navigate to: Appian Designer > New > Process Model

### Basic Configuration
- **Name:** ALJHITCL_BulkCourseUpload
- **Display Name:** Bulk Course Upload
- **Description:** Process-backed Record Action for bulk course creation from Excel upload. Parses, validates, and inserts courses.
- **Folder:** ALJHITCL > Process Models

### Trigger
- **Type:** Process-backed Record Action from Admin Bulk Upload form (IF5)

### Process Variables

| Variable | Type | Direction | Default | Purpose |
|----------|------|-----------|---------|---------|
| pv!uploadedDocument | Document | Input | - | Excel file uploaded by admin |
| pv!uploadedBy | Text | Input | - | Admin username (loggedInUser()) |
| pv!validationErrors | List of Map | Internal | {} | Row-level errors |
| pv!validCourses | List of Map | Internal | {} | Valid rows to insert |
| pv!resultMessage | Text | Output | - | Success/error summary for IF5 |

### Flow (Pseudo-BPMN)

```
START (Admin uploads Excel via IF5)
  │
  ├─ [Script Task] "Parse Excel Document"
  │   → Use readexcelsheet() or document parsing plugin
  │   → Extract all rows into list of maps
  │   → If file is empty (headers only):
  │       pv!resultMessage = "No data rows found in the uploaded file"
  ��       GOTO END
  ��
  ├─ [Script Task] "Validate Column Structure"
  │   → Required columns: courseCode, courseName, trainingProvider,
  │                        courseCategory, costSAR
  │   → If any required column missing:
  │       pv!resultMessage = "Required column '[name]' is missing"
  │       GOTO END
  │
  ├─ [Script Task] "Validate Each Row"
  │   → Call rule!ALJHITCL_validateExcelUpload(rows)
  │   → Separate results into pv!validCourses and pv!validationErrors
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
  │   ���   └─ END
  │   │
  │   └─ [NO: All Valid]
  │       ��─ [Write Records] "Bulk Insert Courses"
  │       │   → a!forEach on pv!validCourses:
  │       │     Insert into ALJHITCL_TrainingCourse:
  │       │       All mapped fields from Excel
  │       │       + createdBy: pv!uploadedBy
  │       │       + createdOn: now()
  │       │       + status: "Active"
  │       │
  │       ├─ [Sync Records] recordType!ALJHITCL_TrainingCourse
  │       │
  │       ├─ pv!resultMessage = concat(
  │       │     length(pv!validCourses),
  │       │     " courses uploaded successfully."
  │       │   )
  ��       └─ END
```

### Validation Rules (via ER12)

| Check | Field | Error Message |
|-------|-------|---------------|
| Required | courseCode | "Course Code is required" |
| Required | courseName | "Course Name is required" |
| Required | trainingProvider | "Training Provider is required" |
| Positive | costSAR | "Cost must be a positive number" |
| Valid category | courseCategory | "Invalid category" |
| Date range | endDate vs startDate | "End Date must be on or after Start Date" |
| Unique | courseCode | "Course Code 'X' already exists" |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |

---

**Test Cases Covered:** TC-007 (bulk upload success), TC-008 (duplicate code), TC-009 (required field validation), TC-010 (template download), TC-011 (invalid file type), TC-012 (empty file)
