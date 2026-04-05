# Expression Rule: ALJHITCL_getAdditionalApprovers

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_getAdditionalApprovers
- **Description:** Returns prior/additional approvers for a given request. These are approvers added via "Request for Prior Approval" action (isPriorApprover = true).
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
        value: true
      )
    }
  ),
  pagingInfo: a!pagingInfo(startIndex: 1, batchSize: 50)
).data
```

### Test Cases

| Input | Expected Output |
|-------|----------------|
| Request with prior approvers | List of prior approver records |
| Request with no prior approvers | Empty list |
| null | Error |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF2 (Additional Approver Details table)
**Test Cases Covered:** TC-074 (prior approval request and display)
