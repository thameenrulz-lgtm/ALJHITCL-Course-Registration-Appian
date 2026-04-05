# Record Type: ALJHITCL_ApproverDetail

## Appian Designer Steps

Navigate to: Appian Designer > New > Record Type

### Basic Configuration
- **Name:** ALJHITCL_ApproverDetail
- **Display Name (Singular):** Approver Detail
- **Display Name (Plural):** Approver Details
- **Description:** Tracks each approver in the approval chain for a registration request, including prior/additional approvers requested via "Request for Prior Approval" action.

### Data Source
- **Source Type:** Database
- **Table:** ALJHITCL_ApproverDetail
- **Primary Key Field:** id
- **Data Sync:** ENABLED

### Source Fields

| Field | Type | Notes |
|-------|------|-------|
| id | Number (Integer) | PK |
| requestId | Number (Integer) | FK to RegistrationRequest.id |
| approverUser | Text | Username of the approver |
| sequenceLevel | Number (Integer) | 1=Direct Manager, 2=Finance |
| operation | Text | AND/OR (default AND) |
| actionType | Text | Approve/Reject |
| numberOfDays | Number (Integer) | Days allocated (default 1) |
| decision | Text | Pending/Approved/Rejected/null |
| decisionDate | Date and Time | When decision was made |
| comments | Text | Approver's comments |
| isPriorApprover | Boolean | true for prior approval/recommend requests |
| parentApproverId | Number (Integer) | Self-ref FK for prior approvers |

### Relationships

#### 1. request (Many-to-One)
- **Related Record Type:** ALJHITCL_RegistrationRequest
- **This Record's Field:** requestId
- **Related Record's Field:** id

#### 2. parentApprover (Many-to-One, self-referencing)
- **Related Record Type:** ALJHITCL_ApproverDetail
- **This Record's Field:** parentApproverId
- **Related Record's Field:** id
- **Purpose:** Links prior approvers to the approver who requested them

### Object Security
Same pattern as ALJHITCL_RegistrationRequest.

---

**Test Cases Covered:** TC-031 (approver details table), TC-074 (prior approval)
