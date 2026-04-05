# Expression Rule: ALJHITCL_getCourseById

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_getCourseById
- **Description:** Retrieves a single training course record by its ID. Returns the full course record for display in forms and detail views.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| courseId | Number (Integer) | Yes |

### Definition (SAIL)

```sail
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

### Test Cases

| Input | Expected Output |
|-------|----------------|
| Valid course ID (e.g., 1) | Full course record |
| Invalid course ID (e.g., 99999) | null |
| null | Error or null |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF1 (course details card after selection), IF2 (course info display in approval form), IF4 (edit course pre-population)
**Test Cases Covered:** TC-018 (course details auto-populate)
