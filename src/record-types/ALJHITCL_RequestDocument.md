# Record Type: ALJHITCL_RequestDocument

## Appian Designer Steps

Navigate to: Appian Designer > New > Record Type

### Basic Configuration
- **Name:** ALJHITCL_RequestDocument
- **Display Name (Singular):** Request Document
- **Display Name (Plural):** Request Documents
- **Description:** Document metadata for memo and supporting documents attached to registration requests.

### Data Source
- **Source Type:** Database
- **Table:** ALJHITCL_RequestDocument
- **Primary Key Field:** id
- **Data Sync:** ENABLED

### Source Fields

| Field | Type | Notes |
|-------|------|-------|
| id | Number (Integer) | PK |
| requestId | Number (Integer) | FK to RegistrationRequest.id |
| documentType | Text | Memo / Supporting |
| documentName | Text | Display name |
| description | Text | User-entered description |
| classification | Text | Invoice / PO / Estimation / Others |
| appianDocumentId | Number (Integer) | Appian Document reference |
| version | Number (Integer) | Default 1 |
| uploadedBy | Text | Username |
| uploadedOn | Date and Time | Auto-set |

### Relationships

#### 1. request (Many-to-One)
- **Related Record Type:** ALJHITCL_RegistrationRequest
- **This Record's Field:** requestId
- **Related Record's Field:** id

### Object Security
Same pattern as ALJHITCL_RegistrationRequest. Inherits visibility from parent request.

---

**Test Cases Covered:** TC-033 (inline document viewer), TC-020 (document upload)
