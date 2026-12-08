-- Student Master revision draft: validate student results locally with authorized staff.
-- Selected term controls nursing registration evidence and latest program record.
-- Reporting date controls age only; demographics are the currently available source values.
-- Entry Term is first observed 7610 term from 202010 onward, not certified admission.
WITH settings AS (
 SELECT COALESCE([[CAST({{academic_period}} AS TEXT),]] '202710'::TEXT) AS selected_term,
 COALESCE([[CAST({{reporting_date}} AS DATE),]] DATE '2026-09-30') AS age_date
), cohort AS (
 SELECT a.person_uid, MIN(a.academic_period) AS entry_term
 FROM odsmgr.academic_study a CROSS JOIN settings s
 WHERE a.program='7610' AND a.academic_period>='202010'
 AND a.academic_period<=s.selected_term GROUP BY a.person_uid
), latest_program AS (
 SELECT a.*, ROW_NUMBER() OVER (PARTITION BY a.person_uid
 ORDER BY a.academic_period DESC, a.curriculum_priority_number,
 a.program_number) AS rn
 FROM odsmgr.academic_study a JOIN cohort c ON c.person_uid=a.person_uid
 CROSS JOIN settings s WHERE a.program='7610' AND a.academic_period<=s.selected_term
), nursing AS (
 SELECT sc.person_uid, MIN(sc.academic_period) AS first_nursing_term,
 COUNT(DISTINCT sc.course_reference_number) FILTER (
 WHERE sc.academic_period=s.selected_term AND sc.course_register_ind='Y'
 AND COALESCE(sc.withdrawn_ind,'N')<>'Y'
 AND COALESCE(sc.waitlist_ind,'N')<>'Y') AS selected_term_courses
 FROM odsmgr.student_course sc JOIN cohort c ON c.person_uid=sc.person_uid
 CROSS JOIN settings s WHERE sc.subject='NUR'
 AND sc.course_number IN ('3080','3065C','3169','3125','3145','3289',
 '4178','4827','4636C','4945C','4257','4115')
 AND sc.academic_period<=s.selected_term GROUP BY sc.person_uid
), awards AS (
 SELECT a.person_uid, MIN(a.outcome_graduation_date) AS award_date
 FROM odsmgr.academic_outcome a JOIN cohort c ON c.person_uid=a.person_uid
 WHERE a.program='7610' AND a.degree='BS' AND a.status='AW'
 GROUP BY a.person_uid
), demographics AS (
 SELECT p.person_uid, MAX(p.id) AS student_id, MAX(p.last_name) AS last_name,
 MAX(p.first_name) AS first_name, MAX(p.birth_date) AS birth_date,
 MAX(p.gender_desc) AS gender, MAX(p.primary_ethnicity_desc) AS ethnicity
 FROM odsmgr.person_sensitive p JOIN cohort c ON c.person_uid=p.person_uid
 GROUP BY p.person_uid
), races AS (
 SELECT r.person_uid, STRING_AGG(DISTINCT r.race_desc,'; ' ORDER BY r.race_desc) AS race
 FROM odsmgr.person_sensitive_race r JOIN cohort c ON c.person_uid=r.person_uid
 GROUP BY r.person_uid
), ages AS (
 SELECT p.*, CASE WHEN p.birth_date IS NULL OR p.birth_date::date>s.age_date
 THEN NULL ELSE EXTRACT(YEAR FROM AGE(s.age_date,p.birth_date::date))::integer END AS reporting_age
 FROM demographics p CROSS JOIN settings s
)
SELECT p.student_id AS "Student ID",p.last_name AS "Last Name",
 p.first_name AS "First Name",c.entry_term AS "Entry Term",
 n.first_nursing_term AS "First Nursing Term",
 l.academic_period AS "Last RN-to-BSN Program Term",
 l.student_status_desc AS "Banner Student Status",
 COALESCE(n.selected_term_courses,0) AS "Listed Nursing Courses Registered in Selected Term",
 CASE WHEN a.award_date IS NOT NULL THEN 'Formal BSN award recorded'
 WHEN COALESCE(n.selected_term_courses,0)>0 THEN 'Listed nursing registration recorded'
 ELSE 'No qualifying listed nursing registration in selected term' END AS "Program Evidence",
 CAST(l.enrollment_status_date AS DATE) AS "Banner Enrollment Status Date",
 p.gender AS "Gender",r.race AS "Race Source",p.ethnicity AS "Ethnicity Source",
 CASE WHEN p.reporting_age IS NULL THEN 'Unknown'
 WHEN p.reporting_age<=19 THEN '19 or younger'
 WHEN p.reporting_age<=24 THEN '20-24' WHEN p.reporting_age<=29 THEN '25-29'
 WHEN p.reporting_age<=39 THEN '30-39' WHEN p.reporting_age<=49 THEN '40-49'
 WHEN p.reporting_age<=59 THEN '50-59' ELSE '60 or older' END AS "Reporting Age Band",
 CAST(a.award_date AS DATE) AS "Degree Award Date"
FROM cohort c LEFT JOIN ages p ON p.person_uid=c.person_uid
LEFT JOIN latest_program l ON l.person_uid=c.person_uid AND l.rn=1
LEFT JOIN nursing n ON n.person_uid=c.person_uid
LEFT JOIN awards a ON a.person_uid=c.person_uid
LEFT JOIN races r ON r.person_uid=c.person_uid
ORDER BY p.last_name,p.first_name,p.student_id
