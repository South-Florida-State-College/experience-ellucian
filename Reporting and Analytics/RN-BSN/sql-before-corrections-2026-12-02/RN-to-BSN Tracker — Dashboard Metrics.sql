-- Report Workspace: aggregate source evidence; no student-identifying columns.
-- Nursing registrations are not a September 30 census reconstruction.
-- Award academic year uses Banner's source value; FCN year boundaries need confirmation.
-- Demographic FCN mapping, retention and on-time completion remain pending validation.
WITH settings AS (
 SELECT COALESCE([[CAST({{academic_period}} AS TEXT),]] '202710'::TEXT) AS selected_term,
 COALESCE([[CAST({{award_academic_year}} AS TEXT),]] '2026'::TEXT) AS award_academic_year
), cohort AS (
 SELECT DISTINCT a.person_uid FROM odsmgr.academic_study a CROSS JOIN settings s
 WHERE a.program='7610' AND a.academic_period>='202010'
 AND a.academic_period<=s.selected_term
), registered AS (
 SELECT DISTINCT sc.person_uid FROM odsmgr.student_course sc
 JOIN cohort c ON c.person_uid=sc.person_uid CROSS JOIN settings s
 WHERE sc.academic_period=s.selected_term AND sc.subject='NUR'
 AND sc.course_number IN ('3080','3065C','3169','3125','3145','3289',
 '4178','4827','4636C','4945C','4257','4115')
 AND sc.course_register_ind='Y' AND COALESCE(sc.withdrawn_ind,'N')<>'Y'
 AND COALESCE(sc.waitlist_ind,'N')<>'Y'
), awards AS (
 SELECT DISTINCT a.person_uid,a.academic_year_graduation::TEXT AS award_academic_year
 FROM odsmgr.academic_outcome a JOIN cohort c ON c.person_uid=a.person_uid
 WHERE a.program='7610' AND a.degree='BS' AND a.status='AW'
), totals AS (
 SELECT (SELECT COUNT(*) FROM cohort) AS tracked_total,
 (SELECT COUNT(*) FROM registered) AS registered_total,
 (SELECT COUNT(DISTINCT person_uid) FROM awards) AS awarded_total,
 (SELECT COUNT(DISTINCT a.person_uid) FROM awards a CROSS JOIN settings s
 WHERE a.award_academic_year=s.award_academic_year) AS selected_year_awarded_total
)
, metrics AS (
 SELECT 1 AS sort_order,'Tracked Students'::TEXT AS metric,tracked_total::TEXT AS value,
 'Program 7610 observed from term 202010 through selected term; historical and current'::TEXT AS notes FROM totals
 UNION ALL SELECT 2,'Listed Nursing Registration',registered_total::TEXT,
 'Selected term; registered in listed nursing courses; withdrawals and waitlists excluded. Not a validated active-status classification or FCN census.' FROM totals
 UNION ALL SELECT 3,'Degree Awarded - All Available Years',awarded_total::TEXT,
 'Unique tracked students with formal program 7610 BS awards; all available award years' FROM totals
 UNION ALL SELECT 4,'Degree Awarded - Selected Academic Year',selected_year_awarded_total::TEXT,
 'Unique tracked students formally awarded BSN in selected Banner award academic year' FROM totals
 UNION ALL SELECT 5,'Selected Academic Period',selected_term,'Controls cohort scope and nursing registration count' FROM settings
 UNION ALL SELECT 6,'Selected Award Academic Year',award_academic_year,'Banner award academic year; FCN boundaries require confirmation' FROM settings
 UNION ALL SELECT 7,'ACEN Completion ELA','70%','Workbook baseline target; program confirmation required; no actual rate inferred'
 UNION ALL SELECT 8,'Historical Scope Start','2020','Workbook scope begins with term 202010'
 UNION ALL SELECT 9,'Planned Tracking Start',COALESCE([[CAST({{planned_tracking_start}} AS TEXT),]] 'AY 2026–2027'::TEXT),'Editable planned collection start; reference only; does not change report populations or counts'
 UNION ALL SELECT 10,'FCN Demographics','Race / Ethnicity / Gender / Age','Demographic sections retained in Report Workspace; mutually exclusive FCN mapping pending'
)
SELECT metric AS "Metric",value AS "Value",notes AS "Notes"
FROM metrics ORDER BY sort_order
