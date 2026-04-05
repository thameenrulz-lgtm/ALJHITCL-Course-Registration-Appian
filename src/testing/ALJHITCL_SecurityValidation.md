# Testing: Security Group Validation (Task 16)

## Test Scope
Validate that all 4 security groups (ALJHITCL_Admins, Users, Approvers, Viewers) enforce correct access levels across all application objects.

---

## TC-063: Admin Group Access

**Login as:** ALJHITCL_Admins member

| Verification | Expected |
|-------------|----------|
| Course catalog management | Full access: create, edit, deactivate |
| Bulk upload courses | Available and functional |
| All registration records | Visible (no record-level security filter) |
| All reports/dashboard | Full access |
| Process model initiation | Can trigger any process |
| Expression rules | Can execute |

---

## TC-064: User Group Access

**Login as:** ALJHITCL_Users member (regular associate)

| Verification | Expected |
|-------------|----------|
| Submit registration | Available |
| View own requests | Visible |
| View other users' requests | NOT visible (record-level security) |
| Admin functions (Add Course, Bulk Upload) | NOT available |
| Course catalog | Only Active courses visible |
| Terminate own request | Available (Pending/Returned only) |

---

## TC-065: Viewer Group Access

**Login as:** ALJHITCL_Viewers member

| Verification | Expected |
|-------------|----------|
| All records | Read-only access |
| Reports/Dashboard | Visible |
| Submit registration | NOT available |
| Approval actions | NOT available |
| Admin functions | NOT available |

---

## TC-066: Cross-User Data Isolation

**Steps:**
1. User A submits Request A
2. User B submits Request B
3. Login as User A → verify: sees Request A, does NOT see Request B
4. Login as User B → verify: sees Request B, does NOT see Request A
5. Login as Admin → verify: sees both Request A and Request B

**Record-Level Security Verification:**

| Record Type | Users Filter | Admins Filter |
|-------------|-------------|---------------|
| TrainingCourse | `status = "Active"` | No filter |
| RegistrationRequest | `requestedBy = loggedInUser()` | No filter |
| ApproverDetail | Inherits from parent request | No filter |
| RequestDocument | Inherits from parent request | No filter |
| RequestHistory | Inherits from parent request | No filter |

---

## Approver Security (TC-031 related)

**Login as:** ALJHITCL_Approvers member

| Verification | Expected |
|-------------|----------|
| Assigned requests | Visible (where user appears in ApproverDetail.approverUser) |
| Unassigned requests | NOT visible |
| Approval actions (Approve/Reject) | Available on assigned tasks |
| Admin functions | NOT available |

**Security Rule Expression:**
```sail
a!queryFilter(
  field: recordType!ALJHITCL_RegistrationRequest.relationships.approverDetails.fields.approverUser,
  operator: "=",
  value: loggedInUser()
)
```

---

**Test Cases Covered:** TC-063 to TC-066 (Security module)
