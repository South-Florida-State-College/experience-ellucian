WITH settings AS (
 SELECT NULLIF(UPPER(TRIM(COALESCE([[CAST({{x_numbers}} AS TEXT),]] ''::TEXT))), '') AS x_numbers,
 NULLIF(UPPER(TRIM(COALESCE([[CAST({{first_name}} AS TEXT),]] ''::TEXT))), '') AS first_name,
 NULLIF(UPPER(TRIM(COALESCE([[CAST({{last_name}} AS TEXT),]] ''::TEXT))), '') AS last_name,
 NULLIF(UPPER(TRIM(COALESCE([[CAST({{program_term}} AS TEXT),]] ''::TEXT))), '') AS program_term,
 NULLIF(UPPER(TRIM(COALESCE([[CAST({{program_term_year}} AS TEXT),]] ''::TEXT))), '') AS program_term_year,
 NULLIF(UPPER(TRIM(COALESCE([[CAST({{nursing_course}} AS TEXT),]] ''::TEXT))), '') AS nursing_course,
 NULLIF(UPPER(TRIM(COALESCE([[CAST({{first_nursing_term}} AS TEXT),]] ''::TEXT))), '') AS first_nursing_term,
 NULLIF(UPPER(TRIM(COALESCE([[CAST({{award_academic_year}} AS TEXT),]] ''::TEXT))), '') AS award_academic_year
), program_history AS (
 SELECT a.person_uid,MIN(a.academic_period) AS first_program_term,
 MAX(a.academic_period) AS latest_program_term,
 STRING_AGG(DISTINCT a.academic_period::TEXT, ', ' ORDER BY a.academic_period::TEXT) AS program_terms
 FROM odsmgr.academic_study a
 WHERE a.program='7610' AND a.academic_period>='202010'
 GROUP BY a.person_uid
), names AS (
 SELECT p.person_uid,MAX(p.id) AS student_id,
 MAX(p.first_name) AS first_name,MAX(p.last_name) AS last_name
 FROM odsmgr.person_sensitive p
 JOIN program_history h ON h.person_uid=p.person_uid
 GROUP BY p.person_uid
), matches AS (
 SELECT n.person_uid
 FROM names n CROSS JOIN settings s
 WHERE (s.x_numbers IS NOT NULL OR s.first_name IS NOT NULL OR s.last_name IS NOT NULL OR s.program_term IS NOT NULL OR s.program_term_year IS NOT NULL OR s.nursing_course IS NOT NULL OR s.first_nursing_term IS NOT NULL OR s.award_academic_year IS NOT NULL)
 AND ((s.x_numbers IS NULL OR (EXISTS (SELECT 1 FROM regexp_split_to_table(s.x_numbers, ',') v(val) WHERE UPPER(TRIM(n.student_id))=TRIM(v.val))))
 AND (s.first_name IS NULL OR (POSITION(s.first_name IN UPPER(COALESCE(n.first_name,'')))>0))
 AND (s.last_name IS NULL OR (POSITION(s.last_name IN UPPER(COALESCE(n.last_name,'')))>0))
 AND (s.program_term IS NULL OR (EXISTS (SELECT 1 FROM odsmgr.academic_study a WHERE a.person_uid=n.person_uid AND a.program='7610' AND a.academic_period>='202010' AND a.academic_period IN (SELECT TRIM(val) FROM regexp_split_to_table(s.program_term, ',') v(val)))))
 AND (s.program_term_year IS NULL OR (EXISTS (SELECT 1 FROM odsmgr.academic_study a WHERE a.person_uid=n.person_uid AND a.program='7610' AND a.academic_period>='202010' AND LEFT(a.academic_period::TEXT,4)=s.program_term_year)))
 AND (s.nursing_course IS NULL OR (EXISTS (SELECT 1 FROM odsmgr.student_course sc WHERE sc.person_uid=n.person_uid AND sc.subject='NUR' AND sc.course_number IN ('3080','3065C','3169','3125','3145','3289','4178','4827','4636C','4945C','4257','4115') AND UPPER(sc.course_number) IN (SELECT REPLACE(REPLACE(TRIM(val),'NUR',''),' ','') FROM regexp_split_to_table(s.nursing_course, ',') v(val)))))
 AND (s.first_nursing_term IS NULL OR ((SELECT MIN(sc.academic_period) FROM odsmgr.student_course sc WHERE sc.person_uid=n.person_uid AND sc.subject='NUR' AND sc.course_number IN ('3080','3065C','3169','3125','3145','3289','4178','4827','4636C','4945C','4257','4115'))=s.first_nursing_term))
 AND (s.award_academic_year IS NULL OR (EXISTS (SELECT 1 FROM odsmgr.academic_outcome a WHERE a.person_uid=n.person_uid AND a.program='7610' AND a.degree='BS' AND a.status='AW' AND a.academic_year_graduation::TEXT=s.award_academic_year))))
), nursing AS (
 SELECT sc.person_uid,MIN(sc.academic_period) AS first_nursing_term,
 MAX(sc.academic_period) AS latest_nursing_term,
 COUNT(DISTINCT (sc.academic_period,sc.course_reference_number)) AS listed_course_attempts,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='3080') AS course_3080,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='3065C') AS course_3065c,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='3169') AS course_3169,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='3125') AS course_3125,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='3145') AS course_3145,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='3289') AS course_3289,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='4178') AS course_4178,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='4827') AS course_4827,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='4636C') AS course_4636c,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='4945C') AS course_4945c,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='4257') AS course_4257,
 STRING_AGG(DISTINCT CONCAT(sc.academic_period, ' | grade: ',COALESCE(sc.final_grade::TEXT,'not recorded'), ' | CRN: ',sc.course_reference_number, ' | withdrawn: ',COALESCE(sc.withdrawn_ind,'N'), ' | waitlist: ',COALESCE(sc.waitlist_ind,'N')), '; ') FILTER (WHERE sc.course_number='4115') AS course_4115
 FROM odsmgr.student_course sc JOIN matches m ON m.person_uid=sc.person_uid
 WHERE sc.subject='NUR' AND sc.course_number IN ('3080','3065C','3169','3125','3145','3289','4178','4827','4636C','4945C','4257','4115')
 GROUP BY sc.person_uid
), awards AS (
 SELECT a.person_uid,MIN(CAST(a.outcome_graduation_date AS DATE)) AS first_award_date,
 STRING_AGG(DISTINCT CONCAT('Term: ',a.academic_period_graduation, ' | AY: ',a.academic_year_graduation, ' | date: ',CAST(a.outcome_graduation_date AS DATE)), '; ') AS award_history
 FROM odsmgr.academic_outcome a JOIN matches m ON m.person_uid=a.person_uid
 WHERE a.program='7610' AND a.degree='BS' AND a.status='AW'
 GROUP BY a.person_uid
)
SELECT n.student_id AS "Student ID",n.last_name AS "Last Name",n.first_name AS "First Name",
 '7610' AS "RN-BSN Program Code",
 h.first_program_term AS "First Observed RN-BSN Program Term",
 h.latest_program_term AS "Latest Observed RN-BSN Program Term",
 h.program_terms AS "RN-BSN Program Terms Since 202010",
 nu.first_nursing_term AS "First Listed Nursing Course Term",
 nu.latest_nursing_term AS "Latest Listed Nursing Course Term",
 COALESCE(nu.listed_course_attempts,0) AS "Listed Nursing Course Attempts",
 CASE WHEN a.person_uid IS NOT NULL THEN 'Formal BSN award recorded'
 ELSE 'No formal BSN award in available records' END AS "Award Evidence",
 a.first_award_date AS "First BSN Award Date",a.award_history AS "BSN Award History",
 nu.course_3080 AS "NUR 3080 Attempts",
 nu.course_3065c AS "NUR 3065C Attempts",
 nu.course_3169 AS "NUR 3169 Attempts",
 nu.course_3125 AS "NUR 3125 Attempts",
 nu.course_3145 AS "NUR 3145 Attempts",
 nu.course_3289 AS "NUR 3289 Attempts",
 nu.course_4178 AS "NUR 4178 Attempts",
 nu.course_4827 AS "NUR 4827 Attempts",
 nu.course_4636c AS "NUR 4636C Attempts",
 nu.course_4945c AS "NUR 4945C Attempts",
 nu.course_4257 AS "NUR 4257 Attempts",
 nu.course_4115 AS "NUR 4115 Attempts",
 COUNT(*) OVER () AS "Matched Student Total"
FROM matches m JOIN names n ON n.person_uid=m.person_uid
JOIN program_history h ON h.person_uid=m.person_uid
LEFT JOIN nursing nu ON nu.person_uid=m.person_uid
LEFT JOIN awards a ON a.person_uid=m.person_uid
ORDER BY n.last_name,n.first_name,n.student_id;
