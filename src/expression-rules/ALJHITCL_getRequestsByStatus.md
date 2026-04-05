# Expression Rule: ALJHITCL_getRequestsByStatus

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_getRequestsByStatus
- **Description:** Queries registration requests filtered by status and optionally by user. Returns records with related course data for dashboard and report views.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| status | Text | No |
| userId | Text | No |

### Definition (SAIL)

```sail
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

### Test Cases

| Input (status, userId) | Expected Output |
|------------------------|----------------|
| "Pending Approval", null | All pending requests |
| "Approved", "john.doe" | John's approved requests only |
| null, null | All requests (up to 100) |
| "Cancelled", "nonexistent" | Empty list |

### Notes
- Uses `isValid` parameter on filters to make both inputs optional
- When both are null, returns all requests (respecting Record-Level Security)
- Sorted by submittedOn DESC (most recent first)
- Includes related course data via relationship traversal

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF6 (Record Summary Dashboard queries), Reports
**Test Cases Covered:** TC-057 (filter by status), TC-058 (filter by user), TC-059 (combined filters)
