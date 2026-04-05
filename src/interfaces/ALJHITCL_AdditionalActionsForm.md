# Interface: ALJHITCL_AdditionalActionsForm (IF3)

## Appian Designer Steps

Navigate to: Appian Designer > New > Interface

### Basic Configuration
- **Name:** ALJHITCL_AdditionalActionsForm
- **Description:** Overlay form for selecting and submitting additional actions. Triggered from IF2 when "Additional Actions" or "Reassign" button is clicked.
- **Folder:** ALJHITCL > Interfaces

### Rule Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| requestId | Number (Integer) | Yes | ID of the registration request |
| currentApprover | Text | Yes | Username of the current approver |

### Definition (SAIL)

```sail
a!localVariables(
  local!selectedAction: null,
  local!comments: "",
  local!targetUser: null,

  a!formLayout(
    label: "Additional Actions",
    contents: {
      a!radioButtonField(
        label: "Select an Action",
        choiceLabels: {
          "Ask More Information",
          "Re Assign",
          "Return to Requester",
          "Send Back for Correction",
          "Request for Prior Approval / Recommend"
        },
        choiceValues: {
          "AskMoreInfo", "ReAssign", "ReturnToRequester",
          "SendBackForCorrection", "RequestPriorApproval"
        },
        value: local!selectedAction,
        saveInto: local!selectedAction,
        required: true
      ),

      /* Target user picker for ReAssign and PriorApproval */
      a!pickerField(
        label: if(local!selectedAction = "ReAssign",
          "Reassign To", "Request Prior Approval From"),
        maxSelections: 1,
        value: local!targetUser,
        saveInto: local!targetUser,
        required: true,
        suggestFunction: rule!ALJHITCL_suggestUsers(search: _),
        showWhen: or(
          local!selectedAction = "ReAssign",
          local!selectedAction = "RequestPriorApproval")
      ),

      a!paragraphField(
        label: "Comments",
        value: local!comments,
        saveInto: local!comments,
        characterLimit: 2000,
        instructions: concat(len(local!comments),
          "/2000 characters has been entered"),
        required: true,
        height: "MEDIUM"
      )
    },

    buttons: a!buttonLayout(
      primaryButtons: {
        a!buttonWidget(label: "SUBMIT", style: "PRIMARY",
          submit: true, validate: true)
      },
      secondaryButtons: {
        a!buttonWidget(label: "GO BACK", style: "LINK",
          submit: true, skipValidation: true),
        a!buttonWidget(label: "SAVE", style: "SECONDARY",
          submit: false, skipValidation: true)
      }
    )
  )
)
```

### Available Actions

| Action Value | Label | Target User Required | Description |
|-------------|-------|---------------------|-------------|
| AskMoreInfo | Ask More Information | No | Sends task to requester asking for clarification |
| ReAssign | Re Assign | Yes (picker) | Reassigns approval task to another approver |
| ReturnToRequester | Return to Requester | No | Returns request to requester for modification |
| SendBackForCorrection | Send Back for Correction | No | Sends back for corrections, status = "Returned" |
| RequestPriorApproval | Request for Prior Approval / Recommend | Yes (picker) | Adds a prior approver who must act before current approver |

### Process Integration (PM2: AdditionalActionsSubProcess)

On SUBMIT, the form passes to PM2 which handles:

1. **AskMoreInfo:** Creates notification task for requester, pauses approval until response
2. **ReAssign:** Updates ApproverDetail record, reassigns the task to `local!targetUser`
3. **ReturnToRequester:** Updates status to "Returned", creates edit task for requester
4. **SendBackForCorrection:** Updates status to "Returned", creates correction task for requester
5. **RequestPriorApproval:** Inserts new ApproverDetail (isPriorApprover=true, parentApproverId=current), creates approval task for target user

All actions log to ALJHITCL_RequestHistory.

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Test Cases Covered:** TC-038 (ask more info), TC-039 (reassign), TC-040 (return to requester), TC-041 (send back for correction), TC-042 (request prior approval), TC-043 (comments required), TC-044 (reassign user picker), TC-045 (go back button)
