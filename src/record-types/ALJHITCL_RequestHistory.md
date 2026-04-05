# Record Type: ALJHITCL_RequestHistory

## Appian Designer Steps

Navigate to: Appian Designer > New > Record Type

### Basic Configuration
- **Name:** ALJHITCL_RequestHistory
- **Display Name (Singular):** Request History
- **Display Name (Plural):** Request History
- **Description:** Audit trail logging every action taken on a registration request with timestamps and comments.

### Data Source
- **Source Type:** Database
- **Table:** ALJHITCL_RequestHistory
- **Primary Key Field:** id
- **Data Sync:** ENABLED

### Source Fields

| Field | Type | Notes |
|-------|------|-------|
| id | Number (Integer) | PK |
| requestId | Number (Integer) | FK to RegistrationRequest.id |
| action | Text | Description of action taken |
| actionedBy | Text | Username or "System" |
| actionedOn | Date and Time | Auto-set via CURRENT_TIMESTAMP |
| comments | Text | Optional comments |

### Relationships

#### 1. request (Many-to-One)
- **Related Record Type:** ALJHITCL_RegistrationRequest
- **This Record's Field:** requestId
- **Related Record's Field:** id

### Default Query Configuration
- **Default Sort:** actionedOn DESC
- **Default Batch Size:** 10 (for pagination in IF2)

### Object Security
Same pattern as ALJHITCL_RegistrationRequest. Inherits visibility from parent request.

---

**Test Cases Covered:** TC-062 (pagination 1-10 of N, sortable by actionedOn)
