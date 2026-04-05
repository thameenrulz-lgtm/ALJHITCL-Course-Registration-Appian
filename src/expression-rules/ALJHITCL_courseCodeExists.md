# Expression Rule: ALJHITCL_courseCodeExists

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_courseCodeExists
- **Description:** Checks if a course code already exists in the catalog. Used by IF4 validation and ER12 bulk upload validation.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| code | Text | Yes |

### Definition (SAIL)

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

### Test Cases

| Input | Expected Output |
|-------|----------------|
| "TRN-001" (exists) | true |
| "TRN-999" (not exists) | false |
| null | false |
| "" | false |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF4 (course code uniqueness validation), ER12 (bulk upload duplicate check)
**Test Cases Covered:** TC-003 (duplicate course code validation)
