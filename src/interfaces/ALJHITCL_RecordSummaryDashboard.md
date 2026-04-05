# Interface: ALJHITCL_RecordSummaryDashboard (IF6)

## Appian Designer Steps

Navigate to: Appian Designer > New > Interface

### Basic Configuration
- **Name:** ALJHITCL_RecordSummaryDashboard
- **Description:** Records list view with filters for ALJHITCL_RegistrationRequest. Used by Record Type list view configuration.
- **Folder:** ALJHITCL > Interfaces

### Rule Inputs

None (uses Record Type context and Record-Level Security for data filtering)

### Definition (SAIL)

```sail
a!localVariables(
  local!statusFilter: null,
  local!dateFrom: null,
  local!dateTo: null,
  local!courseFilter: null,

  {
    /* ─── Filter Bar ─── */
    a!columnsLayout(columns: {
      a!columnLayout(contents: {
        a!dropdownField(label: "Status", placeholder: "All Statuses",
          choiceLabels: {"Pending Approval","Approved","Rejected",
                         "Returned","Cancelled"},
          choiceValues: {"Pending Approval","Approved","Rejected",
                         "Returned","Cancelled"},
          value: local!statusFilter, saveInto: local!statusFilter)
      }),
      a!columnLayout(contents: {
        a!dateField(label: "From Date",
          value: local!dateFrom, saveInto: local!dateFrom)
      }),
      a!columnLayout(contents: {
        a!dateField(label: "To Date",
          value: local!dateTo, saveInto: local!dateTo)
      }),
      a!columnLayout(contents: {
        a!dropdownField(label: "Course", placeholder: "All Courses",
          choiceLabels: rule!ALJHITCL_getActiveCourses().courseName,
          choiceValues: rule!ALJHITCL_getActiveCourses().id,
          value: local!courseFilter, saveInto: local!courseFilter,
          searchDisplay: "AUTO")
      })
    }),

    /* ─── Records Grid ─── */
    a!gridField(
      data: a!queryRecordType(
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
              operator: "=", value: local!statusFilter,
              isValid: a!isNotNullOrEmpty(local!statusFilter)),
            a!queryFilter(
              field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
              operator: ">=", value: local!dateFrom,
              isValid: a!isNotNullOrEmpty(local!dateFrom)),
            a!queryFilter(
              field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
              operator: "<=", value: local!dateTo,
              isValid: a!isNotNullOrEmpty(local!dateTo)),
            a!queryFilter(
              field: recordType!ALJHITCL_RegistrationRequest.fields.courseId,
              operator: "=", value: local!courseFilter,
              isValid: a!isNotNullOrEmpty(local!courseFilter))
          }
        ),
        pagingInfo: a!pagingInfo(startIndex: 1, batchSize: 25,
          sort: a!sortInfo(
            field: recordType!ALJHITCL_RegistrationRequest.fields.submittedOn,
            ascending: false))
      ),
      columns: {
        a!gridColumn(label: "Request ID",
          value: a!linkField(links: a!recordLink(
            label: fv!row.requestId,
            recordType: recordType!ALJHITCL_RegistrationRequest,
            identifier: fv!identifier))),
        a!gridColumn(label: "Title", value: fv!row.requestTitle),
        a!gridColumn(label: "Requested By",
          value: rule!ALJHITCL_getUserDisplayName(fv!row.requestedBy)),
        a!gridColumn(label: "Course",
          value: fv!row[recordType!ALJHITCL_RegistrationRequest
            .relationships.course.fields.courseName]),
        a!gridColumn(label: "Cost (SAR)",
          value: fv!row[recordType!ALJHITCL_RegistrationRequest
            .relationships.course.fields.costSAR]),
        a!gridColumn(label: "Submitted",
          value: text(fv!row.submittedOn, "dd MMM yyyy")),
        a!gridColumn(label: "Status",
          value: a!richTextDisplayField(
            value: a!richTextItem(
              text: fv!row.status,
              color: if(fv!row.status = "Approved", "POSITIVE",
                     if(fv!row.status = "Rejected", "NEGATIVE",
                     if(fv!row.status = "Pending Approval", "ACCENT",
                        "SECONDARY"))))))
      },
      showExportButton: true
    )
  }
)
```

### Filter Bar

| Filter | Type | Placeholder | Values |
|--------|------|-------------|--------|
| Status | Dropdown | "All Statuses" | Pending Approval, Approved, Rejected, Returned, Cancelled |
| From Date | Date picker | - | Any date |
| To Date | Date picker | - | Any date |
| Course | Dropdown (searchable) | "All Courses" | Dynamic from `rule!ALJHITCL_getActiveCourses()` |

### Grid Columns

| Column | Source | Format |
|--------|--------|--------|
| Request ID | requestId | Link to record detail view |
| Title | requestTitle | Text |
| Requested By | requestedBy | Display name via `rule!ALJHITCL_getUserDisplayName()` |
| Course | course.courseName | Via relationship |
| Cost (SAR) | course.costSAR | Via relationship |
| Submitted | submittedOn | Formatted "dd MMM yyyy" |
| Status | status | Color-coded: Approved=POSITIVE, Rejected=NEGATIVE, Pending=ACCENT, Others=SECONDARY |

### Features
- **Pagination:** 25 records per page
- **Sort:** Default by submittedOn DESC (most recent first)
- **Export:** Enabled (`showExportButton: true`) for TC-061
- **Record Links:** Request ID links to record detail view
- **Security:** Record-Level Security automatically filters based on user's group

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Test Cases Covered:** TC-057 (filter by status), TC-058 (filter by date range), TC-059 (filter by course), TC-060 (record link navigation), TC-061 (export to Excel), TC-062 (pagination)
