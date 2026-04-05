# Expression Rule: ALJHITCL_getDirectManager

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_getDirectManager
- **Description:** Resolves the direct manager for a given user from the Appian org hierarchy. Returns fallback constant if hierarchy is empty or user is invalid.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| userId | Text | Yes |

### Definition (SAIL)

```sail
if(
  a!isNullOrEmpty(ri!userId),
  cons!ALJHITCL_DEFAULT_MANAGER,
  a!localVariables(
    local!manager: supervisor(touser(ri!userId), true),
    if(
      a!isNotNullOrEmpty(local!manager),
      tostring(local!manager),
      cons!ALJHITCL_DEFAULT_MANAGER
    )
  )
)
```

### Test Cases

| Input | Expected Output |
|-------|----------------|
| Valid user with manager | Manager's username |
| Valid user without manager | cons!ALJHITCL_DEFAULT_MANAGER value |
| null | cons!ALJHITCL_DEFAULT_MANAGER value |
| "" (empty) | cons!ALJHITCL_DEFAULT_MANAGER value |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF1 (auto-resolve direct manager on submit), PM1 (workflow assignment), Record Action mapping
**Test Cases Covered:** TC-015 (auto-populated direct manager)
