# Interface: ALJHITCL_BulkUploadForm (IF5)

## Appian Designer Steps

Navigate to: Appian Designer > New > Interface

### Basic Configuration
- **Name:** ALJHITCL_BulkUploadForm
- **Description:** Admin uploads Excel file for bulk course creation. Used by process-backed Record Action triggering PM3.
- **Folder:** ALJHITCL > Interfaces

### Rule Inputs

None (standalone form for process-backed action)

### Definition (SAIL)

```sail
a!localVariables(
  local!uploadedFile: null,
  local!validationErrors: {},
  local!uploadResult: null,

  a!formLayout(
    label: "Bulk Course Upload",
    contents: {
      a!linkField(
        label: "Step 1: Download Template",
        links: a!documentDownloadLink(
          label: "Download Excel Template",
          document: cons!ALJHITCL_BULK_UPLOAD_TEMPLATE)),

      a!fileUploadField(
        label: "Step 2: Upload Completed Excel File",
        value: local!uploadedFile,
        saveInto: local!uploadedFile,
        required: true,
        maxSelections: 1,
        validFileExtensions: {"xlsx"}),

      /* Validation error results */
      a!sectionLayout(
        label: "Validation Results",
        showWhen: length(local!validationErrors) > 0,
        contents: {
          a!richTextDisplayField(
            value: a!richTextItem(
              text: concat(length(local!validationErrors),
                " error(s) found. Upload rejected."),
              color: "NEGATIVE", style: "STRONG")),
          a!gridField(
            data: local!validationErrors,
            columns: {
              a!gridColumn(label: "Row", value: fv!row.rowNumber),
              a!gridColumn(label: "Field", value: fv!row.field),
              a!gridColumn(label: "Error", value: fv!row.message)
            })
        }
      ),

      /* Success message */
      a!richTextDisplayField(
        value: a!richTextItem(
          text: local!uploadResult,
          color: "POSITIVE", style: "STRONG"),
        showWhen: a!isNotNullOrEmpty(local!uploadResult))
    },
    buttons: a!buttonLayout(
      primaryButtons: {
        a!buttonWidget(label: "UPLOAD", style: "PRIMARY",
          submit: true, validate: true)
      },
      secondaryButtons: {
        a!buttonWidget(label: "CANCEL", style: "LINK",
          submit: true, skipValidation: true)
      }
    )
  )
)
```

### Process Integration (PM3: ALJHITCL_BulkCourseUpload)

The form triggers PM3 which:
1. Parses uploaded Excel file into rows
2. Calls `rule!ALJHITCL_validateExcelUpload(rows)` for validation
3. If errors: returns error list to `local!validationErrors` for display
4. If valid: inserts records via Write Records, syncs, returns success message

### Excel Template Columns

| Column | Required | Notes |
|--------|----------|-------|
| courseCode | Yes | Unique identifier |
| courseName | Yes | |
| courseDescription | No | |
| trainingProvider | Yes | |
| courseCategory | Yes | Technical/Soft Skills/Compliance/Leadership/Other |
| durationValue | No | Integer |
| durationUnit | No | Hours/Days |
| costSAR | Yes | Positive decimal |
| startDate | No | Date format |
| endDate | No | Must be >= startDate |
| location | No | |
| maxCapacity | No | Integer |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Test Cases Covered:** TC-007 (bulk upload success), TC-008 (duplicate code in upload), TC-009 (required field validation), TC-010 (template download), TC-011 (invalid file type), TC-012 (empty file)
