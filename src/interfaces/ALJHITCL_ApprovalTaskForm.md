# Interface: ALJHITCL_ApprovalTaskForm (IF2)

## Appian Designer Steps

Navigate to: Appian Designer > New > Interface

### Basic Configuration
- **Name:** ALJHITCL_ApprovalTaskForm
- **Description:** Approver reviews request and takes action (Approve/Reject/Additional Actions). Used by User Input Task in PM1. Mirrors existing Decision Making Application layout.
- **Folder:** ALJHITCL > Interfaces

### Rule Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| requestId | Number (Integer) | Yes | ID of the registration request |
| approverUser | Text | Yes | Username of the current approver |
| currentLevel | Number (Integer) | Yes | Current approval level (1=Manager, 2=Finance) |

### Definition (SAIL)

```sail
a!localVariables(
  /* ─── Load request with all relationships ─── */
  local!request: a!queryRecordType(
    recordType: recordType!ALJHITCL_RegistrationRequest,
    fields: {
      /* all RegistrationRequest fields */
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.courseName,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.courseCode,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.trainingProvider,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.costSAR,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.durationValue,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.durationUnit,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.startDate,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.endDate,
      recordType!ALJHITCL_RegistrationRequest.relationships.course.fields.location
    },
    filters: a!queryFilter(
      field: recordType!ALJHITCL_RegistrationRequest.fields.id,
      operator: "=", value: ri!requestId)
  ).data[1],

  /* ─── Load related data ─── */
  local!approverDetails: rule!ALJHITCL_getApproverDetails(ri!requestId),
  local!additionalApprovers: rule!ALJHITCL_getAdditionalApprovers(ri!requestId),
  local!documents: a!queryRecordType(
    recordType: recordType!ALJHITCL_RequestDocument,
    filters: a!queryFilter(
      field: recordType!ALJHITCL_RequestDocument.fields.requestId,
      operator: "=", value: ri!requestId)
  ).data,

  /* ─── Form state ─── */
  local!comments: "",
  local!decision: null,
  local!showAdditionalActions: false,
  local!additionalAction: null,
  local!targetUser: null,

  /* ─── Approval days warning calculation ─── */
  local!totalApprovalDays: rule!ALJHITCL_calculateApprovalDays(ri!requestId),
  local!timelineExceeded: and(
    a!isNotNullOrEmpty(local!request.timelineToImplement),
    local!totalApprovalDays > todecimal(
      local!request.timelineToImplement - todate(local!request.submittedOn))
  ),

  a!formLayout(
    label: "",
    headerBar: a!headerBarLayout(
      title: concat("Review | Course Registration | Approval | ",
                     local!request.requestId),
      actions: {
        a!buttonWidget(label: "REASSIGN", style: "SECONDARY",
          saveInto: {
            a!save(local!showAdditionalActions, true),
            a!save(local!additionalAction, "ReAssign")
          })
      }
    ),
    contents: {

      /* ─── Instruction Banner ─── */
      a!richTextDisplayField(
        value: a!richTextItem(
          text: "Kindly review the form and provide necessary action",
          style: "EMPHASIS")
      ),

      /* ─── Play User Guide ─── */
      a!richTextDisplayField(
        value: {
          a!richTextIcon(icon: "play-circle"),
          " ",
          a!richTextItem(text: "Play User Guide",
            link: a!safeLink(uri: cons!ALJHITCL_USER_GUIDE_URL))
        }
      ),

      /* ─── Progress Tracker ─── */
      a!columnsLayout(
        columns: a!forEach(
          items: {"Request Initiation", "Approval", "Completed"},
          expression: a!columnLayout(
            contents: a!stampLayout(
              icon: if(fv!index < 2, "check-circle",
                    if(fv!index = 2, "arrow-circle-down", "circle-o")),
              text: fv!item,
              backgroundColor: if(fv!index < 2, "POSITIVE",
                               if(fv!index = 2, "ACCENT", "SECONDARY"))
            )
          )
        )
      ),

      /* ─── Memorandum Section ─── */
      a!sectionLayout(
        label: "Memorandum",
        isCollapsible: true,
        contents: {
          a!forEach(
            items: index(local!documents,
              where(property(local!documents, "documentType", {}) = "Memo"), {}),
            expression: a!linkField(
              links: a!documentDownloadLink(
                label: fv!item.documentName,
                document: fv!item.appianDocumentId))
          ),
          a!richTextDisplayField(
            value: a!richTextItem(
              text: "Click on link(s) to download the document(s)",
              color: "SECONDARY"))
        }
      ),

      /* ─── Requester Details Section ─── */
      a!sectionLayout(
        label: "Requester Details",
        isCollapsible: true,
        contents: {
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!textField(label: "Request For",
                value: local!request.requestFor, readOnly: true),
              a!textField(label: "Decision Requested By",
                value: rule!ALJHITCL_getUserDisplayName(
                  local!request.requestedBy), readOnly: true),
              a!textField(label: "Request Type",
                value: local!request.requestType, readOnly: true),
              a!textField(label: "Selected Template",
                value: local!request.selectedTemplate, readOnly: true)
            }),
            a!columnLayout(contents: {
              a!textField(label: "Decision Initiated On",
                value: text(local!request.submittedOn,
                  "dd MMM yyyy hh:mm a"), readOnly: true),
              a!textField(label: "Request Title",
                value: local!request.requestTitle, readOnly: true),
              a!textField(label: "Decision Required From Department",
                value: local!request.departmentRequired, readOnly: true),
              a!textField(label: "Decision Requested For",
                value: rule!ALJHITCL_getUserDisplayName(
                  local!request.requestedForUser), readOnly: true)
            })
          })
        }
      ),

      /* ─── Request Details Section ─── */
      a!sectionLayout(
        label: "Request Details",
        isCollapsible: true,
        contents: {
          a!paragraphField(label: "Context",
            value: local!request.justification, readOnly: true),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!textField(label: "Risk",
                value: local!request.riskDescription, readOnly: true),
              a!textField(label: "Alternatives",
                value: local!request.alternatives, readOnly: true),
              a!textField(label: "Pros",
                value: local!request.pros, readOnly: true),
              a!textField(label: "Benefit Expected",
                value: local!request.benefitExpected, readOnly: true,
                instructions: "Expected benefits from this training")
            }),
            a!columnLayout(contents: {
              a!textField(label: "Cons",
                value: local!request.cons, readOnly: true),
              a!textField(label: "Financial Impact?",
                value: if(local!request.hasFinancialImpact, "Yes", "No"),
                readOnly: true),
              a!textField(label: "Decision Requested",
                value: local!request.decisionRequested, readOnly: true),
              a!textField(label: "Cost/Liability Expected",
                value: local!request.costLiabilityExpected, readOnly: true)
            })
          }),
          a!columnsLayout(columns: {
            a!columnLayout(contents: {
              a!textField(label: "Scope",
                value: local!request.scope, readOnly: true,
                instructions: "Scope of impact")
            }),
            a!columnLayout(contents: {
              a!textField(label: "Timeline to Implement Decision",
                value: text(local!request.timelineToImplement,
                  "dd MMM yyyy"), readOnly: true)
            })
          }),

          /* Course Info Card */
          a!cardLayout(
            contents: a!columnsLayout(columns: {
              a!columnLayout(contents: {
                a!textField(label: "Course",
                  value: local!request.course.courseName, readOnly: true),
                a!textField(label: "Provider",
                  value: local!request.course.trainingProvider, readOnly: true)
              }),
              a!columnLayout(contents: {
                a!textField(label: "Cost (SAR)",
                  value: local!request.course.costSAR, readOnly: true),
                a!textField(label: "Duration",
                  value: concat(local!request.course.durationValue, " ",
                         local!request.course.durationUnit), readOnly: true)
              }),
              a!columnLayout(contents: {
                a!textField(label: "Dates",
                  value: concat(
                    text(local!request.course.startDate, "dd MMM yyyy"), " - ",
                    text(local!request.course.endDate, "dd MMM yyyy")),
                  readOnly: true),
                a!textField(label: "Location",
                  value: local!request.course.location, readOnly: true)
              })
            }),
            style: "INFO"
          )
        }
      ),

      /* ─── Approver Details Table ─── */
      a!sectionLayout(
        label: "Approver Details",
        isCollapsible: true,
        contents: {
          a!gridField(
            label: "",
            data: local!approverDetails,
            columns: {
              a!gridColumn(label: "Associate Name",
                value: rule!ALJHITCL_getUserDisplayName(fv!row.approverUser)),
              a!gridColumn(label: "Sequence", value: fv!row.sequenceLevel),
              a!gridColumn(label: "Operation", value: fv!row.operation),
              a!gridColumn(label: "Action Type", value: fv!row.actionType),
              a!gridColumn(label: "Number of Days",
                value: fv!row.numberOfDays),
              a!gridColumn(label: "Decision",
                value: a!richTextDisplayField(
                  value: if(
                    fv!row.decision = "Approved",
                    a!richTextIcon(icon: "check-circle", color: "POSITIVE"),
                    if(fv!row.decision = "Rejected",
                      a!richTextIcon(icon: "times-circle", color: "NEGATIVE"),
                      a!richTextIcon(icon: "clock-o", color: "SECONDARY")))))
            },
            rowHeader: 1
          ),
          a!richTextDisplayField(
            value: a!richTextItem(
              text: concat(
                "No of Days to approve is exceeding the Timeline ",
                "to implement decision. Kindly review and change accordingly"),
              color: "NEGATIVE", style: "STRONG"),
            showWhen: local!timelineExceeded)
        }
      ),

      /* ─── Additional Approver Details ─── */
      a!sectionLayout(
        label: "Additional Approver Details",
        isCollapsible: true,
        showWhen: length(local!additionalApprovers) > 0,
        contents: {
          a!gridField(
            data: local!additionalApprovers,
            columns: {
              a!gridColumn(label: "Associate Name",
                value: rule!ALJHITCL_getUserDisplayName(fv!row.approverUser)),
              a!gridColumn(label: "Sequence", value: fv!row.sequenceLevel),
              a!gridColumn(label: "Action Type", value: "Prior Approver"),
              a!gridColumn(label: "Number of Days",
                value: fv!row.numberOfDays),
              a!gridColumn(label: "Decision",
                value: a!richTextDisplayField(
                  value: if(
                    fv!row.decision = "Approved",
                    a!richTextIcon(icon: "check-circle", color: "POSITIVE"),
                    if(fv!row.decision = "Rejected",
                      a!richTextIcon(icon: "times-circle", color: "NEGATIVE"),
                      a!richTextIcon(icon: "clock-o", color: "SECONDARY"))))),
              a!gridColumn(label: "Comments", value: fv!row.comments)
            }
          )
        }
      ),

      /* ─── Memo Documents ─── */
      a!sectionLayout(
        label: "Memo Documents",
        isCollapsible: true,
        contents: {
          a!gridField(
            data: index(local!documents,
              where(property(local!documents, "documentType", {}) = "Memo"), {}),
            columns: {
              a!gridColumn(label: "Document",
                value: a!linkField(links: a!documentDownloadLink(
                  label: fv!row.documentName,
                  document: fv!row.appianDocumentId))),
              a!gridColumn(label: "Version", value: fv!row.version),
              a!gridColumn(label: "Uploaded By",
                value: rule!ALJHITCL_getUserDisplayName(fv!row.uploadedBy)),
              a!gridColumn(label: "Uploaded On",
                value: text(fv!row.uploadedOn, "dd MMM yyyy hh:mm a"))
            }
          )
        }
      ),

      /* ─── Supporting Documents ─── */
      a!sectionLayout(
        label: "Supporting Documents",
        isCollapsible: true,
        contents: {
          a!gridField(
            data: index(local!documents,
              where(property(local!documents, "documentType", {}) = "Supporting"),
              {}),
            columns: {
              a!gridColumn(label: "Document",
                value: a!linkField(links: a!documentDownloadLink(
                  label: fv!row.documentName,
                  document: fv!row.appianDocumentId))),
              a!gridColumn(label: "Name", value: fv!row.documentName),
              a!gridColumn(label: "Description", value: fv!row.description),
              a!gridColumn(label: "Classification",
                value: fv!row.classification),
              a!gridColumn(label: "Uploaded By",
                value: rule!ALJHITCL_getUserDisplayName(fv!row.uploadedBy)),
              a!gridColumn(label: "Uploaded On",
                value: text(fv!row.uploadedOn, "dd MMM yyyy hh:mm a")),
              a!gridColumn(label: "Actions",
                value: a!richTextDisplayField(value: {
                  a!richTextIcon(icon: "eye",
                    link: a!documentDownloadLink(
                      document: fv!row.appianDocumentId)),
                  "  ",
                  a!richTextIcon(icon: "download",
                    link: a!documentDownloadLink(
                      document: fv!row.appianDocumentId))
                }))
            }
          ),
          a!linkField(links: a!dynamicLink(
            label: "+ Add Document",
            saveInto: { /* opens upload dialog */ }))
        }
      ),

      /* ─── Request History ─── */
      a!sectionLayout(
        label: "Request History",
        isCollapsible: true,
        contents: {
          a!gridField(
            data: a!queryRecordType(
              recordType: recordType!ALJHITCL_RequestHistory,
              filters: a!queryFilter(
                field: recordType!ALJHITCL_RequestHistory.fields.requestId,
                operator: "=", value: ri!requestId),
              pagingInfo: a!pagingInfo(startIndex: 1, batchSize: 10,
                sort: a!sortInfo(
                  field: recordType!ALJHITCL_RequestHistory.fields.actionedOn,
                  ascending: false))
            ),
            columns: {
              a!gridColumn(label: "Action", value: fv!row.action),
              a!gridColumn(label: "Actioned By", value: fv!row.actionedBy),
              a!gridColumn(label: "Actioned On",
                value: text(fv!row.actionedOn, "dd MMM yyyy hh:mm a")),
              a!gridColumn(label: "Comments", value: fv!row.comments)
            },
            pageSize: 10
          )
        }
      ),

      /* ─── Comments ─── */
      a!paragraphField(
        label: "Comments",
        value: local!comments,
        saveInto: local!comments,
        height: "MEDIUM",
        characterLimit: 2000,
        instructions: concat(len(local!comments),
          "/2000 characters has been entered"),
        required: local!decision = "Reject"
      )
    },

    buttons: a!buttonLayout(
      primaryButtons: {
        a!buttonWidget(label: "APPROVE", style: "PRIMARY",
          value: "Approve", saveInto: local!decision,
          submit: true, validate: true),
        a!buttonWidget(label: "REJECT", style: "DESTRUCTIVE",
          value: "Reject", saveInto: local!decision,
          submit: true, validate: true)
      },
      secondaryButtons: {
        a!buttonWidget(label: "SAVE", style: "SECONDARY",
          value: "Save", saveInto: local!decision,
          submit: false, skipValidation: true),
        a!buttonWidget(label: "ADDITIONAL ACTIONS", style: "SECONDARY",
          value: "AdditionalAction",
          saveInto: {local!decision,
            a!save(local!showAdditionalActions, true)},
          submit: false)
      }
    )
  )
)
```

### Form Sections

| # | Section | Collapsible | Description |
|---|---------|-------------|-------------|
| - | Header Bar | No | Title with REASSIGN button |
| - | Instruction Banner | No | "Kindly review the form..." |
| - | Progress Tracker | No | 3-step stamp: Initiation > Approval > Completed |
| 1 | Memorandum | Yes | Download links for memo documents |
| 2 | Requester Details | Yes | Request For, Requested By, Type, Template, Date, Title, Department, Requested For |
| 3 | Request Details | Yes | Context, Risk, Alternatives, Pros/Cons, Financial Impact, Decision Requested, Scope, Timeline, Course Info Card |
| 4 | Approver Details | Yes | Grid: Associate, Sequence, Operation, Action Type, Days, Decision icons |
| 5 | Additional Approver Details | Yes | Grid (shown only when prior approvers exist) |
| 6 | Memo Documents | Yes | Grid: Document link, Version, Uploaded By, Uploaded On |
| 7 | Supporting Documents | Yes | Grid: Document link, Name, Description, Classification, Uploaded By/On, Actions (view/download) |
| 8 | Request History | Yes | Paginated grid (10/page): Action, Actioned By, Actioned On, Comments |
| 9 | Comments | No | Paragraph with 2000 char limit, required for Reject |

### Button Actions

| Button | Style | Action |
|--------|-------|--------|
| APPROVE | PRIMARY | Sets decision = "Approve", submits with validation |
| REJECT | DESTRUCTIVE | Sets decision = "Reject", submits (comments required) |
| SAVE | SECONDARY | Saves draft, no submit |
| ADDITIONAL ACTIONS | SECONDARY | Opens IF3 overlay form |
| REASSIGN | SECONDARY (header) | Opens IF3 with ReAssign pre-selected |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Test Cases Covered:** TC-026 to TC-033 (L1 Approval), TC-034 to TC-037 (L2 Approval), TC-038 to TC-045 (Additional Actions), TC-062 (request history pagination)
