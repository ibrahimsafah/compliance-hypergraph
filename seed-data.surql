-- ============================================
-- COMPLIANCE HYPERGRAPH - SurrealDB Schema
-- For financial services (broker-dealer context)
-- ============================================

-- ============================================
-- SCHEMA DEFINITIONS
-- ============================================

DEFINE TABLE framework SCHEMAFULL;
DEFINE FIELD name ON framework TYPE string;
DEFINE FIELD short_name ON framework TYPE string;
DEFINE FIELD description ON framework TYPE string;
DEFINE FIELD version ON framework TYPE option<string>;
DEFINE FIELD effective_date ON framework TYPE option<datetime>;
DEFINE FIELD authority ON framework TYPE string;
DEFINE FIELD url ON framework TYPE option<string>;
DEFINE FIELD created_at ON framework TYPE datetime DEFAULT time::now();

DEFINE TABLE obligation SCHEMAFULL;
DEFINE FIELD framework ON obligation TYPE record<framework>;
DEFINE FIELD identifier ON obligation TYPE string;
DEFINE FIELD title ON obligation TYPE string;
DEFINE FIELD description ON obligation TYPE string;
DEFINE FIELD category ON obligation TYPE string;
DEFINE FIELD criticality ON obligation TYPE string ASSERT $value IN ['critical', 'high', 'medium', 'low'];
DEFINE FIELD created_at ON obligation TYPE datetime DEFAULT time::now();

DEFINE TABLE control SCHEMAFULL;
DEFINE FIELD identifier ON control TYPE string;
DEFINE FIELD title ON control TYPE string;
DEFINE FIELD description ON control TYPE string;
DEFINE FIELD control_type ON control TYPE string ASSERT $value IN ['preventive', 'detective', 'corrective', 'directive'];
DEFINE FIELD automation ON control TYPE string ASSERT $value IN ['automated', 'semi-automated', 'manual'];
DEFINE FIELD owner ON control TYPE string;
DEFINE FIELD department ON control TYPE string;
DEFINE FIELD status ON control TYPE string ASSERT $value IN ['implemented', 'planned', 'in_progress', 'not_implemented'];
DEFINE FIELD implementation_date ON control TYPE option<datetime>;
DEFINE FIELD review_frequency ON control TYPE string;
DEFINE FIELD created_at ON control TYPE datetime DEFAULT time::now();

DEFINE TABLE evidence SCHEMAFULL;
DEFINE FIELD identifier ON evidence TYPE string;
DEFINE FIELD title ON evidence TYPE string;
DEFINE FIELD description ON evidence TYPE string;
DEFINE FIELD evidence_type ON evidence TYPE string ASSERT $value IN ['document', 'screenshot', 'log', 'report', 'attestation', 'configuration'];
DEFINE FIELD location ON evidence TYPE string;
DEFINE FIELD retention_period ON evidence TYPE string;
DEFINE FIELD last_collected ON evidence TYPE option<datetime>;
DEFINE FIELD next_collection ON evidence TYPE option<datetime>;
DEFINE FIELD created_at ON evidence TYPE datetime DEFAULT time::now();

DEFINE TABLE risk SCHEMAFULL;
DEFINE FIELD identifier ON risk TYPE string;
DEFINE FIELD title ON risk TYPE string;
DEFINE FIELD description ON risk TYPE string;
DEFINE FIELD category ON risk TYPE string;
DEFINE FIELD inherent_likelihood ON risk TYPE string ASSERT $value IN ['very_high', 'high', 'medium', 'low', 'very_low'];
DEFINE FIELD inherent_impact ON risk TYPE string ASSERT $value IN ['very_high', 'high', 'medium', 'low', 'very_low'];
DEFINE FIELD residual_likelihood ON risk TYPE option<string>;
DEFINE FIELD residual_impact ON risk TYPE option<string>;
DEFINE FIELD created_at ON risk TYPE datetime DEFAULT time::now();

-- Hyperedge: Maps controls to obligations across frameworks
DEFINE TABLE compliance_mapping SCHEMAFULL;
DEFINE FIELD identifier ON compliance_mapping TYPE string;
DEFINE FIELD title ON compliance_mapping TYPE string;
DEFINE FIELD description ON compliance_mapping TYPE option<string>;
DEFINE FIELD controls ON compliance_mapping TYPE array<record<control>>;
DEFINE FIELD obligations ON compliance_mapping TYPE array<record<obligation>>;
DEFINE FIELD frameworks ON compliance_mapping TYPE array<record<framework>>;
DEFINE FIELD evidence ON compliance_mapping TYPE array<record<evidence>>;
DEFINE FIELD risks ON compliance_mapping TYPE option<array<record<risk>>>;
DEFINE FIELD status ON compliance_mapping TYPE string ASSERT $value IN ['compliant', 'partial', 'non_compliant', 'not_assessed'];
DEFINE FIELD effectiveness ON compliance_mapping TYPE option<string> ASSERT $value IN ['effective', 'partially_effective', 'ineffective', 'not_tested'];
DEFINE FIELD last_assessed ON compliance_mapping TYPE option<datetime>;
DEFINE FIELD next_assessment ON compliance_mapping TYPE option<datetime>;
DEFINE FIELD notes ON compliance_mapping TYPE option<string>;
DEFINE FIELD created_at ON compliance_mapping TYPE datetime DEFAULT time::now();

-- ============================================
-- INDEXES
-- ============================================

DEFINE INDEX idx_framework_short_name ON framework FIELDS short_name UNIQUE;
DEFINE INDEX idx_obligation_identifier ON obligation FIELDS identifier;
DEFINE INDEX idx_obligation_framework ON obligation FIELDS framework;
DEFINE INDEX idx_control_identifier ON control FIELDS identifier UNIQUE;
DEFINE INDEX idx_control_status ON control FIELDS status;
DEFINE INDEX idx_evidence_identifier ON evidence FIELDS identifier UNIQUE;
DEFINE INDEX idx_compliance_mapping_status ON compliance_mapping FIELDS status;
DEFINE INDEX idx_risk_identifier ON risk FIELDS identifier UNIQUE;

-- ============================================
-- FRAMEWORKS
-- ============================================

CREATE framework:pci_dss SET
    name = 'Payment Card Industry Data Security Standard',
    short_name = 'PCI-DSS',
    description = 'Security standard for organizations that handle branded credit cards',
    version = '4.0',
    effective_date = d'2024-03-31',
    authority = 'PCI Security Standards Council',
    url = 'https://www.pcisecuritystandards.org/';

CREATE framework:sox SET
    name = 'Sarbanes-Oxley Act',
    short_name = 'SOX',
    description = 'US federal law mandating financial reporting and internal control requirements',
    version = '2002',
    effective_date = d'2002-07-30',
    authority = 'U.S. Congress / SEC',
    url = 'https://www.sec.gov/';

CREATE framework:finra SET
    name = 'Financial Industry Regulatory Authority Rules',
    short_name = 'FINRA',
    description = 'Self-regulatory organization rules for broker-dealers',
    version = '2024',
    authority = 'FINRA',
    url = 'https://www.finra.org/';

CREATE framework:sec_17a4 SET
    name = 'SEC Rule 17a-4',
    short_name = 'SEC 17a-4',
    description = 'Records retention requirements for broker-dealers',
    version = '2023 Amendment',
    authority = 'Securities and Exchange Commission',
    url = 'https://www.sec.gov/';

CREATE framework:gdpr SET
    name = 'General Data Protection Regulation',
    short_name = 'GDPR',
    description = 'EU regulation on data protection and privacy',
    version = '2016/679',
    effective_date = d'2018-05-25',
    authority = 'European Union',
    url = 'https://gdpr.eu/';

CREATE framework:glba SET
    name = 'Gramm-Leach-Bliley Act',
    short_name = 'GLBA',
    description = 'US law requiring financial institutions to protect consumer financial information',
    version = '1999',
    effective_date = d'1999-11-12',
    authority = 'U.S. Congress / FTC',
    url = 'https://www.ftc.gov/';

CREATE framework:nist_csf SET
    name = 'NIST Cybersecurity Framework',
    short_name = 'NIST CSF',
    description = 'Voluntary framework for managing cybersecurity risk',
    version = '2.0',
    effective_date = d'2024-02-26',
    authority = 'National Institute of Standards and Technology',
    url = 'https://www.nist.gov/cyberframework';

CREATE framework:cobit SET
    name = 'Control Objectives for Information and Related Technologies',
    short_name = 'COBIT',
    description = 'Framework for IT governance and management',
    version = '2019',
    authority = 'ISACA',
    url = 'https://www.isaca.org/';

CREATE framework:iso_27001 SET
    name = 'ISO/IEC 27001',
    short_name = 'ISO 27001',
    description = 'International standard for information security management systems',
    version = '2022',
    authority = 'ISO/IEC',
    url = 'https://www.iso.org/';

CREATE framework:ffiec SET
    name = 'Federal Financial Institutions Examination Council Guidelines',
    short_name = 'FFIEC',
    description = 'Interagency guidelines for financial institution examination',
    authority = 'FFIEC',
    url = 'https://www.ffiec.gov/';

-- ============================================
-- OBLIGATIONS
-- ============================================

-- PCI-DSS Obligations
CREATE obligation:pci_1_1 SET
    framework = framework:pci_dss,
    identifier = 'PCI-DSS 1.1',
    title = 'Install and maintain network security controls',
    description = 'Processes and mechanisms for installing and maintaining network security controls are defined and understood',
    category = 'Network Security',
    criticality = 'critical';

CREATE obligation:pci_3_4 SET
    framework = framework:pci_dss,
    identifier = 'PCI-DSS 3.4',
    title = 'Render PAN unreadable',
    description = 'Primary Account Number is rendered unreadable anywhere it is stored using strong cryptography',
    category = 'Data Protection',
    criticality = 'critical';

CREATE obligation:pci_8_3_1 SET
    framework = framework:pci_dss,
    identifier = 'PCI-DSS 8.3.1',
    title = 'Multi-factor authentication for administrative access',
    description = 'All individual administrative access to the CDE uses multi-factor authentication',
    category = 'Access Control',
    criticality = 'critical';

CREATE obligation:pci_10_1 SET
    framework = framework:pci_dss,
    identifier = 'PCI-DSS 10.1',
    title = 'Audit log implementation',
    description = 'Processes and mechanisms for logging and monitoring all access to system components and cardholder data are defined and documented',
    category = 'Logging & Monitoring',
    criticality = 'high';

CREATE obligation:pci_12_6 SET
    framework = framework:pci_dss,
    identifier = 'PCI-DSS 12.6',
    title = 'Security awareness program',
    description = 'Security awareness education is an ongoing activity for all personnel',
    category = 'Security Awareness',
    criticality = 'medium';

-- SOX Obligations
CREATE obligation:sox_302 SET
    framework = framework:sox,
    identifier = 'SOX Section 302',
    title = 'Corporate responsibility for financial reports',
    description = 'CEO and CFO must certify quarterly and annual financial reports',
    category = 'Financial Reporting',
    criticality = 'critical';

CREATE obligation:sox_404 SET
    framework = framework:sox,
    identifier = 'SOX Section 404',
    title = 'Management assessment of internal controls',
    description = 'Annual assessment of internal control over financial reporting (ICFR)',
    category = 'Internal Controls',
    criticality = 'critical';

CREATE obligation:sox_itgc_ac SET
    framework = framework:sox,
    identifier = 'SOX ITGC-AC',
    title = 'IT General Controls - Access Controls',
    description = 'Logical access to programs and data is restricted to authorized personnel',
    category = 'IT General Controls',
    criticality = 'high';

CREATE obligation:sox_itgc_cm SET
    framework = framework:sox,
    identifier = 'SOX ITGC-CM',
    title = 'IT General Controls - Change Management',
    description = 'Changes to applications and systems are authorized, tested, and approved before implementation',
    category = 'IT General Controls',
    criticality = 'high';

CREATE obligation:sox_itgc_co SET
    framework = framework:sox,
    identifier = 'SOX ITGC-CO',
    title = 'IT General Controls - Computer Operations',
    description = 'Computer operations are performed in a manner that ensures data integrity and system availability',
    category = 'IT General Controls',
    criticality = 'high';

-- FINRA Obligations
CREATE obligation:finra_3110 SET
    framework = framework:finra,
    identifier = 'FINRA Rule 3110',
    title = 'Supervision',
    description = 'Establish and maintain a system to supervise activities of each associated person',
    category = 'Supervision',
    criticality = 'critical';

CREATE obligation:finra_4370 SET
    framework = framework:finra,
    identifier = 'FINRA Rule 4370',
    title = 'Business Continuity Plans',
    description = 'Create and maintain business continuity plans addressing emergency contact information, data backup, and recovery',
    category = 'Business Continuity',
    criticality = 'high';

CREATE obligation:finra_4512 SET
    framework = framework:finra,
    identifier = 'FINRA Rule 4512',
    title = 'Customer Account Information',
    description = 'Maintain accurate records of customer account information',
    category = 'Recordkeeping',
    criticality = 'high';

CREATE obligation:finra_2111 SET
    framework = framework:finra,
    identifier = 'FINRA Rule 2111',
    title = 'Suitability',
    description = 'Reasonable basis to believe recommendations are suitable for customers',
    category = 'Customer Protection',
    criticality = 'critical';

-- SEC 17a-4 Obligations
CREATE obligation:sec_17a4_records SET
    framework = framework:sec_17a4,
    identifier = 'SEC 17a-4(b)',
    title = 'Record retention periods',
    description = 'Preserve records for specified retention periods (3-6 years depending on record type)',
    category = 'Recordkeeping',
    criticality = 'critical';

CREATE obligation:sec_17a4_worm SET
    framework = framework:sec_17a4,
    identifier = 'SEC 17a-4(f)',
    title = 'Electronic recordkeeping requirements',
    description = 'Electronic storage media must preserve records in non-rewriteable, non-erasable format (WORM)',
    category = 'Recordkeeping',
    criticality = 'critical';

CREATE obligation:sec_17a4_audit SET
    framework = framework:sec_17a4,
    identifier = 'SEC 17a-4(f)(3)',
    title = 'Audit system requirements',
    description = 'Maintain audit system providing accountability for record input and verification',
    category = 'Audit',
    criticality = 'high';

-- GDPR Obligations
CREATE obligation:gdpr_art6 SET
    framework = framework:gdpr,
    identifier = 'GDPR Article 6',
    title = 'Lawfulness of processing',
    description = 'Processing of personal data must have a lawful basis',
    category = 'Data Processing',
    criticality = 'critical';

CREATE obligation:gdpr_art17 SET
    framework = framework:gdpr,
    identifier = 'GDPR Article 17',
    title = 'Right to erasure',
    description = 'Data subjects have the right to obtain erasure of personal data (right to be forgotten)',
    category = 'Data Subject Rights',
    criticality = 'high';

CREATE obligation:gdpr_art32 SET
    framework = framework:gdpr,
    identifier = 'GDPR Article 32',
    title = 'Security of processing',
    description = 'Implement appropriate technical and organizational security measures',
    category = 'Security',
    criticality = 'high';

CREATE obligation:gdpr_art33 SET
    framework = framework:gdpr,
    identifier = 'GDPR Article 33',
    title = 'Breach notification',
    description = 'Notify supervisory authority within 72 hours of becoming aware of a personal data breach',
    category = 'Incident Response',
    criticality = 'critical';

-- GLBA Obligations
CREATE obligation:glba_safeguards SET
    framework = framework:glba,
    identifier = 'GLBA Safeguards Rule',
    title = 'Safeguards Rule',
    description = 'Develop, implement, and maintain a comprehensive information security program',
    category = 'Information Security',
    criticality = 'critical';

CREATE obligation:glba_privacy SET
    framework = framework:glba,
    identifier = 'GLBA Privacy Rule',
    title = 'Privacy Rule',
    description = 'Provide privacy notices and allow customers to opt out of information sharing',
    category = 'Privacy',
    criticality = 'high';

-- NIST CSF Obligations
CREATE obligation:nist_id_am SET
    framework = framework:nist_csf,
    identifier = 'NIST CSF ID.AM',
    title = 'Asset Management',
    description = 'Physical devices, systems, software, and data flows are identified and managed',
    category = 'Identify',
    criticality = 'high';

CREATE obligation:nist_pr_ac SET
    framework = framework:nist_csf,
    identifier = 'NIST CSF PR.AC',
    title = 'Identity Management and Access Control',
    description = 'Access to assets and facilities is limited to authorized users, processes, and devices',
    category = 'Protect',
    criticality = 'critical';

CREATE obligation:nist_de_cm SET
    framework = framework:nist_csf,
    identifier = 'NIST CSF DE.CM',
    title = 'Security Continuous Monitoring',
    description = 'Information systems and assets are monitored to identify cybersecurity events',
    category = 'Detect',
    criticality = 'high';

CREATE obligation:nist_rs_rp SET
    framework = framework:nist_csf,
    identifier = 'NIST CSF RS.RP',
    title = 'Response Planning',
    description = 'Response processes and procedures are executed and maintained',
    category = 'Respond',
    criticality = 'high';

-- COBIT Obligations
CREATE obligation:cobit_apo12 SET
    framework = framework:cobit,
    identifier = 'COBIT APO12',
    title = 'Managed Risk',
    description = 'Continuously identify, assess, and reduce IT-related risk within tolerance levels',
    category = 'Risk Management',
    criticality = 'high';

CREATE obligation:cobit_bai06 SET
    framework = framework:cobit,
    identifier = 'COBIT BAI06',
    title = 'Managed IT Changes',
    description = 'Manage all changes in a controlled manner including standard changes and emergency maintenance',
    category = 'Change Management',
    criticality = 'high';

CREATE obligation:cobit_dss01 SET
    framework = framework:cobit,
    identifier = 'COBIT DSS01',
    title = 'Managed Operations',
    description = 'Coordinate and execute operational procedures required to deliver IT services',
    category = 'Operations',
    criticality = 'medium';

CREATE obligation:cobit_dss02 SET
    framework = framework:cobit,
    identifier = 'COBIT DSS02',
    title = 'Managed Service Requests and Incidents',
    description = 'Provide timely and effective response to user requests and resolution of all incident types',
    category = 'Service Management',
    criticality = 'high';

CREATE obligation:cobit_mea03 SET
    framework = framework:cobit,
    identifier = 'COBIT MEA03',
    title = 'Managed Compliance with External Requirements',
    description = 'Ensure the organization is compliant with all applicable external requirements',
    category = 'Compliance',
    criticality = 'critical';

-- ISO 27001 Obligations
CREATE obligation:iso_a5 SET
    framework = framework:iso_27001,
    identifier = 'ISO 27001 A.5',
    title = 'Organizational controls',
    description = 'Information security policies, organizational roles, and management responsibilities',
    category = 'Governance',
    criticality = 'high';

CREATE obligation:iso_a8 SET
    framework = framework:iso_27001,
    identifier = 'ISO 27001 A.8',
    title = 'Technological controls',
    description = 'Security of endpoints, privileged access rights, information access restriction',
    category = 'Technology',
    criticality = 'high';

-- ============================================
-- CONTROLS
-- ============================================

-- Access Control Controls
CREATE control:ctrl_mfa SET
    identifier = 'CTRL-AC-001',
    title = 'Multi-Factor Authentication',
    description = 'Okta MFA enforced for all administrative access to critical systems including CDE, production servers, and financial applications',
    control_type = 'preventive',
    automation = 'automated',
    owner = 'Identity and Access Management Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2023-06-15',
    review_frequency = 'quarterly';

CREATE control:ctrl_rbac SET
    identifier = 'CTRL-AC-002',
    title = 'Role-Based Access Control',
    description = 'ServiceNow-managed RBAC with quarterly access reviews and automated provisioning/deprovisioning',
    control_type = 'preventive',
    automation = 'semi-automated',
    owner = 'Identity and Access Management Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2022-01-10',
    review_frequency = 'quarterly';

CREATE control:ctrl_pam SET
    identifier = 'CTRL-AC-003',
    title = 'Privileged Access Management',
    description = 'CyberArk PAM for privileged account management with session recording and just-in-time access',
    control_type = 'preventive',
    automation = 'automated',
    owner = 'Privileged Access Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2023-03-01',
    review_frequency = 'monthly';

CREATE control:ctrl_access_review SET
    identifier = 'CTRL-AC-004',
    title = 'Periodic Access Review',
    description = 'Quarterly user access reviews for all critical systems with manager certification',
    control_type = 'detective',
    automation = 'semi-automated',
    owner = 'IAM Governance',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2021-04-01',
    review_frequency = 'quarterly';

-- Data Protection Controls
CREATE control:ctrl_encryption_rest SET
    identifier = 'CTRL-DP-001',
    title = 'Encryption at Rest',
    description = 'AES-256 encryption for all data at rest in databases, file systems, and backup media',
    control_type = 'preventive',
    automation = 'automated',
    owner = 'Data Security Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2022-08-20',
    review_frequency = 'annually';

CREATE control:ctrl_encryption_transit SET
    identifier = 'CTRL-DP-002',
    title = 'Encryption in Transit',
    description = 'TLS 1.3 enforced for all network communications with certificate management via HashiCorp Vault',
    control_type = 'preventive',
    automation = 'automated',
    owner = 'Network Security Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2023-01-15',
    review_frequency = 'annually';

CREATE control:ctrl_tokenization SET
    identifier = 'CTRL-DP-003',
    title = 'PAN Tokenization',
    description = 'Tokenization of Primary Account Numbers using Thales payShield HSM',
    control_type = 'preventive',
    automation = 'automated',
    owner = 'Payment Security Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2021-11-01',
    review_frequency = 'annually';

CREATE control:ctrl_dlp SET
    identifier = 'CTRL-DP-004',
    title = 'Data Loss Prevention',
    description = 'Microsoft Purview DLP policies for email, endpoints, and cloud storage',
    control_type = 'detective',
    automation = 'automated',
    owner = 'Data Security Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2023-09-01',
    review_frequency = 'monthly';

-- Network Security Controls
CREATE control:ctrl_firewall SET
    identifier = 'CTRL-NS-001',
    title = 'Network Segmentation and Firewalls',
    description = 'Palo Alto next-gen firewalls with micro-segmentation for CDE isolation',
    control_type = 'preventive',
    automation = 'automated',
    owner = 'Network Security Team',
    department = 'IT Infrastructure',
    status = 'implemented',
    implementation_date = d'2022-05-01',
    review_frequency = 'quarterly';

CREATE control:ctrl_ids SET
    identifier = 'CTRL-NS-002',
    title = 'Intrusion Detection System',
    description = 'CrowdStrike Falcon for endpoint detection and Darktrace for network anomaly detection',
    control_type = 'detective',
    automation = 'automated',
    owner = 'Security Operations Center',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2023-02-15',
    review_frequency = 'continuous';

CREATE control:ctrl_waf SET
    identifier = 'CTRL-NS-003',
    title = 'Web Application Firewall',
    description = 'Cloudflare WAF protecting customer-facing applications with OWASP ruleset',
    control_type = 'preventive',
    automation = 'automated',
    owner = 'Application Security Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2022-11-01',
    review_frequency = 'monthly';

-- Logging and Monitoring Controls
CREATE control:ctrl_siem SET
    identifier = 'CTRL-LM-001',
    title = 'Security Information and Event Management',
    description = 'Splunk SIEM with 90-day hot storage and 7-year cold storage for compliance',
    control_type = 'detective',
    automation = 'automated',
    owner = 'Security Operations Center',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2021-08-01',
    review_frequency = 'continuous';

CREATE control:ctrl_audit_logging SET
    identifier = 'CTRL-LM-002',
    title = 'Comprehensive Audit Logging',
    description = 'Centralized logging of all authentication, authorization, and data access events',
    control_type = 'detective',
    automation = 'automated',
    owner = 'Security Operations Center',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2021-08-01',
    review_frequency = 'continuous';

CREATE control:ctrl_log_integrity SET
    identifier = 'CTRL-LM-003',
    title = 'Log Integrity Protection',
    description = 'WORM storage for audit logs with cryptographic verification and tamper detection',
    control_type = 'preventive',
    automation = 'automated',
    owner = 'Compliance Engineering',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2022-03-01',
    review_frequency = 'annually';

-- Change Management Controls
CREATE control:ctrl_change_mgmt SET
    identifier = 'CTRL-CM-001',
    title = 'Change Management Process',
    description = 'ServiceNow Change Management with CAB approval for standard, normal, and emergency changes',
    control_type = 'preventive',
    automation = 'semi-automated',
    owner = 'Change Management Team',
    department = 'IT Operations',
    status = 'implemented',
    implementation_date = d'2020-06-01',
    review_frequency = 'monthly';

CREATE control:ctrl_code_review SET
    identifier = 'CTRL-CM-002',
    title = 'Code Review Process',
    description = 'Mandatory peer code review via GitHub pull requests with CODEOWNERS enforcement',
    control_type = 'preventive',
    automation = 'semi-automated',
    owner = 'Development Team Leads',
    department = 'Engineering',
    status = 'implemented',
    implementation_date = d'2021-01-01',
    review_frequency = 'continuous';

CREATE control:ctrl_cicd_security SET
    identifier = 'CTRL-CM-003',
    title = 'CI/CD Security Gates',
    description = 'Automated security scanning in CI/CD pipeline including SAST, DAST, and dependency scanning',
    control_type = 'preventive',
    automation = 'automated',
    owner = 'DevSecOps Team',
    department = 'Engineering',
    status = 'implemented',
    implementation_date = d'2023-04-01',
    review_frequency = 'continuous';

-- Business Continuity Controls
CREATE control:ctrl_bcp SET
    identifier = 'CTRL-BC-001',
    title = 'Business Continuity Plan',
    description = 'Documented BCP with annual testing and 4-hour RTO for critical trading systems',
    control_type = 'corrective',
    automation = 'manual',
    owner = 'Business Continuity Manager',
    department = 'Risk Management',
    status = 'implemented',
    implementation_date = d'2020-01-01',
    review_frequency = 'annually';

CREATE control:ctrl_dr SET
    identifier = 'CTRL-BC-002',
    title = 'Disaster Recovery',
    description = 'Active-active data centers with real-time replication and automated failover',
    control_type = 'corrective',
    automation = 'automated',
    owner = 'Infrastructure Team',
    department = 'IT Operations',
    status = 'implemented',
    implementation_date = d'2021-06-01',
    review_frequency = 'quarterly';

CREATE control:ctrl_backup SET
    identifier = 'CTRL-BC-003',
    title = 'Data Backup',
    description = 'Daily incremental and weekly full backups with 7-year retention and quarterly restore testing',
    control_type = 'corrective',
    automation = 'automated',
    owner = 'Infrastructure Team',
    department = 'IT Operations',
    status = 'implemented',
    implementation_date = d'2019-01-01',
    review_frequency = 'quarterly';

-- Incident Response Controls
CREATE control:ctrl_ir_plan SET
    identifier = 'CTRL-IR-001',
    title = 'Incident Response Plan',
    description = 'Documented incident response procedures with defined escalation paths and communication protocols',
    control_type = 'corrective',
    automation = 'manual',
    owner = 'Incident Response Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2020-03-01',
    review_frequency = 'annually';

CREATE control:ctrl_ir_playbooks SET
    identifier = 'CTRL-IR-002',
    title = 'Incident Response Playbooks',
    description = 'Specific playbooks for ransomware, data breach, DDoS, and insider threat scenarios',
    control_type = 'corrective',
    automation = 'semi-automated',
    owner = 'Incident Response Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2022-09-01',
    review_frequency = 'semi-annually';

CREATE control:ctrl_breach_notification SET
    identifier = 'CTRL-IR-003',
    title = 'Breach Notification Process',
    description = 'Defined process for regulatory notification within required timeframes (72 hours for GDPR)',
    control_type = 'corrective',
    automation = 'manual',
    owner = 'Privacy Office',
    department = 'Legal',
    status = 'implemented',
    implementation_date = d'2018-05-01',
    review_frequency = 'annually';

-- Security Awareness Controls
CREATE control:ctrl_security_training SET
    identifier = 'CTRL-SA-001',
    title = 'Security Awareness Training',
    description = 'Annual security awareness training via KnowBe4 with phishing simulations',
    control_type = 'preventive',
    automation = 'automated',
    owner = 'Security Awareness Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2019-06-01',
    review_frequency = 'annually';

CREATE control:ctrl_phishing_sim SET
    identifier = 'CTRL-SA-002',
    title = 'Phishing Simulation Program',
    description = 'Monthly phishing simulations with targeted training for users who fail',
    control_type = 'detective',
    automation = 'automated',
    owner = 'Security Awareness Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2020-01-01',
    review_frequency = 'monthly';

-- Vendor Management Controls
CREATE control:ctrl_vendor_risk SET
    identifier = 'CTRL-VM-001',
    title = 'Vendor Risk Assessment',
    description = 'Risk assessment of third-party vendors with annual review of critical vendors',
    control_type = 'preventive',
    automation = 'semi-automated',
    owner = 'Third Party Risk Management',
    department = 'Risk Management',
    status = 'implemented',
    implementation_date = d'2021-03-01',
    review_frequency = 'annually';

-- Privacy Controls
CREATE control:ctrl_privacy_notice SET
    identifier = 'CTRL-PV-001',
    title = 'Privacy Notice Management',
    description = 'Documented privacy notices with annual review and customer acknowledgment tracking',
    control_type = 'directive',
    automation = 'semi-automated',
    owner = 'Privacy Office',
    department = 'Legal',
    status = 'implemented',
    implementation_date = d'2018-05-01',
    review_frequency = 'annually';

CREATE control:ctrl_dsr SET
    identifier = 'CTRL-PV-002',
    title = 'Data Subject Request Handling',
    description = 'OneTrust-managed process for handling access, deletion, and portability requests within 30 days',
    control_type = 'corrective',
    automation = 'semi-automated',
    owner = 'Privacy Office',
    department = 'Legal',
    status = 'implemented',
    implementation_date = d'2018-05-01',
    review_frequency = 'monthly';

-- Risk Management Controls
CREATE control:ctrl_risk_assessment SET
    identifier = 'CTRL-RM-001',
    title = 'IT Risk Assessment',
    description = 'Annual IT risk assessment using FAIR methodology with quarterly updates',
    control_type = 'detective',
    automation = 'semi-automated',
    owner = 'IT Risk Management',
    department = 'Risk Management',
    status = 'implemented',
    implementation_date = d'2020-01-01',
    review_frequency = 'quarterly';

CREATE control:ctrl_vuln_mgmt SET
    identifier = 'CTRL-RM-002',
    title = 'Vulnerability Management',
    description = 'Qualys vulnerability scanning with 30-day critical remediation SLA',
    control_type = 'detective',
    automation = 'automated',
    owner = 'Vulnerability Management Team',
    department = 'IT Security',
    status = 'implemented',
    implementation_date = d'2019-09-01',
    review_frequency = 'continuous';

-- Asset Management Controls
CREATE control:ctrl_cmdb SET
    identifier = 'CTRL-AM-001',
    title = 'Configuration Management Database',
    description = 'ServiceNow CMDB with automated discovery and reconciliation',
    control_type = 'detective',
    automation = 'automated',
    owner = 'CMDB Team',
    department = 'IT Operations',
    status = 'implemented',
    implementation_date = d'2020-08-01',
    review_frequency = 'continuous';

CREATE control:ctrl_software_inventory SET
    identifier = 'CTRL-AM-002',
    title = 'Software Asset Inventory',
    description = 'Automated software inventory with license compliance tracking',
    control_type = 'detective',
    automation = 'automated',
    owner = 'Asset Management Team',
    department = 'IT Operations',
    status = 'implemented',
    implementation_date = d'2021-02-01',
    review_frequency = 'monthly';

-- ============================================
-- EVIDENCE
-- ============================================

CREATE evidence:ev_access_review SET
    identifier = 'EV-AC-001',
    title = 'Quarterly Access Review Report',
    description = 'Manager certifications and access review completion reports',
    evidence_type = 'report',
    location = 'SharePoint/Compliance/Access Reviews',
    retention_period = '7 years',
    last_collected = d'2024-12-15',
    next_collection = d'2025-03-15';

CREATE evidence:ev_mfa_config SET
    identifier = 'EV-AC-002',
    title = 'MFA Configuration Screenshot',
    description = 'Okta MFA policy configuration evidence',
    evidence_type = 'screenshot',
    location = 'SharePoint/Compliance/Access Controls',
    retention_period = '7 years',
    last_collected = d'2024-11-01';

CREATE evidence:ev_pam_logs SET
    identifier = 'EV-AC-003',
    title = 'Privileged Access Session Logs',
    description = 'CyberArk session recordings and access logs',
    evidence_type = 'log',
    location = 'CyberArk Vault',
    retention_period = '7 years',
    last_collected = d'2025-01-15';

CREATE evidence:ev_encryption_config SET
    identifier = 'EV-DP-001',
    title = 'Encryption Configuration Evidence',
    description = 'Database and storage encryption configuration documentation',
    evidence_type = 'configuration',
    location = 'SharePoint/Compliance/Data Protection',
    retention_period = '7 years',
    last_collected = d'2024-10-01';

CREATE evidence:ev_pen_test SET
    identifier = 'EV-NS-001',
    title = 'Annual Penetration Test Report',
    description = 'Third-party penetration test results and remediation tracking',
    evidence_type = 'report',
    location = 'SharePoint/Compliance/Security Assessments',
    retention_period = '7 years',
    last_collected = d'2024-09-30';

CREATE evidence:ev_firewall_rules SET
    identifier = 'EV-NS-002',
    title = 'Firewall Rule Review',
    description = 'Quarterly firewall rule review documentation',
    evidence_type = 'document',
    location = 'SharePoint/Compliance/Network Security',
    retention_period = '7 years',
    last_collected = d'2024-12-01';

CREATE evidence:ev_siem_alerts SET
    identifier = 'EV-LM-001',
    title = 'SIEM Alert Reports',
    description = 'Monthly security event and alert summary reports',
    evidence_type = 'report',
    location = 'Splunk/Scheduled Reports',
    retention_period = '7 years',
    last_collected = d'2025-01-01';

CREATE evidence:ev_audit_logs SET
    identifier = 'EV-LM-002',
    title = 'System Audit Logs',
    description = 'Authentication and authorization audit trail',
    evidence_type = 'log',
    location = 'Splunk/Indexes/audit',
    retention_period = '7 years';

CREATE evidence:ev_change_records SET
    identifier = 'EV-CM-001',
    title = 'Change Management Records',
    description = 'ServiceNow change tickets with approvals',
    evidence_type = 'document',
    location = 'ServiceNow/Change Management',
    retention_period = '7 years';

CREATE evidence:ev_bcp_test SET
    identifier = 'EV-BC-001',
    title = 'BCP Test Results',
    description = 'Annual business continuity plan test results and lessons learned',
    evidence_type = 'report',
    location = 'SharePoint/Compliance/Business Continuity',
    retention_period = '7 years',
    last_collected = d'2024-11-15';

CREATE evidence:ev_dr_test SET
    identifier = 'EV-BC-002',
    title = 'DR Failover Test Results',
    description = 'Quarterly disaster recovery failover test documentation',
    evidence_type = 'report',
    location = 'SharePoint/Compliance/Disaster Recovery',
    retention_period = '7 years',
    last_collected = d'2024-12-01';

CREATE evidence:ev_training_completion SET
    identifier = 'EV-SA-001',
    title = 'Security Training Completion Report',
    description = 'Annual security awareness training completion rates',
    evidence_type = 'report',
    location = 'KnowBe4/Reports',
    retention_period = '7 years',
    last_collected = d'2024-12-31';

CREATE evidence:ev_phishing_results SET
    identifier = 'EV-SA-002',
    title = 'Phishing Simulation Results',
    description = 'Monthly phishing simulation campaign results',
    evidence_type = 'report',
    location = 'KnowBe4/Campaigns',
    retention_period = '3 years',
    last_collected = d'2025-01-10';

CREATE evidence:ev_vendor_assessments SET
    identifier = 'EV-VM-001',
    title = 'Vendor Risk Assessments',
    description = 'Third-party vendor security assessments and SOC 2 reports',
    evidence_type = 'document',
    location = 'SharePoint/Compliance/Vendor Management',
    retention_period = '7 years',
    last_collected = d'2024-12-01';

CREATE evidence:ev_privacy_notices SET
    identifier = 'EV-PV-001',
    title = 'Privacy Notice Documentation',
    description = 'Current privacy notices and customer acknowledgments',
    evidence_type = 'document',
    location = 'SharePoint/Legal/Privacy',
    retention_period = '7 years',
    last_collected = d'2025-01-01';

CREATE evidence:ev_dsr_log SET
    identifier = 'EV-PV-002',
    title = 'Data Subject Request Log',
    description = 'OneTrust DSR tracking and completion records',
    evidence_type = 'report',
    location = 'OneTrust/Reports',
    retention_period = '7 years',
    last_collected = d'2025-01-15';

CREATE evidence:ev_risk_register SET
    identifier = 'EV-RM-001',
    title = 'IT Risk Register',
    description = 'Current IT risk register with risk ratings and treatment plans',
    evidence_type = 'document',
    location = 'SharePoint/Risk Management',
    retention_period = '7 years',
    last_collected = d'2025-01-01';

CREATE evidence:ev_vuln_reports SET
    identifier = 'EV-RM-002',
    title = 'Vulnerability Scan Reports',
    description = 'Qualys vulnerability scan results and remediation tracking',
    evidence_type = 'report',
    location = 'Qualys/Reports',
    retention_period = '3 years',
    last_collected = d'2025-01-14';

CREATE evidence:ev_sox_walkthrough SET
    identifier = 'EV-SOX-001',
    title = 'SOX Control Walkthrough Documentation',
    description = 'Annual SOX control walkthrough testing documentation',
    evidence_type = 'document',
    location = 'SharePoint/Compliance/SOX',
    retention_period = '7 years',
    last_collected = d'2024-11-30';

CREATE evidence:ev_pci_aoc SET
    identifier = 'EV-PCI-001',
    title = 'PCI-DSS Attestation of Compliance',
    description = 'Annual PCI-DSS AOC from QSA assessment',
    evidence_type = 'attestation',
    location = 'SharePoint/Compliance/PCI-DSS',
    retention_period = '7 years',
    last_collected = d'2024-12-15';

-- ============================================
-- RISKS
-- ============================================

CREATE risk:risk_data_breach SET
    identifier = 'RISK-001',
    title = 'Customer Data Breach',
    description = 'Unauthorized access to or disclosure of customer personal and financial data',
    category = 'Information Security',
    inherent_likelihood = 'medium',
    inherent_impact = 'very_high',
    residual_likelihood = 'low',
    residual_impact = 'very_high';

CREATE risk:risk_ransomware SET
    identifier = 'RISK-002',
    title = 'Ransomware Attack',
    description = 'Encryption of critical systems and data by malicious actors demanding ransom',
    category = 'Information Security',
    inherent_likelihood = 'high',
    inherent_impact = 'very_high',
    residual_likelihood = 'low',
    residual_impact = 'high';

CREATE risk:risk_insider_threat SET
    identifier = 'RISK-003',
    title = 'Insider Threat',
    description = 'Malicious or negligent actions by employees or contractors',
    category = 'Information Security',
    inherent_likelihood = 'medium',
    inherent_impact = 'high',
    residual_likelihood = 'low',
    residual_impact = 'medium';

CREATE risk:risk_third_party SET
    identifier = 'RISK-004',
    title = 'Third-Party Security Breach',
    description = 'Security incident at vendor or partner affecting company data',
    category = 'Third Party',
    inherent_likelihood = 'medium',
    inherent_impact = 'high',
    residual_likelihood = 'medium',
    residual_impact = 'medium';

CREATE risk:risk_system_outage SET
    identifier = 'RISK-005',
    title = 'Critical System Outage',
    description = 'Prolonged unavailability of trading or customer-facing systems',
    category = 'Operational',
    inherent_likelihood = 'medium',
    inherent_impact = 'very_high',
    residual_likelihood = 'low',
    residual_impact = 'high';

CREATE risk:risk_regulatory_penalty SET
    identifier = 'RISK-006',
    title = 'Regulatory Non-Compliance',
    description = 'Failure to meet regulatory requirements resulting in fines or sanctions',
    category = 'Compliance',
    inherent_likelihood = 'medium',
    inherent_impact = 'high',
    residual_likelihood = 'low',
    residual_impact = 'high';

CREATE risk:risk_fraud SET
    identifier = 'RISK-007',
    title = 'Financial Fraud',
    description = 'Fraudulent transactions or manipulation of financial data',
    category = 'Financial',
    inherent_likelihood = 'medium',
    inherent_impact = 'high',
    residual_likelihood = 'low',
    residual_impact = 'medium';

-- ============================================
-- COMPLIANCE MAPPINGS (HYPEREDGES)
-- ============================================

-- MFA Control Mapping - connects MFA control to multiple obligations across frameworks
CREATE compliance_mapping:map_mfa SET
    identifier = 'MAP-001',
    title = 'Multi-Factor Authentication Implementation',
    description = 'MFA control satisfying access control requirements across PCI-DSS, SOX, NIST, and ISO 27001',
    controls = [control:ctrl_mfa, control:ctrl_pam],
    obligations = [
        obligation:pci_8_3_1,
        obligation:sox_itgc_ac,
        obligation:nist_pr_ac,
        obligation:iso_a8,
        obligation:glba_safeguards
    ],
    frameworks = [
        framework:pci_dss,
        framework:sox,
        framework:nist_csf,
        framework:iso_27001,
        framework:glba
    ],
    evidence = [evidence:ev_mfa_config, evidence:ev_access_review, evidence:ev_pam_logs],
    risks = [risk:risk_data_breach, risk:risk_insider_threat],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-12-01',
    next_assessment = d'2025-03-01';

-- Data Encryption Mapping
CREATE compliance_mapping:map_encryption SET
    identifier = 'MAP-002',
    title = 'Data Encryption Implementation',
    description = 'Encryption controls satisfying data protection requirements',
    controls = [control:ctrl_encryption_rest, control:ctrl_encryption_transit, control:ctrl_tokenization],
    obligations = [
        obligation:pci_3_4,
        obligation:gdpr_art32,
        obligation:glba_safeguards,
        obligation:iso_a8
    ],
    frameworks = [
        framework:pci_dss,
        framework:gdpr,
        framework:glba,
        framework:iso_27001
    ],
    evidence = [evidence:ev_encryption_config, evidence:ev_pen_test],
    risks = [risk:risk_data_breach],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-11-15',
    next_assessment = d'2025-05-15';

-- Audit Logging Mapping
CREATE compliance_mapping:map_logging SET
    identifier = 'MAP-003',
    title = 'Audit Logging and Monitoring',
    description = 'Comprehensive logging controls meeting multiple regulatory requirements',
    controls = [control:ctrl_siem, control:ctrl_audit_logging, control:ctrl_log_integrity],
    obligations = [
        obligation:pci_10_1,
        obligation:sox_itgc_co,
        obligation:sec_17a4_audit,
        obligation:nist_de_cm,
        obligation:cobit_dss01
    ],
    frameworks = [
        framework:pci_dss,
        framework:sox,
        framework:sec_17a4,
        framework:nist_csf,
        framework:cobit
    ],
    evidence = [evidence:ev_siem_alerts, evidence:ev_audit_logs],
    risks = [risk:risk_data_breach, risk:risk_fraud, risk:risk_regulatory_penalty],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-12-15',
    next_assessment = d'2025-03-15';

-- Change Management Mapping
CREATE compliance_mapping:map_change_mgmt SET
    identifier = 'MAP-004',
    title = 'Change Management Controls',
    description = 'Change management process meeting IT governance requirements',
    controls = [control:ctrl_change_mgmt, control:ctrl_code_review, control:ctrl_cicd_security],
    obligations = [
        obligation:sox_itgc_cm,
        obligation:cobit_bai06,
        obligation:pci_1_1,
        obligation:iso_a8
    ],
    frameworks = [
        framework:sox,
        framework:cobit,
        framework:pci_dss,
        framework:iso_27001
    ],
    evidence = [evidence:ev_change_records, evidence:ev_sox_walkthrough],
    risks = [risk:risk_system_outage, risk:risk_data_breach],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-10-01',
    next_assessment = d'2025-04-01';

-- Business Continuity Mapping
CREATE compliance_mapping:map_bcp SET
    identifier = 'MAP-005',
    title = 'Business Continuity Program',
    description = 'BCP and DR controls meeting resilience requirements',
    controls = [control:ctrl_bcp, control:ctrl_dr, control:ctrl_backup],
    obligations = [
        obligation:finra_4370,
        obligation:sox_itgc_co,
        obligation:nist_rs_rp,
        obligation:cobit_dss01
    ],
    frameworks = [
        framework:finra,
        framework:sox,
        framework:nist_csf,
        framework:cobit
    ],
    evidence = [evidence:ev_bcp_test, evidence:ev_dr_test],
    risks = [risk:risk_system_outage, risk:risk_ransomware],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-11-15',
    next_assessment = d'2025-05-15';

-- Access Control Program Mapping
CREATE compliance_mapping:map_access_control SET
    identifier = 'MAP-006',
    title = 'Access Control Program',
    description = 'Comprehensive access control meeting identity management requirements',
    controls = [control:ctrl_rbac, control:ctrl_access_review, control:ctrl_pam],
    obligations = [
        obligation:sox_itgc_ac,
        obligation:nist_pr_ac,
        obligation:pci_8_3_1,
        obligation:iso_a8,
        obligation:cobit_dss02
    ],
    frameworks = [
        framework:sox,
        framework:nist_csf,
        framework:pci_dss,
        framework:iso_27001,
        framework:cobit
    ],
    evidence = [evidence:ev_access_review, evidence:ev_pam_logs, evidence:ev_sox_walkthrough],
    risks = [risk:risk_insider_threat, risk:risk_data_breach, risk:risk_fraud],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-12-15',
    next_assessment = d'2025-03-15';

-- Incident Response Mapping
CREATE compliance_mapping:map_incident_response SET
    identifier = 'MAP-007',
    title = 'Incident Response Program',
    description = 'Incident response capabilities meeting breach notification and response requirements',
    controls = [control:ctrl_ir_plan, control:ctrl_ir_playbooks, control:ctrl_breach_notification],
    obligations = [
        obligation:gdpr_art33,
        obligation:nist_rs_rp,
        obligation:glba_safeguards,
        obligation:finra_3110
    ],
    frameworks = [
        framework:gdpr,
        framework:nist_csf,
        framework:glba,
        framework:finra
    ],
    evidence = [evidence:ev_bcp_test],
    risks = [risk:risk_data_breach, risk:risk_ransomware, risk:risk_regulatory_penalty],
    status = 'compliant',
    effectiveness = 'partially_effective',
    last_assessed = d'2024-09-01',
    next_assessment = d'2025-03-01',
    notes = 'Playbooks need update for new ransomware variants';

-- Security Awareness Mapping
CREATE compliance_mapping:map_security_awareness SET
    identifier = 'MAP-008',
    title = 'Security Awareness Program',
    description = 'Security training and awareness meeting personnel security requirements',
    controls = [control:ctrl_security_training, control:ctrl_phishing_sim],
    obligations = [
        obligation:pci_12_6,
        obligation:glba_safeguards,
        obligation:iso_a5,
        obligation:nist_pr_ac
    ],
    frameworks = [
        framework:pci_dss,
        framework:glba,
        framework:iso_27001,
        framework:nist_csf
    ],
    evidence = [evidence:ev_training_completion, evidence:ev_phishing_results],
    risks = [risk:risk_insider_threat, risk:risk_data_breach],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-12-31',
    next_assessment = d'2025-06-30';

-- Privacy Program Mapping
CREATE compliance_mapping:map_privacy SET
    identifier = 'MAP-009',
    title = 'Privacy Program',
    description = 'Privacy controls meeting data protection and privacy requirements',
    controls = [control:ctrl_privacy_notice, control:ctrl_dsr, control:ctrl_dlp],
    obligations = [
        obligation:gdpr_art6,
        obligation:gdpr_art17,
        obligation:glba_privacy
    ],
    frameworks = [
        framework:gdpr,
        framework:glba
    ],
    evidence = [evidence:ev_privacy_notices, evidence:ev_dsr_log],
    risks = [risk:risk_regulatory_penalty, risk:risk_data_breach],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-11-01',
    next_assessment = d'2025-05-01';

-- Network Security Mapping
CREATE compliance_mapping:map_network_security SET
    identifier = 'MAP-010',
    title = 'Network Security Program',
    description = 'Network security controls protecting the cardholder data environment',
    controls = [control:ctrl_firewall, control:ctrl_ids, control:ctrl_waf],
    obligations = [
        obligation:pci_1_1,
        obligation:nist_pr_ac,
        obligation:nist_de_cm,
        obligation:iso_a8
    ],
    frameworks = [
        framework:pci_dss,
        framework:nist_csf,
        framework:iso_27001
    ],
    evidence = [evidence:ev_firewall_rules, evidence:ev_pen_test, evidence:ev_siem_alerts],
    risks = [risk:risk_data_breach, risk:risk_ransomware],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-12-01',
    next_assessment = d'2025-06-01';

-- Records Retention Mapping
CREATE compliance_mapping:map_records SET
    identifier = 'MAP-011',
    title = 'Records Retention Program',
    description = 'Records management meeting SEC and FINRA retention requirements',
    controls = [control:ctrl_log_integrity, control:ctrl_backup],
    obligations = [
        obligation:sec_17a4_records,
        obligation:sec_17a4_worm,
        obligation:finra_4512
    ],
    frameworks = [
        framework:sec_17a4,
        framework:finra
    ],
    evidence = [evidence:ev_audit_logs],
    risks = [risk:risk_regulatory_penalty],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-10-15',
    next_assessment = d'2025-04-15';

-- Risk Management Mapping
CREATE compliance_mapping:map_risk_mgmt SET
    identifier = 'MAP-012',
    title = 'IT Risk Management Program',
    description = 'Risk management processes meeting governance requirements',
    controls = [control:ctrl_risk_assessment, control:ctrl_vuln_mgmt, control:ctrl_vendor_risk],
    obligations = [
        obligation:cobit_apo12,
        obligation:cobit_mea03,
        obligation:nist_id_am,
        obligation:iso_a5
    ],
    frameworks = [
        framework:cobit,
        framework:nist_csf,
        framework:iso_27001
    ],
    evidence = [evidence:ev_risk_register, evidence:ev_vuln_reports, evidence:ev_vendor_assessments],
    risks = [risk:risk_third_party, risk:risk_regulatory_penalty],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2025-01-01',
    next_assessment = d'2025-04-01';

-- Asset Management Mapping
CREATE compliance_mapping:map_asset_mgmt SET
    identifier = 'MAP-013',
    title = 'IT Asset Management Program',
    description = 'Asset inventory and configuration management',
    controls = [control:ctrl_cmdb, control:ctrl_software_inventory],
    obligations = [
        obligation:nist_id_am,
        obligation:cobit_dss01,
        obligation:pci_1_1
    ],
    frameworks = [
        framework:nist_csf,
        framework:cobit,
        framework:pci_dss
    ],
    evidence = [],
    risks = [risk:risk_data_breach],
    status = 'partial',
    effectiveness = 'partially_effective',
    last_assessed = d'2024-08-01',
    next_assessment = d'2025-02-01',
    notes = 'CMDB accuracy improvement project in progress';

-- SOX ITGC Comprehensive Mapping
CREATE compliance_mapping:map_sox_itgc SET
    identifier = 'MAP-014',
    title = 'SOX IT General Controls',
    description = 'Comprehensive SOX ITGC program covering all control domains',
    controls = [
        control:ctrl_rbac,
        control:ctrl_access_review,
        control:ctrl_change_mgmt,
        control:ctrl_backup,
        control:ctrl_siem
    ],
    obligations = [
        obligation:sox_302,
        obligation:sox_404,
        obligation:sox_itgc_ac,
        obligation:sox_itgc_cm,
        obligation:sox_itgc_co
    ],
    frameworks = [framework:sox],
    evidence = [
        evidence:ev_access_review,
        evidence:ev_change_records,
        evidence:ev_sox_walkthrough,
        evidence:ev_audit_logs
    ],
    risks = [risk:risk_regulatory_penalty, risk:risk_fraud],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-11-30',
    next_assessment = d'2025-05-30';

-- PCI-DSS Comprehensive Mapping
CREATE compliance_mapping:map_pci_comprehensive SET
    identifier = 'MAP-015',
    title = 'PCI-DSS Compliance Program',
    description = 'Comprehensive PCI-DSS compliance covering all requirements',
    controls = [
        control:ctrl_firewall,
        control:ctrl_encryption_rest,
        control:ctrl_encryption_transit,
        control:ctrl_tokenization,
        control:ctrl_mfa,
        control:ctrl_rbac,
        control:ctrl_siem,
        control:ctrl_security_training
    ],
    obligations = [
        obligation:pci_1_1,
        obligation:pci_3_4,
        obligation:pci_8_3_1,
        obligation:pci_10_1,
        obligation:pci_12_6
    ],
    frameworks = [framework:pci_dss],
    evidence = [
        evidence:ev_pci_aoc,
        evidence:ev_pen_test,
        evidence:ev_firewall_rules,
        evidence:ev_encryption_config,
        evidence:ev_mfa_config,
        evidence:ev_siem_alerts,
        evidence:ev_training_completion
    ],
    risks = [risk:risk_data_breach, risk:risk_regulatory_penalty],
    status = 'compliant',
    effectiveness = 'effective',
    last_assessed = d'2024-12-15',
    next_assessment = d'2025-12-15';

-- ============================================
-- USEFUL QUERIES
-- ============================================

-- Example: Find all controls that satisfy a specific obligation
-- SELECT controls FROM compliance_mapping WHERE obligations CONTAINS obligation:pci_8_3_1;

-- Example: Find all obligations satisfied by a specific control
-- SELECT obligations, frameworks FROM compliance_mapping WHERE controls CONTAINS control:ctrl_mfa;

-- Example: Find compliance gaps (non-compliant or partial mappings)
-- SELECT identifier, title, status, notes FROM compliance_mapping WHERE status IN ['non_compliant', 'partial'];

-- Example: Find all mappings for a specific framework
-- SELECT * FROM compliance_mapping WHERE frameworks CONTAINS framework:sox;

-- Example: Get control coverage by framework
-- SELECT 
--     frameworks,
--     count() AS mapping_count,
--     array::distinct(controls) AS unique_controls
-- FROM compliance_mapping
-- GROUP BY frameworks;

-- Example: Find controls with upcoming assessments
-- SELECT identifier, title, next_assessment FROM compliance_mapping WHERE next_assessment < time::now() + 30d;

-- Example: Traverse from framework to controls (graph query)
-- SELECT 
--     ->compliance_mapping->controls AS implementing_controls 
-- FROM framework:pci_dss;
