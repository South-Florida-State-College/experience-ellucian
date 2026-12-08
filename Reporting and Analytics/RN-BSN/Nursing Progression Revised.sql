-- Corrected 2026-12-02: IDs excluded from output; term default is date-derived where applicable.
-- Historical cohort is preserved; join evidence to the PROD active roster before integration.
-- Course evidence is not audited degree completion.
-- Nursing Progression revision draft. Authorized staff validate student results.
-- selected_term is the reporting cutoff; retain all listed-course attempts through that term.
-- These labels describe source flags, not official degree completion or course applicability.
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
 SELECT sc.person_uid,sc.course_number,sc.academic_period,
 sc.course_reference_number,sc.registration_sequence_number,
 CONCAT(sc.academic_period,' | ',CASE WHEN sc.transfer_course_ind='Y' THEN 'Transfer grade withheld' ELSE COALESCE(NULLIF(TRIM(sc.final_grade),''),'No final grade') END,' | ',
 CASE WHEN sc.withdrawn_ind='Y' THEN 'Withdrawn'
 WHEN sc.waitlist_ind='Y' THEN 'Waitlisted'
 WHEN sc.incomplete_grade_ind='Y' THEN 'Incomplete'
 WHEN sc.course_failed_ind='Y' THEN 'Failed'
 WHEN sc.course_passed_ind='Y' AND sc.in_progress_course_ind='Y' THEN 'Review conflicting source flags'
 WHEN sc.in_progress_course_ind='Y' THEN 'In Progress'
 WHEN sc.course_passed_ind='Y' THEN 'Passed'
 ELSE 'Review source status' END) AS attempt_text
 FROM odsmgr.student_course sc JOIN cohort c ON c.person_uid=sc.person_uid
 CROSS JOIN settings s WHERE sc.subject='NUR'
 AND sc.course_number IN ('3080','3065C','3169','3125','3145','3289','4178','4827','4636C','4945C','4257','4115')
 AND sc.academic_period<=s.selected_term
), matrix AS (
 SELECT person_uid,
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='3080') AS "NUR 3080",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='3065C') AS "NUR 3065C",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='3169') AS "NUR 3169",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='3125') AS "NUR 3125",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='3145') AS "NUR 3145",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='3289') AS "NUR 3289",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='4178') AS "NUR 4178",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='4827') AS "NUR 4827",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='4636C') AS "NUR 4636C",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='4945C') AS "NUR 4945C",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='4257') AS "NUR 4257",
 STRING_AGG(attempt_text, '; ' ORDER BY academic_period,course_reference_number,registration_sequence_number) FILTER (WHERE course_number='4115') AS "NUR 4115"
 FROM attempts GROUP BY person_uid
)
SELECT p.last_name AS "Last Name",p.first_name AS "First Name",
 m."NUR 3080",
 m."NUR 3065C",
 m."NUR 3169",
 m."NUR 3125",
 m."NUR 3145",
 m."NUR 3289",
 m."NUR 4178",
 m."NUR 4827",
 m."NUR 4636C",
 m."NUR 4945C",
 m."NUR 4257",
 m."NUR 4115"
FROM cohort c LEFT JOIN names p ON p.person_uid=c.person_uid
LEFT JOIN matrix m ON m.person_uid=c.person_uid
ORDER BY p.last_name,p.first_name,p.student_id