# Expression Rule: ALJHITCL_getUserDisplayName

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_getUserDisplayName
- **Description:** Converts a username to "FirstName LastName" display format. Returns empty string for null/empty input.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| username | Text | Yes |

### Definition (SAIL)

```sail
if(
  a!isNullOrEmpty(ri!username),
  "",
  concat(
    user(touser(ri!username), "firstName"),
    " ",
    user(touser(ri!username), "lastName")
  )
)
```

### Test Cases

| Input | Expected Output |
|-------|----------------|
| "john.doe" | "John Doe" |
| null | "" |
| "" | "" |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF1 (requester name display), IF2 (approver name display), IF6 (grid column), Record List configuration
**Test Cases Covered:** TC-014 (requester display name)
