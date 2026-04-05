# ALJHITCL Constants

## Appian Designer Steps

Navigate to: Appian Designer > New > Constant

---

### Constant 1: ALJHITCL_REMINDER_DAYS
- **Name:** ALJHITCL_REMINDER_DAYS
- **Type:** Number (Integer)
- **Value:** 1
- **Description:** Number of days before sending approval reminder email. Used by PM1 boundary timer event.
- **Referenced by:** PM1 (boundary timer), PM4 (reminder logic)

### Constant 2: ALJHITCL_MAX_COMMENT_LENGTH
- **Name:** ALJHITCL_MAX_COMMENT_LENGTH
- **Type:** Number (Integer)
- **Value:** 2000
- **Description:** Maximum characters for all comment fields in approval and additional action forms.
- **Referenced by:** IF2 (ApprovalTaskForm), IF3 (AdditionalActionsForm)

### Constant 3: ALJHITCL_DEFAULT_APPROVAL_DAYS
- **Name:** ALJHITCL_DEFAULT_APPROVAL_DAYS
- **Type:** Number (Integer)
- **Value:** 1
- **Description:** Default number of days allocated per approver when creating ApproverDetail records.
- **Referenced by:** PM1 (create approver details), PM2 (prior approval creation)

### Constant 4: ALJHITCL_REQUEST_ID_PREFIX
- **Name:** ALJHITCL_REQUEST_ID_PREFIX
- **Type:** Text
- **Value:** "CR"
- **Description:** Prefix for auto-generated request IDs. Format: CR-YYYYMMDD-NNNN
- **Referenced by:** ER2 (ALJHITCL_generateRequestId)

### Constant 5: ALJHITCL_SITE_URL
- **Name:** ALJHITCL_SITE_URL
- **Type:** Text
- **Value:** "eapproval.alj.com"
- **Description:** Base URL for links in email notifications.
- **Referenced by:** All email templates (PM1, PM2)

### Constant 6: ALJHITCL_BULK_UPLOAD_TEMPLATE
- **Name:** ALJHITCL_BULK_UPLOAD_TEMPLATE
- **Type:** Document
- **Value:** (Upload the Excel template to Appian and reference it)
- **Description:** Excel template document for bulk course upload. Template columns: courseCode, courseName, courseDescription, trainingProvider, courseCategory, durationValue, durationUnit, costSAR, startDate, endDate, location, maxCapacity
- **Referenced by:** IF5 (BulkUploadForm download link)

### Constant 7: ALJHITCL_USER_GUIDE_URL
- **Name:** ALJHITCL_USER_GUIDE_URL
- **Type:** Text
- **Value:** (URL to user guide video -- set during deployment)
- **Description:** URL for the "Play User Guide" link on the approval form.
- **Referenced by:** IF2 (ApprovalTaskForm user guide link)

### Constant 8: ALJHITCL_DEFAULT_MANAGER
- **Name:** ALJHITCL_DEFAULT_MANAGER
- **Type:** Text
- **Value:** (Fallback manager username -- set during deployment)
- **Description:** Fallback manager username if org hierarchy resolution fails.
- **Referenced by:** ER1 (ALJHITCL_getDirectManager)

### Constant 9: ALJHITCL_ADMIN_GROUP
- **Name:** ALJHITCL_ADMIN_GROUP
- **Type:** Group
- **Value:** (Reference to ALJHITCL_Admins group created in Task 2)
- **Description:** Reference to the ALJHITCL Admin security group.
- **Referenced by:** Record Action visibility expressions, process model security

### Constant 10: ALJHITCL_USERS_GROUP
- **Name:** ALJHITCL_USERS_GROUP
- **Type:** Group
- **Value:** (Reference to ALJHITCL_Users group created in Task 2)
- **Description:** Reference to the ALJHITCL Users security group.
- **Referenced by:** Record Action visibility expressions

---

## Bulk Upload Excel Template

Create an `.xlsx` file named `ALJHITCL_BulkUploadTemplate.xlsx` with the following headers in Row 1:

| Column | Header | Data Type | Required | Validation |
|--------|--------|-----------|----------|------------|
| A | courseCode | Text | Yes | Unique, no duplicates |
| B | courseName | Text | Yes | |
| C | courseDescription | Text | No | |
| D | trainingProvider | Text | Yes | |
| E | courseCategory | Dropdown | Yes | Technical, Soft Skills, Compliance, Leadership, Other |
| F | durationValue | Number | No | Positive integer |
| G | durationUnit | Dropdown | No | Hours, Days |
| H | costSAR | Decimal | Yes | Positive number |
| I | startDate | Date | No | DD/MM/YYYY format |
| J | endDate | Date | No | DD/MM/YYYY format, must be >= startDate |
| K | location | Text | No | Physical location or "Online" |
| L | maxCapacity | Number | No | Positive integer |

### Setup Instructions
1. Create the Excel file with headers above
2. Add data validation dropdowns for courseCategory (Column E) and durationUnit (Column G)
3. Upload to Appian: Admin Console > Document Management > Upload
4. Copy the Appian Document ID
5. Set ALJHITCL_BULK_UPLOAD_TEMPLATE constant value to the Document reference

---

## Environment-Specific Constants

The following constants require environment-specific values and must be configured during deployment:

| Constant | DEV Value | UAT Value | PROD Value |
|----------|-----------|-----------|------------|
| ALJHITCL_SITE_URL | dev-eapproval.alj.com | uat-eapproval.alj.com | eapproval.alj.com |
| ALJHITCL_USER_GUIDE_URL | (dev URL) | (UAT URL) | (prod URL) |
| ALJHITCL_DEFAULT_MANAGER | (dev admin) | (UAT admin) | (prod fallback manager) |
| ALJHITCL_BULK_UPLOAD_TEMPLATE | (dev doc ID) | (UAT doc ID) | (prod doc ID) |
| ALJHITCL_ADMIN_GROUP | (dev group) | (UAT group) | (prod group) |
| ALJHITCL_USERS_GROUP | (dev group) | (UAT group) | (prod group) |

Use Appian Import Customization Files (ICF) to manage these across environments.
