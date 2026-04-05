# Interface: ALJHITCL_CourseRegistrationForm (IF1)

## Appian Designer Steps

Navigate to: Appian Designer > New > Interface

### Basic Configuration
- **Name:** ALJHITCL_CourseRegistrationForm
- **Description:** Associate submits a new course registration request. Used by Record Action (Create) on ALJHITCL_RegistrationRequest.
- **Folder:** ALJHITCL > Interfaces

### Rule Inputs

None (uses loggedInUser() context for auto-population)

### Definition (SAIL)

```sail
a!localVariables(
  local!requestFor: "Self",
  local!beneficiaryUser: loggedInUser(),
  local!selectedCourseId: null,
  local!selectedCourse: null,
  local!justification: "",
  local!riskDescription: "",
  local!alternatives: "",
  local!pros: "",
  local!cons: "",
  local!hasFinancialImpact: null,
  local!decisionRequested: "",
  local!benefitExpected: "",
  local!costLiabilityExpected: "",
  local!scope: "",
  local!timelineToImplement: null,
  local!requestType: "",
  local!otherRequestType: "",
  local!financeApprover: null,
  local!memoDocuments: {},
  local!supportingDocuments: {},
  local!directManager: rule!ALJHITCL_getDirectManager(loggedInUser()),
  local!selectedTemplate: rule!ALJHITCL_getSBUTemplate(loggedInUser()),

  a!formLayout(
    label: "Course Registration Request",
    instructions: "Submit a request to register for a training course.",
    contents: {

      /* ─── Section 1: Registration Details ─── */
      a!sectionLayout(
        label: "Registration Details",
        contents: {
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!radioButtonField(
                label: "Request For",
                choiceLabels: {"Self", "Other"},
                choiceValues: {"Self", "Other"},
                value: local!requestFor,
                saveInto: {
                  local!requestFor,
                  a!save(local!beneficiaryUser,
                    if(save!value = "Self", loggedInUser(), null))
                },
                required: true
              )
            }),
            a!columnLayout(contents: {
              a!pickerField(
                label: "Select Beneficiary",
                maxSelections: 1,
                value: local!beneficiaryUser,
                saveInto: local!beneficiaryUser,
                required: true,
                suggestFunction: rule!ALJHITCL_suggestUsers(search: _),
                showWhen: local!requestFor = "Other"
              )
            })
          }),

          /* Course selection dropdown with search */
          a!dropdownField(
            label: "Select Course",
            placeholder: "--- Search and select a course ---",
            choiceLabels: rule!ALJHITCL_getActiveCourses().courseName,
            choiceValues: rule!ALJHITCL_getActiveCourses().id,
            value: local!selectedCourseId,
            saveInto: {
              local!selectedCourseId,
              a!save(local!selectedCourse,
                rule!ALJHITCL_getCourseById(courseId: save!value))
            },
            required: true,
            searchDisplay: "AUTO"
          ),

          /* Course info card (read-only, visible after selection) */
          a!cardLayout(
            contents: {
              a!columnsLayout(columns: {
                a!columnLayout(contents: {
                  a!textField(label: "Course Code",
                    value: local!selectedCourse.courseCode, readOnly: true),
                  a!textField(label: "Provider",
                    value: local!selectedCourse.trainingProvider, readOnly: true),
                  a!textField(label: "Category",
                    value: local!selectedCourse.courseCategory, readOnly: true)
                }),
                a!columnLayout(contents: {
                  a!textField(label: "Duration",
                    value: concat(local!selectedCourse.durationValue, " ",
                           local!selectedCourse.durationUnit), readOnly: true),
                  a!textField(label: "Cost (SAR)",
                    value: local!selectedCourse.costSAR, readOnly: true),
                  a!textField(label: "Dates",
                    value: concat(
                      text(local!selectedCourse.startDate, "dd MMM yyyy"),
                      " - ",
                      text(local!selectedCourse.endDate, "dd MMM yyyy")),
                    readOnly: true)
                }),
                a!columnLayout(contents: {
                  a!textField(label: "Location",
                    value: local!selectedCourse.location, readOnly: true),
                  a!textField(label: "Max Capacity",
                    value: local!selectedCourse.maxCapacity, readOnly: true)
                })
              })
            },
            style: "INFO",
            showWhen: a!isNotNullOrEmpty(local!selectedCourseId)
          ),

          /* Auto-generated request title */
          a!textField(
            label: "Request Title",
            value: concat("Course Registration - ",
                   local!selectedCourse.courseName, " - ",
                   rule!ALJHITCL_getUserDisplayName(local!beneficiaryUser)),
            readOnly: true,
            showWhen: a!isNotNullOrEmpty(local!selectedCourseId)
          )
        }
      ),

      /* ─── Section 2: Request Details ─── */
      a!sectionLayout(
        label: "Request Details",
        isCollapsible: true,
        contents: {
          a!paragraphField(
            label: "Justification / Context",
            instructions: "Why is this training needed?",
            value: local!justification,
            saveInto: local!justification,
            required: true,
            height: "MEDIUM"
          ),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!paragraphField(label: "Risk",
                value: local!riskDescription,
                saveInto: local!riskDescription, height: "SHORT"),
              a!paragraphField(label: "Alternatives",
                value: local!alternatives,
                saveInto: local!alternatives, height: "SHORT"),
              a!paragraphField(label: "Pros",
                value: local!pros,
                saveInto: local!pros, height: "SHORT")
            }),
            a!columnLayout(contents: {
              a!paragraphField(label: "Cons",
                value: local!cons,
                saveInto: local!cons, height: "SHORT"),
              a!paragraphField(label: "Benefit Expected",
                value: local!benefitExpected,
                saveInto: local!benefitExpected, height: "SHORT",
                instructions: "Expected benefits from this training"),
              a!paragraphField(label: "Cost/Liability Expected",
                value: local!costLiabilityExpected,
                saveInto: local!costLiabilityExpected, height: "SHORT")
            })
          }),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!radioButtonField(
                label: "Does the request have financial impact?",
                choiceLabels: {"Yes", "No"},
                choiceValues: {true, false},
                value: local!hasFinancialImpact,
                saveInto: local!hasFinancialImpact
              )
            }),
            a!columnLayout(contents: {
              a!paragraphField(label: "Decision Requested",
                value: local!decisionRequested,
                saveInto: local!decisionRequested, height: "SHORT")
            })
          }),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!paragraphField(label: "Scope",
                value: local!scope,
                saveInto: local!scope, height: "SHORT",
                instructions: "Scope of the training impact")
            }),
            a!columnLayout(contents: {
              a!dateField(
                label: "Timeline to Implement Decision",
                value: local!timelineToImplement,
                saveInto: local!timelineToImplement)
            })
          }),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!dropdownField(label: "Request Type",
                choiceLabels: {"Technical", "Soft Skills", "Compliance",
                               "Leadership", "Others"},
                choiceValues: {"Technical", "Soft Skills", "Compliance",
                               "Leadership", "Others"},
                value: local!requestType,
                saveInto: local!requestType)
            }),
            a!columnLayout(contents: {
              a!textField(label: "Other Request Type",
                value: local!otherRequestType,
                saveInto: local!otherRequestType,
                showWhen: local!requestType = "Others",
                required: local!requestType = "Others")
            })
          })
        }
      ),

      /* ─── Section 3: Documents ─── */
      a!sectionLayout(
        label: "Documents",
        isCollapsible: true,
        contents: {
          a!fileUploadField(
            label: "Memorandum Documents",
            instructions: "Attach approval memos",
            value: local!memoDocuments,
            saveInto: local!memoDocuments,
            maxSelections: 10),
          a!fileUploadField(
            label: "Supporting Documents",
            instructions: "Attach course brochures, invoices, etc.",
            value: local!supportingDocuments,
            saveInto: local!supportingDocuments,
            maxSelections: 10)
        }
      ),

      /* ─── Section 4: Approval Chain ─── */
      a!sectionLayout(
        label: "Approval Details",
        isCollapsible: true,
        contents: {
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!textField(
                label: "Direct Manager (Level 1)",
                value: rule!ALJHITCL_getUserDisplayName(local!directManager),
                readOnly: true,
                instructions: "Auto-resolved from org hierarchy")
            }),
            a!columnLayout(contents: {
              a!pickerField(
                label: "Finance Approver (Level 2)",
                maxSelections: 1,
                value: local!financeApprover,
                saveInto: local!financeApprover,
                required: true,
                suggestFunction: rule!ALJHITCL_suggestUsers(search: _))
            })
          }),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!textField(label: "Selected Template",
                value: local!selectedTemplate, readOnly: true)
            }),
            a!columnLayout(contents: {
              a!textField(label: "Decision Required From Department",
                value: "Finance", readOnly: true)
            })
          })
        }
      )
    },

    buttons: a!buttonLayout(
      primaryButtons: {
        a!buttonWidget(label: "SUBMIT", style: "PRIMARY",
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

### Record Action Integration (Submit Registration)

**On Submit Field Mapping:**
- `requestId` = `rule!ALJHITCL_generateRequestId()`
- `requestTitle` = `concat("Course Registration - ", courseName, " - ", displayName)`
- `requestedBy` = `loggedInUser()`
- `requestedForUser` = `local!beneficiaryUser`
- `requestFor` = `local!requestFor`
- `courseId` = `local!selectedCourseId`
- `directManager` = `local!directManager`
- `financeApprover` = `local!financeApprover`
- `selectedTemplate` = `local!selectedTemplate`
- `justification` = `local!justification`
- `riskDescription` = `local!riskDescription`
- `alternatives` = `local!alternatives`
- `pros` = `local!pros`
- `cons` = `local!cons`
- `hasFinancialImpact` = `local!hasFinancialImpact`
- `decisionRequested` = `local!decisionRequested`
- `benefitExpected` = `local!benefitExpected`
- `costLiabilityExpected` = `local!costLiabilityExpected`
- `scope` = `local!scope`
- `timelineToImplement` = `local!timelineToImplement`
- `requestType` = `local!requestType`
- `otherRequestType` = `local!otherRequestType`
- `status` = `"Pending Approval"`
- `currentApprovalLevel` = `1`
- `departmentRequired` = `"Finance"`
- `submittedOn` = `now()`
- `createdBy` = `loggedInUser()`
- `createdOn` = `now()`

**Post-Submit Actions:**
1. Write Records → Insert ALJHITCL_RegistrationRequest
2. Write Records → Insert 2 ALJHITCL_ApproverDetail records (L1 Direct Manager, L2 Finance)
3. Write Records → Insert ALJHITCL_RequestDocument records for each uploaded document
4. Write Records → Insert ALJHITCL_RequestHistory entry ("Request Submitted")
5. Start Process → PM1: ALJHITCL_CourseRegistrationWorkflow
6. Sync Records

### Form Sections

| # | Section | Collapsible | Key Fields |
|---|---------|-------------|------------|
| 1 | Registration Details | No | Request For (Self/Other), Course dropdown, Course info card, Title |
| 2 | Request Details | Yes | Justification, Risk, Alternatives, Pros/Cons, Financial Impact, Scope, Timeline, Request Type |
| 3 | Documents | Yes | Memo upload (max 10), Supporting upload (max 10) |
| 4 | Approval Details | Yes | Direct Manager (read-only), Finance Approver (picker), Template, Department |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Test Cases Covered:** TC-013 (submit registration), TC-014 (requester details), TC-015 (direct manager auto), TC-016 (course selection), TC-017 (finance approver), TC-018 (course details card), TC-019 (justification required), TC-020 (document upload), TC-021 (request for other), TC-022 (cancel), TC-023 (request title auto-generation), TC-024 (request type selection), TC-025 (template auto-resolution)
