# Expression Rule: ALJHITCL_generateRequestId

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_generateRequestId
- **Description:** Generates a unique request ID in the format "CR-YYYYMMDD-NNNN" where NNNN is a zero-padded sequential counter for the current day.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

None (no inputs required)

### Definition (SAIL)

```sail
a!localVariables(
  local!todayStr: datetext(today(), "yyyyMMdd"),
  local!todayCount: a!queryRecordType(
    recordType: recordType!ALJHITCL_RegistrationRequest,
    fields: a!aggregationFields(
      measures: a!measure(
        field: recordType!ALJHITCL_RegistrationRequest.fields.id,
        function: "COUNT",
        alias: "cnt"
      )
    ),
    filters: a!queryLogicalExpression(
      operator: "AND",
      filters: {
        a!queryFilter(
          field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
          operator: ">=",
          value: todatetime(concat(local!todayStr, " 00:00:00"))
        ),
        a!queryFilter(
          field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
          operator: "<",
          value: todatetime(concat(
            datetext(caladddays(today(), 1), "yyyyMMdd"),
            " 00:00:00"))
        )
      }
    )
  ).data[1].cnt,

  concat(
    cons!ALJHITCL_REQUEST_ID_PREFIX, "-",
    local!todayStr, "-",
    text(local!todayCount + 1, "0000")
  )
)
```

### Test Cases

| Scenario | Expected Output |
|----------|----------------|
| First request of the day | "CR-20260405-0001" |
| Second request of the day | "CR-20260405-0002" |
| 100th request of the day | "CR-20260405-0100" |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** Record Action "Submit Registration" field mapping (requestId = rule!ALJHITCL_generateRequestId())
**Test Cases Covered:** TC-013 (unique request ID generation)
