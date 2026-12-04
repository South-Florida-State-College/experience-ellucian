-- Demographics are currently available source values, not historical award-date snapshots.
-- FCN mutually exclusive race/ethnicity mapping remains pending; DOB is not displayed.
-- RN-to-BSN Graduates revision draft. Student results must be validated by authorized staff.
-- Entry Term is first observed program term within the tracker scope, not certified admission.
WITH cohort AS (
 SELECT person_uid, MIN(academic_period) AS entry_term
 FROM odsmgr.academic_study
 WHERE program = '7610' AND academic_period >= '202010'
 GROUP BY person_uid
), nursing AS (
 SELECT sc.person_uid, MIN(sc.academic_period) AS first_nursing_term
 FROM odsmgr.student_course sc JOIN cohort c ON c.person_uid = sc.person_uid
 WHERE sc.subject = 'NUR' AND sc.course_number IN
 ('3080','3065C','3169','3125','3145','3289','4178','4827','4636C','4945C','4257','4115')
 GROUP BY sc.person_uid
), awards AS (
 SELECT DISTINCT a.person_uid, a.outcome_graduation_date, a.academic_year_graduation
 FROM odsmgr.academic_outcome a JOIN cohort c ON c.person_uid = a.person_uid
 WHERE a.program = '7610' AND a.degree = 'BS' AND a.status = 'AW'
 [[AND a.academic_year_graduation = {{award_academic_year}}]]
), ranked_awards AS (
 SELECT a.*, ROW_NUMBER() OVER (PARTITION BY person_uid
 ORDER BY outcome_graduation_date NULLS LAST, academic_year_graduation NULLS LAST) AS rn
 FROM awards a
), names AS (
 SELECT person_uid, MAX(id) AS student_id, MAX(last_name) AS last_name,
 MAX(first_name) AS first_name,MAX(gender_desc) AS gender,
 MAX(primary_ethnicity_desc) AS ethnicity,MAX(birth_date) AS birth_date
 FROM odsmgr.person_sensitive WHERE person_uid IN (SELECT person_uid FROM cohort)
 GROUP BY person_uid
), races AS (
 SELECT r.person_uid,STRING_AGG(DISTINCT r.race_desc,'; ' ORDER BY r.race_desc) AS race
 FROM odsmgr.person_sensitive_race r JOIN cohort c ON c.person_uid=r.person_uid
 GROUP BY r.person_uid
), ages AS (
 SELECT a.person_uid,CASE WHEN p.birth_date IS NULL OR a.outcome_graduation_date IS NULL
 OR p.birth_date::DATE>a.outcome_graduation_date::DATE THEN NULL
 ELSE EXTRACT(YEAR FROM AGE(a.outcome_graduation_date::DATE,p.birth_date::DATE))::INTEGER
 END AS age_at_award
 FROM ranked_awards a LEFT JOIN names p ON p.person_uid=a.person_uid WHERE a.rn=1
)
SELECT p.student_id AS "Student ID", p.last_name AS "Last Name",
 p.first_name AS "First Name", c.entry_term AS "Entry Term",
 n.first_nursing_term AS "First Nursing Term",
 CAST(a.outcome_graduation_date AS DATE) AS "Degree Award Date",
 a.academic_year_graduation AS "Degree Award Academic Year",
 p.gender AS "Gender",r.race AS "Race Source",p.ethnicity AS "Ethnicity Source",
 ag.age_at_award AS "Age at Award",
 CASE WHEN ag.age_at_award IS NULL THEN 'Unknown'
 WHEN ag.age_at_award<=19 THEN '19 or younger'
 WHEN ag.age_at_award<=24 THEN '20–24'
 WHEN ag.age_at_award<=29 THEN '25–29'
 WHEN ag.age_at_award<=39 THEN '30–39'
 WHEN ag.age_at_award<=49 THEN '40–49'
 WHEN ag.age_at_award<=59 THEN '50–59' ELSE '60 or older' END AS "Age Band at Award",
 COUNT(*) OVER () AS "Filtered Graduate Total"
FROM ranked_awards a JOIN cohort c ON c.person_uid = a.person_uid
LEFT JOIN names p ON p.person_uid = a.person_uid
LEFT JOIN nursing n ON n.person_uid = a.person_uid
LEFT JOIN races r ON r.person_uid=a.person_uid
LEFT JOIN ages ag ON ag.person_uid=a.person_uid
WHERE a.rn = 1
ORDER BY p.last_name, p.first_name, p.student_id
