# Expression Rule: ALJHITCL_getSBUTemplate

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_getSBUTemplate
- **Description:** Resolves user's department to SBU template code. Returns "ALJM" as default. Extend the mapping as department-to-template rules are defined.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| userId | Text | Yes |

### Definition (SAIL)

```sail
a!localVariables(
  local!department: user(touser(ri!userId), "department"),
  if(
    a!isNullOrEmpty(local!department),
    "ALJM",  /* default */
    /* Add department-to-template mapping as needed */
    "ALJM"
  )
)
```

### Test Cases

| Input | Expected Output |
|-------|----------------|
| Valid user with department | "ALJM" (default mapping) |
| Valid user without department | "ALJM" |
| null | Error (requires non-null input) |

### Notes
- This rule currently returns "ALJM" for all departments as a default.
- When additional SBU template mappings are defined (e.g., "Finance" -> "ALJF"), update the `if` block with a `choose()` or decision table pattern.

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF1 (auto-set selectedTemplate on submission), Record Action field mapping
**Test Cases Covered:** TC-016 (SBU template auto-resolution)
