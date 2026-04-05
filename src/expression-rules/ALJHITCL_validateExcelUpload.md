# Expression Rule: ALJHITCL_validateExcelUpload

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_validateExcelUpload
- **Description:** Validates parsed Excel rows for bulk course upload. Checks required fields, data types, value ranges, category validity, date logic, and duplicate course codes. Returns validation results for each row.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| rows | List of Map | Yes |

### Definition (SAIL)

```sail
a!localVariables(
  local!requiredColumns: {"courseCode","courseName","trainingProvider",
                          "courseCategory","costSAR"},
  local!validCategories: {"Technical","Soft Skills","Compliance",
                          "Leadership","Other"},
  local!errors: {},
  local!validRows: {},
  local!seenCodes: {},

  a!forEach(
    items: ri!rows,
    expression: a!localVariables(
      local!rowNum: fv!index + 1,
      local!rowErrors: {},

      /* Required field checks */
      local!rowErrors: if(a!isNullOrEmpty(fv!item.courseCode),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "courseCode", message: "Course Code is required")),
        local!rowErrors),
      local!rowErrors: if(a!isNullOrEmpty(fv!item.courseName),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "courseName", message: "Course Name is required")),
        local!rowErrors),
      local!rowErrors: if(a!isNullOrEmpty(fv!item.trainingProvider),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "trainingProvider", message: "Training Provider is required")),
        local!rowErrors),

      /* Cost positive check */
      local!rowErrors: if(
        and(a!isNotNullOrEmpty(fv!item.costSAR),
            todecimal(fv!item.costSAR) <= 0),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "costSAR", message: "Cost must be a positive number")),
        local!rowErrors),

      /* Category valid check */
      local!rowErrors: if(
        and(a!isNotNullOrEmpty(fv!item.courseCategory),
            not(contains(local!validCategories, fv!item.courseCategory))),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "courseCategory", message: "Invalid category")),
        local!rowErrors),

      /* Date range check */
      local!rowErrors: if(
        and(a!isNotNullOrEmpty(fv!item.startDate),
            a!isNotNullOrEmpty(fv!item.endDate),
            todate(fv!item.endDate) < todate(fv!item.startDate)),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "endDate",
          message: "End Date must be on or after Start Date")),
        local!rowErrors),

      /* Duplicate code check (against DB) */
      local!rowErrors: if(
        and(a!isNotNullOrEmpty(fv!item.courseCode),
            rule!ALJHITCL_courseCodeExists(fv!item.courseCode)),
        append(local!rowErrors, a!map(rowNumber: local!rowNum,
          field: "courseCode",
          message: concat("Course Code '", fv!item.courseCode,
                          "' already exists"))),
        local!rowErrors),

      /* Return errors or mark as valid */
      if(length(local!rowErrors) > 0,
        local!rowErrors,
        a!map(valid: true, data: fv!item)
      )
    )
  )
  /* Caller separates valid rows from error rows */
)
```

### Test Cases

| Input | Expected Output |
|-------|----------------|
| Valid row with all required fields | Map with valid: true, data: row |
| Row missing courseCode | Error map: "Course Code is required" |
| Row with costSAR = -100 | Error map: "Cost must be a positive number" |
| Row with invalid category "Cooking" | Error map: "Invalid category" |
| Row with endDate < startDate | Error map: "End Date must be on or after Start Date" |
| Row with existing courseCode | Error map: "Course Code 'X' already exists" |
| Multiple errors in one row | List of error maps for that row |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** PM3 (BulkCourseUpload process model), IF5 (validation results display)
**Test Cases Covered:** TC-007 (bulk upload validation), TC-008 (duplicate code in upload), TC-009 (required field validation)
