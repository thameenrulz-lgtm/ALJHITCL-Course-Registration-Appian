# Expression Rule: ALJHITCL_getActiveCourses

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_getActiveCourses
- **Description:** Returns all active training courses sorted by name. Used by course dropdown in registration form (IF1).
- **Folder:** ALJHITCL > Rules

### Rule Inputs

None (no inputs required)

### Definition (SAIL)

```sail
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

### Test Cases

| Scenario | Expected Output |
|----------|----------------|
| Active courses exist | List of active course records sorted by name |
| No active courses | Empty list |
| Mix of Active/Inactive | Only Active courses returned |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF1 (course selection dropdown), IF6 (course filter dropdown)
**Test Cases Covered:** TC-016 (course selection in registration form)
