-- ============================================================
-- ALJHITCL Course Registration - Database Schema
-- Target: MariaDB (Appian 25.4)
-- Run in: Appian Admin Console > Data Source > Execute DDL
-- Version: 1.0 | CR-3269 | 05 April 2026
-- ============================================================

-- Table 1: Training Course Catalog
-- Used by: RT1 (ALJHITCL_TrainingCourse)
CREATE TABLE ALJHITCL_TrainingCourse (
  id                  INT AUTO_INCREMENT PRIMARY KEY,
  courseCode          VARCHAR(50)   NOT NULL,
  courseName         VARCHAR(255)  NOT NULL,
  courseDescription   TEXT,
  trainingProvider   VARCHAR(255)  NOT NULL,
  courseCategory      VARCHAR(50)   NOT NULL,
  durationValue       INT,
  durationUnit        VARCHAR(10),
  costSAR             DECIMAL(12,2) NOT NULL,
  startDate           DATE,
  endDate             DATE,
  location            VARCHAR(255),
  maxCapacity         INT,
  status              VARCHAR(20)   NOT NULL DEFAULT 'Active',
  createdBy           VARCHAR(255),
  createdOn           DATETIME      DEFAULT CURRENT_TIMESTAMP,
  modifiedBy          VARCHAR(255),
  modifiedOn          DATETIME      DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT uq_course_code UNIQUE (courseCode),
  INDEX idx_course_status (status),
  INDEX idx_course_category (courseCategory)
);

-- Table 2: Registration Request
-- Used by: RT2 (ALJHITCL_RegistrationRequest)
CREATE TABLE ALJHITCL_RegistrationRequest (
  id                    INT AUTO_INCREMENT PRIMARY KEY,
  requestId             VARCHAR(20)   NOT NULL,
  requestTitle          VARCHAR(500),
  requestFor            VARCHAR(10)   NOT NULL DEFAULT 'Self',
  requestedBy           VARCHAR(255)  NOT NULL,
  requestedForUser      VARCHAR(255)  NOT NULL,
  courseId               INT           NOT NULL,
  justification         TEXT          NOT NULL,
  riskDescription       TEXT,
  alternatives          TEXT,
  pros                  TEXT,
  cons                  TEXT,
  hasFinancialImpact    TINYINT(1)    DEFAULT 0,
  decisionRequested     TEXT,
  benefitExpected       TEXT,
  costLiabilityExpected TEXT,
  scope                 TEXT,
  timelineToImplement   DATE,
  selectedTemplate      VARCHAR(50),
  departmentRequired    VARCHAR(50)   DEFAULT 'Finance',
  requestType           VARCHAR(50),
  otherRequestType      VARCHAR(255),
  status                VARCHAR(30)   NOT NULL DEFAULT 'Draft',
  currentApprovalLevel  INT           DEFAULT 1,
  directManager         VARCHAR(255),
  financeApprover       VARCHAR(255),
  submittedOn           DATETIME,
  completedOn           DATETIME,
  createdBy             VARCHAR(255),
  createdOn             DATETIME      DEFAULT CURRENT_TIMESTAMP,
  modifiedBy            VARCHAR(255),
  modifiedOn            DATETIME      DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT uq_request_id UNIQUE (requestId),
  CONSTRAINT fk_request_course FOREIGN KEY (courseId)
    REFERENCES ALJHITCL_TrainingCourse(id),
  INDEX idx_request_status (status),
  INDEX idx_request_by (requestedBy),
  INDEX idx_request_submitted (submittedOn)
);

-- Table 3: Approver Detail
-- Used by: RT3 (ALJHITCL_ApproverDetail)
CREATE TABLE ALJHITCL_ApproverDetail (
  id                  INT AUTO_INCREMENT PRIMARY KEY,
  requestId           INT           NOT NULL,
  approverUser        VARCHAR(255)  NOT NULL,
  sequenceLevel       INT           NOT NULL,
  operation           VARCHAR(5)    DEFAULT 'AND',
  actionType          VARCHAR(20),
  numberOfDays        INT           DEFAULT 1,
  decision            VARCHAR(20),
  decisionDate        DATETIME,
  comments            TEXT,
  isPriorApprover     TINYINT(1)    DEFAULT 0,
  parentApproverId    INT,

  CONSTRAINT fk_approver_request FOREIGN KEY (requestId)
    REFERENCES ALJHITCL_RegistrationRequest(id),
  CONSTRAINT fk_approver_parent FOREIGN KEY (parentApproverId)
    REFERENCES ALJHITCL_ApproverDetail(id),
  INDEX idx_approver_request (requestId),
  INDEX idx_approver_user (approverUser)
);

-- Table 4: Request Document
-- Used by: RT4 (ALJHITCL_RequestDocument)
CREATE TABLE ALJHITCL_RequestDocument (
  id                  INT AUTO_INCREMENT PRIMARY KEY,
  requestId           INT           NOT NULL,
  documentType        VARCHAR(20)   NOT NULL,
  documentName        VARCHAR(255),
  description         TEXT,
  classification      VARCHAR(50),
  appianDocumentId    INT,
  version             INT           DEFAULT 1,
  uploadedBy          VARCHAR(255),
  uploadedOn          DATETIME      DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT fk_doc_request FOREIGN KEY (requestId)
    REFERENCES ALJHITCL_RegistrationRequest(id),
  INDEX idx_doc_request (requestId)
);

-- Table 5: Request History (Audit Trail)
-- Used by: RT5 (ALJHITCL_RequestHistory)
CREATE TABLE ALJHITCL_RequestHistory (
  id                  INT AUTO_INCREMENT PRIMARY KEY,
  requestId           INT           NOT NULL,
  action              TEXT          NOT NULL,
  actionedBy          VARCHAR(255)  NOT NULL,
  actionedOn          DATETIME      DEFAULT CURRENT_TIMESTAMP,
  comments            TEXT,

  CONSTRAINT fk_history_request FOREIGN KEY (requestId)
    REFERENCES ALJHITCL_RegistrationRequest(id),
  INDEX idx_history_request (requestId),
  INDEX idx_history_date (actionedOn)
);
