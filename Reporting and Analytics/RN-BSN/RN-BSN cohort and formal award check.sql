-- Corrected 2026-12-02: IDs excluded from output; term default is date-derived where applicable.
-- Historical cohort is preserved; join evidence to the PROD active roster before integration.
-- Course evidence is not audited degree completion.
WITH settings AS (
 SELECT COALESCE([[CAST({{first_nursing_term}} AS TEXT),]] '202510'::TEXT) AS first_term,
 COALESCE([[CAST({{graduation_cutoff_term}} AS TEXT),]] '202620'::TEXT) AS cutoff_term
), program_students AS (
 SELECT DISTINCT person_uid
 FROM odsmgr.academic_study
 CROSS JOIN settings s
 WHERE program='7610' AND academic_period <= s.cutoff_term
), first_nursing AS (
 SELECT sc.person_uid, MIN(sc.academic_period) AS first_nursing_term
 FROM odsmgr.student_course sc
 JOIN program_students p ON p.person_uid=sc.person_uid
 WHERE sc.subject='NUR'
 AND sc.course_number IN ('3080','3065C','3169','3125','3145','3289',
 '4178','4827','4636C','4945C','4257','4115')
 GROUP BY sc.person_uid
 HAVING MIN(sc.academic_period)=(SELECT first_term FROM settings)
), names AS (
 SELECT p.person_uid, MAX(p.id) AS student_id,
 MAX(p.last_name) AS last_name, MAX(p.first_name) AS first_name
 FROM (SELECT DISTINCT ON (person_uid) * FROM odsmgr.person_sensitive ORDER BY person_uid,id,last_name,first_name) p
 JOIN first_nursing c ON c.person_uid=p.person_uid
 GROUP BY p.person_uid
), awards AS (
 SELECT a.person_uid,
 (ARRAY_AGG(a.academic_period_graduation ORDER BY a.academic_period_graduation, a.outcome_graduation_date NULLS LAST))[1] AS graduation_term_by_cutoff,
 (ARRAY_AGG(CAST(a.outcome_graduation_date AS DATE) ORDER BY a.academic_period_graduation, a.outcome_graduation_date NULLS LAST))[1] AS graduation_date_by_cutoff
 FROM odsmgr.academic_outcome a
 JOIN first_nursing c ON c.person_uid=a.person_uid
 WHERE a.program='7610' AND a.degree='BS' AND a.status='AW'
 AND a.academic_period_graduation BETWEEN (SELECT first_term FROM settings)
 AND (SELECT cutoff_term FROM settings)
 GROUP BY a.person_uid
)
SELECT n.last_name AS "Last Name",
 n.first_name AS "First Name", c.first_nursing_term AS "First Nursing Term",
 (SELECT cutoff_term FROM settings) AS "Graduation Cutoff Term",
 CASE WHEN a.person_uid IS NOT NULL THEN 'Yes'
 ELSE 'No qualifying award found by cutoff' END AS "Graduated By Cutoff",
 a.graduation_term_by_cutoff AS "Graduation Term",
 a.graduation_date_by_cutoff AS "Graduation Date",
 COUNT(*) OVER () AS "Cohort Total",
 COUNT(a.person_uid) OVER () AS "Graduated By Cutoff Total"
FROM first_nursing c
LEFT JOIN names n ON n.person_uid=c.person_uid
LEFT JOIN awards a ON a.person_uid=c.person_uid
ORDER BY n.last_name, n.first_name, n.student_id;
