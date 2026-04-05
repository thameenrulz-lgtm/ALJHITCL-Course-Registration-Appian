# Expression Rule: ALJHITCL_calculateApprovalDays

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_calculateApprovalDays
- **Description:** Calculates total approval days across all primary approvers for a given request. Used for SLA tracking and display.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| requestId | Number (Integer) | Yes |

### Definition (SAIL)

```sail
a!queryRecordType(
  recordType: recordType!ALJHITCL_ApproverDetail,
  fields: a!aggregationFields(
    measures: a!measure(
      field: recordType!ALJHITCL_ApproverDetail.fields.numberOfDays,
      function: "SUM",
      alias: "totalDays"
    )
  ),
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
  )
).data[1].totalDays
```

### Test Cases

| Input | Expected Output |
|-------|----------------|
| Request with 2 approvers (1 day each) | 2 |
| Request with 3 approvers (1, 2, 1 days) | 4 |
| Request with no approvers | null or 0 |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF2 (total approval days display), PM4 (reminder timer calculation)
**Test Cases Covered:** TC-032 (approval days calculation)
