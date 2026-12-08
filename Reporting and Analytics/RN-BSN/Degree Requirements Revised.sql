-- Corrected 2026-12-02: IDs excluded from output; term default is date-derived where applicable.
-- Historical cohort is preserved; join evidence to the PROD active roster before integration.
-- Course evidence is not audited degree completion.
-- Degree Requirements evidence draft; authorized staff validate results.
-- Humanities/language course pools come from non-student degree-audit definitions.
-- Catalog rules differ: course evidence does not certify requirement completion.
-- Language pairs: ASL 2140C/2150C, SPN 1120C/1121C, FRE 1120C/1121C.
-- Current RN-BSN rules include CHM 1020; older catalogs include CGS 1100C.
-- Current General Ed elective and prior-degree waiver require catalog/audit validation.
-- Current FCLE definition accepts score 1 or FCLE attribute; attribute history is shown separately.
-- Transfer records are retained; equivalency application is not certified.
-- Recorded pass flags are evidence, not official curriculum fulfillment.
-- FCLE test code numeric score 1 = Passed, per user confirmation; other scores remain unverified.
-- FCLT exam scores are not interpreted. No Result refers only to the FCLE indicator.
-- Attribute history is dated evidence; current fulfillment and catalog applicability remain pending.
-- BACC billing attributes are excluded from academic fulfillment.
WITH settings AS (SELECT COALESCE([[CAST({{academic_period}} AS TEXT),]] (SELECT MIN(stvterm_code)::TEXT FROM saturn.stvterm WHERE CURRENT_DATE BETWEEN stvterm_start_date::DATE AND stvterm_end_date::DATE AND RIGHT(stvterm_code,2) IN ('10','20','30') HAVING COUNT(*)=1)) AS selected_term),
cohort AS (
 SELECT DISTINCT a.person_uid FROM odsmgr.academic_study a CROSS JOIN settings s
 WHERE a.program='7610' AND a.academic_period>='202010'
 AND a.academic_period<=s.selected_term
), names AS (
 SELECT p.person_uid,MAX(p.id) AS student_id,MAX(p.last_name) AS last_name,
 MAX(p.first_name) AS first_name FROM (SELECT DISTINCT ON (person_uid) * FROM odsmgr.person_sensitive ORDER BY person_uid,id,last_name,first_name) p
 JOIN cohort c ON c.person_uid=p.person_uid GROUP BY p.person_uid
), attempts AS (
 SELECT sc.person_uid,CONCAT(TRIM(sc.subject),TRIM(sc.course_number)) AS course,
 sc.academic_period,sc.course_reference_number,sc.registration_sequence_number,
 CONCAT(sc.academic_period,' | ',CASE WHEN sc.transfer_course_ind='Y' THEN 'Transfer grade withheld' ELSE COALESCE(NULLIF(TRIM(sc.final_grade),''),'No final grade') END,' | ',
 CASE WHEN sc.withdrawn_ind='Y' THEN 'Withdrawn'
 WHEN sc.waitlist_ind='Y' THEN 'Waitlisted'
 WHEN sc.incomplete_grade_ind='Y' THEN 'Incomplete'
 WHEN sc.course_failed_ind='Y' THEN 'Failed'
 WHEN sc.course_passed_ind='Y' AND sc.in_progress_course_ind='Y' THEN 'Review conflicting source flags'
 WHEN sc.in_progress_course_ind='Y' THEN 'In Progress'
 WHEN sc.course_passed_ind='Y' THEN 'Recorded pass'
 ELSE 'Review source status' END,' | ',
 CASE WHEN sc.transfer_course_ind='Y' THEN 'Transfer course record'
 WHEN sc.institution_course_ind='Y' THEN 'Institutional course record'
 ELSE 'Course origin unclassified' END) AS evidence
 FROM odsmgr.student_course sc JOIN cohort c ON c.person_uid=sc.person_uid
 CROSS JOIN settings s
 WHERE CONCAT(TRIM(sc.subject),TRIM(sc.course_number)) IN
 ('STA2023','MAC1105','ENC1101','ENC1102','SPC2608','POS1041','AMH1020','AML2010','AML2020','ARH2000','ARH2050','ARH2051','ENL2012','ENL2022','HUM2020','HUM2210','HUM2230','LIT2000','LIT2110','LIT2120','MUL2010','PHI2010','PHI2635','REL2300','THE2000','ASL2140C','ASL2150C','SPN1120C','SPN1121C','FRE1120C','FRE1121C','CHM1020','CGS1100C')
 AND sc.academic_period<=s.selected_term
), matrix AS (
 SELECT person_uid,
 STRING_AGG(evidence,'; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course='STA2023') AS "STA 2023 Evidence",
 STRING_AGG(evidence,'; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course='MAC1105') AS "MAC 1105 Evidence",
 STRING_AGG(evidence,'; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course='ENC1101') AS "ENC 1101 Evidence",
 STRING_AGG(evidence,'; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course='ENC1102') AS "ENC 1102 Evidence",
 STRING_AGG(evidence,'; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course='SPC2608') AS "SPC 2608 Evidence",
 STRING_AGG(CONCAT(course,': ',evidence),'; ' ORDER BY academic_period,course_reference_number,registration_sequence_number)
 FILTER (WHERE course IN ('POS1041','AMH1020')) AS civic_course_evidence
,
 STRING_AGG(CONCAT(course,': ',evidence),'; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course IN ('AML2010','AML2020','ARH2000','ARH2050','ARH2051','ENL2012','ENL2022','HUM2020','HUM2210','HUM2230','LIT2000','LIT2110','LIT2120','MUL2010','PHI2010','PHI2635','REL2300','THE2000')) AS humanities_evidence,
 STRING_AGG(CONCAT(course,': ',evidence),'; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course IN ('ASL2140C','ASL2150C','SPN1120C','SPN1121C','FRE1120C','FRE1121C')) AS language_course_evidence,
 STRING_AGG(evidence,'; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course='CHM1020') AS chemistry_evidence,
 STRING_AGG(evidence,'; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course='CGS1100C') AS microcomputer_evidence
 FROM attempts GROUP BY person_uid
), fcle AS (
 SELECT t.person_uid,
 BOOL_OR(CASE WHEN TRIM(t.test_score::TEXT) ~ '^[0-9]+([.][0-9]+)?$'
 THEN TRIM(t.test_score::TEXT)::NUMERIC=1 ELSE FALSE END) AS has_pass,
 COUNT(*) FILTER (WHERE NULLIF(TRIM(t.test_score::TEXT),'') IS NOT NULL) AS scored_records
 FROM odsmgr.test t JOIN cohort c ON c.person_uid=t.person_uid
 WHERE t.test='FCLE' GROUP BY t.person_uid
), attributes AS (
 SELECT a.person_uid,
 STRING_AGG(DISTINCT CONCAT(a.academic_period,': ',a.student_attribute,' - ',a.student_attribute_desc),'; '
 ORDER BY CONCAT(a.academic_period,': ',a.student_attribute,' - ',a.student_attribute_desc))
 FILTER (WHERE a.student_attribute IN ('FLM','NFLM')) AS language_evidence,
 STRING_AGG(DISTINCT CONCAT(a.academic_period,': ',a.student_attribute,' - ',a.student_attribute_desc),'; '
 ORDER BY CONCAT(a.academic_period,': ',a.student_attribute,' - ',a.student_attribute_desc))
 FILTER (WHERE a.student_attribute IN ('FCLE','FCLW','FLCW')) AS civic_attribute_evidence
 FROM odsmgr.student_attribute a JOIN cohort c ON c.person_uid=a.person_uid
 CROSS JOIN settings s WHERE a.academic_period<=s.selected_term
 AND a.student_attribute IN ('FLM','NFLM','FCLE','FCLW','FLCW') GROUP BY a.person_uid
), audit_dates AS (
 SELECT p.person_uid,MAX(d.dap_create_date) AS audit_date
 FROM names p JOIN dwschema.dap_result_dtl d ON d.dap_stu_id=p.student_id
 JOIN dwschema.dap_req_block b ON b.requirement_id=d.dap_req_id
 WHERE d.dap_degree='BS' AND b.block_value='7610' GROUP BY p.person_uid
)
SELECT p.last_name AS "Last Name",p.first_name AS "First Name",
 m."STA 2023 Evidence",
 m."MAC 1105 Evidence",
 m."ENC 1101 Evidence",
 m."ENC 1102 Evidence",
 m."SPC 2608 Evidence",
 m.humanities_evidence AS "Humanities Course Evidence",
 m.language_course_evidence AS "Foreign Language Course Evidence",
 m.chemistry_evidence AS "CHM 1020 Evidence",
 m.microcomputer_evidence AS "CGS 1100C Historical Course Evidence",
 m.civic_course_evidence AS "Civic Literacy Course Evidence",
 CASE WHEN f.has_pass THEN 'Passed' WHEN COALESCE(f.scored_records,0)=0 THEN 'No Result'
 ELSE 'Review nonpassing indicator' END AS "FCLE Indicator Status",
 at.language_evidence AS "Foreign Language Attribute Evidence",
 at.civic_attribute_evidence AS "Civic Literacy Attribute Evidence",
 CAST(d.audit_date AS DATE) AS "Latest Available Nursing Audit Date"
FROM cohort c LEFT JOIN names p ON p.person_uid=c.person_uid
LEFT JOIN matrix m ON m.person_uid=c.person_uid
LEFT JOIN audit_dates d ON d.person_uid=c.person_uid
LEFT JOIN fcle f ON f.person_uid=c.person_uid
LEFT JOIN attributes at ON at.person_uid=c.person_uid
ORDER BY p.last_name,p.first_name,p.student_id
