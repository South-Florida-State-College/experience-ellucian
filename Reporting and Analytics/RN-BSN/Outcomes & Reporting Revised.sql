-- Corrected 2026-12-02: IDs excluded from output; term default is date-derived where applicable.
-- Historical cohort is preserved; join evidence to the PROD active roster before integration.
-- Course evidence is not audited degree completion.
-- Outcomes & Reporting: recorded program entry and formally awarded BSN degrees.
-- Entry term is first observed 7610 term from 202010 onward, not certified admission.
-- First nursing term is first observed listed nursing course attempt; it is not an admission date.
-- Cohort scope ends at selected_term; award history below is all available formal awards.
-- Retention, on-time completion, employment and follow-up are excluded pending validated rules/sources.
WITH settings AS (SELECT COALESCE([[CAST({{academic_period}} AS TEXT),]] (SELECT MIN(stvterm_code)::TEXT FROM saturn.stvterm WHERE CURRENT_DATE BETWEEN stvterm_start_date::DATE AND stvterm_end_date::DATE AND RIGHT(stvterm_code,2) IN ('10','20','30') HAVING COUNT(*)=1)) AS selected_term),
cohort AS (
 SELECT a.person_uid,MIN(a.academic_period) AS entry_term
 FROM odsmgr.academic_study a CROSS JOIN settings s
 WHERE a.program='7610' AND a.academic_period>='202010'
 AND a.academic_period<=s.selected_term GROUP BY a.person_uid
), names AS (
 SELECT p.person_uid,MAX(p.id) AS student_id,MAX(p.last_name) AS last_name,
 MAX(p.first_name) AS first_name
 FROM (SELECT DISTINCT ON (person_uid) * FROM odsmgr.person_sensitive ORDER BY person_uid,id,last_name,first_name) p JOIN cohort c ON c.person_uid=p.person_uid
 GROUP BY p.person_uid
), nursing AS (
 SELECT sc.person_uid,MIN(sc.academic_period) AS first_nursing_term
 FROM odsmgr.student_course sc JOIN cohort c ON c.person_uid=sc.person_uid
 CROSS JOIN settings s WHERE sc.subject='NUR'
 AND sc.course_number IN ('3080','3065C','3169','3125','3145','3289',
 '4178','4827','4636C','4945C','4257','4115')
 AND sc.academic_period<=s.selected_term GROUP BY sc.person_uid
), ranked_awards AS (
 SELECT a.person_uid,CAST(a.outcome_graduation_date AS DATE) AS award_date,
 a.academic_year_graduation AS award_academic_year,
 ROW_NUMBER() OVER (PARTITION BY a.person_uid
 ORDER BY a.outcome_graduation_date NULLS LAST,a.academic_year_graduation NULLS LAST) AS rn
 FROM odsmgr.academic_outcome a JOIN cohort c ON c.person_uid=a.person_uid
 WHERE a.program='7610' AND a.degree='BS' AND a.status='AW'
)
SELECT p.last_name AS "Last Name",p.first_name AS "First Name",
 c.entry_term AS "First Observed RN-to-BSN Program Term",
 n.first_nursing_term AS "First Listed Nursing Course Term",
 CASE WHEN a.person_uid IS NOT NULL THEN 'Formal BSN award recorded'
 ELSE 'No formal BSN award in available records' END AS "Award Evidence",
 a.award_date AS "Degree Award Date",a.award_academic_year AS "Award Academic Year",
 COUNT(*) OVER () AS "Tracked Student Total",
 COUNT(a.person_uid) OVER () AS "Recorded BSN Award Total"
FROM cohort c LEFT JOIN names p ON p.person_uid=c.person_uid
LEFT JOIN nursing n ON n.person_uid=c.person_uid
LEFT JOIN ranked_awards a ON a.person_uid=c.person_uid AND a.rn=1
ORDER BY p.last_name,p.first_name,p.student_id
