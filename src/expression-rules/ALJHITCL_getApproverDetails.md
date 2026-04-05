# Expression Rule: ALJHITCL_getApproverDetails

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_getApproverDetails
- **Description:** Returns primary (non-prior) approvers for a given request, sorted by sequence level. Used to display the Approver Details table in IF2.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| requestId | Number (Integer) | Yes |

### Definition (SAIL)

```sail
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

### Test Cases

| Input | Expected Output |
|-------|----------------|
| Request with 2 approvers (L1+L2) | List of 2 records, L1 first |
| Request with no approvers | Empty list |
| null | Error |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF2 (Approver Details table), PM1 (approval level routing)
**Test Cases Covered:** TC-031 (approver details table display)
