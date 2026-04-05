# Expression Rule: ALJHITCL_getRequestHistory

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_getRequestHistory
- **Description:** Returns paginated request history for a given request, sorted by actionedOn descending. Used by IF2 Request History table with 10 records per page.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| requestId | Number (Integer) | Yes |

### Definition (SAIL)

```sail
a!queryRecordType(
  recordType: recordType!ALJHITCL_RequestHistory,
  filters: a!queryFilter(
    field: recordType!ALJHITCL_RequestHistory.fields.requestId,
    operator: "=",
    value: ri!requestId
  ),
  pagingInfo: a!pagingInfo(
    startIndex: 1,
    batchSize: 10,
    sort: a!sortInfo(
      field: recordType!ALJHITCL_RequestHistory.fields.actionedOn,
      ascending: false
    )
  )
)
```

### Notes
- Returns the full `a!queryRecordType` result (not just `.data`) to support pagination in the grid
- Default batchSize of 10 matches the IF2 Request History table pagination requirement
- The calling interface (IF2) can override pagingInfo for different page sizes or startIndex

### Test Cases

| Input | Expected Output |
|-------|----------------|
| Request with 25 history entries | First 10 entries, most recent first |
| Request with 5 history entries | All 5 entries, most recent first |
| Request with no history | Empty result set |
| null | Error |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF2 (Request History table with pagination)
**Test Cases Covered:** TC-062 (request history pagination — 1-10 of N, sortable by actionedOn)
