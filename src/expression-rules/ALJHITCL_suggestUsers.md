# Expression Rule: ALJHITCL_suggestUsers

## Appian Designer Steps

Navigate to: Appian Designer > New > Expression Rule

### Basic Configuration
- **Name:** ALJHITCL_suggestUsers
- **Description:** Suggest function for user picker fields. Returns matching users for typeahead search with display name and username.
- **Folder:** ALJHITCL > Rules

### Rule Inputs

| Name | Type | Required |
|------|------|----------|
| search | Text | Yes |

### Definition (SAIL)

```sail
a!localVariables(
  local!users: getdistinctusers(ri!search),
  a!forEach(
    items: local!users,
    expression: a!map(
      id: fv!item,
      label: concat(
        user(fv!item, "firstName"), " ",
        user(fv!item, "lastName"),
        " (", user(fv!item, "username"), ")"
      )
    )
  )
)
```

### Test Cases

| Input | Expected Output |
|-------|----------------|
| "john" | List of maps with matching users |
| "xyz_nonexistent" | Empty list |
| "" | Empty list or all users |

### Object Security

| Group | Permission |
|-------|-----------|
| ALJHITCL_Admins | Administrator |
| ALJHITCL_Users | Viewer |
| ALJHITCL_Approvers | Viewer |
| ALJHITCL_Viewers | Viewer |

---

**Used by:** IF1 (finance approver picker, beneficiary picker), IF2 (reassign approver picker), IF3 (additional approver picker)
**Test Cases Covered:** TC-017 (finance approver selection), TC-044 (reassign to another approver)
