# Interface: ALJHITCL_AdminAddEditCourseForm (IF4)

## Appian Designer Steps

Navigate to: Appian Designer > New > Interface

### Basic Configuration
- **Name:** ALJHITCL_AdminAddEditCourseForm
- **Description:** Admin form for adding or editing a single training course. Used by Record Actions on ALJHITCL_TrainingCourse.
- **Folder:** ALJHITCL > Interfaces

### Rule Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| course | Map | No | Empty/null for new course, populated with course data for edit |

### Definition (SAIL)

```sail
a!localVariables(
  local!isNew: a!isNullOrEmpty(ri!course.id),
  local!course: a!defaultValue(ri!course, a!map(
    courseCode: "", courseName: "", courseDescription: "",
    trainingProvider: "", courseCategory: null,
    durationValue: null, durationUnit: null,
    costSAR: null, startDate: null, endDate: null,
    location: "", maxCapacity: null, status: "Active"
  )),

  a!formLayout(
    label: if(local!isNew, "Add New Course", "Edit Course"),
    contents: {
      a!columnsLayout(columns: {
        a!columnLayout(contents: {
          a!textField(label: "Course Code",
            value: local!course.courseCode,
            saveInto: local!course.courseCode,
            required: true,
            readOnly: not(local!isNew),
            validations: if(local!isNew,
              if(rule!ALJHITCL_courseCodeExists(local!course.courseCode),
                "Course Code already exists", null), {})),
          a!textField(label: "Course Name",
            value: local!course.courseName,
            saveInto: local!course.courseName, required: true),
          a!textField(label: "Training Provider",
            value: local!course.trainingProvider,
            saveInto: local!course.trainingProvider, required: true)
        }),
        a!columnLayout(contents: {
          a!dropdownField(label: "Category",
            choiceLabels: {"Technical","Soft Skills","Compliance",
                           "Leadership","Other"},
            choiceValues: {"Technical","Soft Skills","Compliance",
                           "Leadership","Other"},
            value: local!course.courseCategory,
            saveInto: local!course.courseCategory, required: true),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!integerField(label: "Duration",
                value: local!course.durationValue,
                saveInto: local!course.durationValue)
            }),
            a!columnLayout(contents: {
              a!dropdownField(label: "Unit",
                choiceLabels: {"Hours", "Days"},
                choiceValues: {"Hours", "Days"},
                value: local!course.durationUnit,
                saveInto: local!course.durationUnit)
            })
          }),
          a!floatingPointField(label: "Cost (SAR)",
            value: local!course.costSAR,
            saveInto: local!course.costSAR, required: true,
            validations: if(a!isNotNullOrEmpty(local!course.costSAR),
              if(local!course.costSAR <= 0,
                "Cost must be a positive number", null), {}))
        })
      }),
      a!columnsLayout(columns: {
        a!columnLayout(contents: {
          a!dateField(label: "Start Date",
            value: local!course.startDate,
            saveInto: local!course.startDate),
          a!textField(label: "Location",
            value: local!course.location,
            saveInto: local!course.location)
        }),
        a!columnLayout(contents: {
          a!dateField(label: "End Date",
            value: local!course.endDate,
            saveInto: local!course.endDate,
            validations: if(
              and(a!isNotNullOrEmpty(local!course.startDate),
                  a!isNotNullOrEmpty(local!course.endDate),
                  local!course.endDate < local!course.startDate),
              "End Date must be on or after Start Date", null)),
          a!integerField(label: "Max Capacity",
            value: local!course.maxCapacity,
            saveInto: local!course.maxCapacity)
        })
      }),
      a!paragraphField(label: "Description",
        value: local!course.courseDescription,
        saveInto: local!course.courseDescription, height: "MEDIUM"),
      a!dropdownField(label: "Status",
        choiceLabels: {"Active", "Inactive"},
        choiceValues: {"Active", "Inactive"},
        value: local!course.status,
        saveInto: local!course.status, required: true)
    },
    buttons: a!buttonLayout(
      primaryButtons: {
        a!buttonWidget(label: "SAVE", style: "PRIMARY",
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

### Record Action Integration

**Add Course (Record Action on RT1):**
- Rule Input Mapping: `ri!course = null` (new course)
- On Submit: Write Records → Insert into ALJHITCL_TrainingCourse
- Set: `createdBy = loggedInUser()`, `createdOn = now()`
- Sync Records: `a!syncRecords(recordType!ALJHITCL_TrainingCourse)`

**Edit Course (Related Action on RT1):**
- Rule Input Mapping: `ri!course = current record data`
- On Submit: Write Records → Update ALJHITCL_TrainingCourse
- Set: `modifiedBy = loggedInUser()`, `modifiedOn = now()`
- Sync Records

### Validations

| Field | Validation Rule |
|-------|----------------|
| Course Code | Required; Unique check via `rule!ALJHITCL_courseCodeExists()` (new only) |
| Course Name | Required |
| Training Provider | Required |
| Category | Required |
| Cost (SAR) | Required; Must be > 0 |
| End Date | Must be >= Start Date (when both provided) |
| Status | Required |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Test Cases Covered:** TC-001 (add course), TC-002 (edit course), TC-003 (duplicate code), TC-004 (required fields), TC-005 (date validation), TC-006 (cost validation)
