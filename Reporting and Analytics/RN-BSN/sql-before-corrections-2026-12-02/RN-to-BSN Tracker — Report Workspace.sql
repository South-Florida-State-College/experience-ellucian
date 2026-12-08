WITH enrollment AS (
    SELECT *
    FROM {{#464-fcn-rn-to-bsn-enrollment-sept-30-2025-reconstructed-student-list}}
),
graduates AS (
    SELECT *
    FROM {{#463-fcn-rn-to-bsn-graduates-ay-2025-2026-student-demographics}}
),
enrollment_bands AS (
    SELECT *,
        CASE
            WHEN age_on_2025_09_30 IS NULL
                 OR age_on_2025_09_30 < 0 THEN 'Unknown'
            WHEN age_on_2025_09_30 <= 19 THEN '19 or younger'
            WHEN age_on_2025_09_30 <= 24 THEN '20–24'
            WHEN age_on_2025_09_30 <= 29 THEN '25–29'
            WHEN age_on_2025_09_30 <= 39 THEN '30–39'
            WHEN age_on_2025_09_30 <= 49 THEN '40–49'
            WHEN age_on_2025_09_30 <= 59 THEN '50–59'
            ELSE '60 or older'
        END AS age_band
    FROM enrollment
),
graduate_bands AS (
    SELECT *,
        CASE
            WHEN age_at_award IS NULL
                 OR age_at_award < 0 THEN 'Unknown'
            WHEN age_at_award <= 19 THEN '19 or younger'
            WHEN age_at_award <= 24 THEN '20–24'
            WHEN age_at_award <= 29 THEN '25–29'
            WHEN age_at_award <= 39 THEN '30–39'
            WHEN age_at_award <= 49 THEN '40–49'
            WHEN age_at_award <= 59 THEN '50–59'
            ELSE '60 or older'
        END AS age_band
    FROM graduates
),
metrics AS (
    SELECT
        'FCN' AS section,
        'September 30 total enrollment' AS metric,
        COUNT(*)::text AS value,
        'September 30, 2025 reconstruction; Registrar validation required' AS note
    FROM enrollment

    UNION ALL
    SELECT 'FCN', 'Graduates during academic year',
        COUNT(*)::text,
        'AY 2025–2026; formally awarded BSN'
    FROM graduates

    UNION ALL
    SELECT 'ACEN', 'On-Time Completion ELA', '70%',
        'Workbook baseline; confirm program target'

    UNION ALL
    SELECT 'ACEN', 'Actual annual aggregate on-time completion rate',
        NULL::text,
        'Pending validation: eligible cohort and completion timing undefined'

    UNION ALL
    SELECT 'ACEN', 'ELA Met?', NULL::text,
        'Pending validation: actual rate not validated'

    UNION ALL
    SELECT 'ACEN', 'Total graduates', COUNT(*)::text,
        'AY 2025–2026 formally awarded BSN; confirm ACEN population definition'
    FROM graduates

    UNION ALL
    SELECT 'FCN', '1-year retention: Still Enrolled', NULL::text,
        'Pending validation: cohort anniversary definition'

    UNION ALL
    SELECT 'FCN', '1-year retention: Graduated', NULL::text,
        'Pending validation: cohort anniversary definition'

    UNION ALL
    SELECT 'FCN', '1-year retention: Left Without Finishing', NULL::text,
        'Pending validation: cohort anniversary and stop-out definitions'
),
report_rows AS (
    SELECT section, metric, value, note
    FROM metrics

    UNION ALL
    SELECT 'FCN Enrollment',
        'Race: ' || COALESCE(NULLIF(TRIM(race), ''), 'Missing/Unknown'),
        COUNT(*)::text,
        'Source race values; multiple races retained; official category mapping pending'
    FROM enrollment
    GROUP BY COALESCE(NULLIF(TRIM(race), ''), 'Missing/Unknown')

    UNION ALL
    SELECT 'FCN Enrollment',
        'Ethnicity: ' || COALESCE(NULLIF(TRIM(ethnicity), ''), 'Missing/Unknown'),
        COUNT(*)::text,
        'Source ethnicity values shown separately; mutually exclusive FCN mapping pending'
    FROM enrollment
    GROUP BY COALESCE(NULLIF(TRIM(ethnicity), ''), 'Missing/Unknown')

    UNION ALL
    SELECT 'FCN Enrollment',
        'Gender: ' || COALESCE(NULLIF(TRIM(gender), ''), 'Missing/Unknown'),
        COUNT(*)::text,
        'September 30, 2025 population; current source demographics'
    FROM enrollment
    GROUP BY COALESCE(NULLIF(TRIM(gender), ''), 'Missing/Unknown')

    UNION ALL
    SELECT 'FCN Enrollment', 'Age: ' || age_band, COUNT(*)::text,
        'Age at September 30, 2025; survey age bands'
    FROM enrollment_bands
    GROUP BY age_band

    UNION ALL
    SELECT 'FCN Graduates',
        'Race: ' || COALESCE(NULLIF(TRIM(race), ''), 'Missing/Unknown'),
        COUNT(*)::text,
        'Source race values; official category mapping pending'
    FROM graduates
    GROUP BY COALESCE(NULLIF(TRIM(race), ''), 'Missing/Unknown')

    UNION ALL
    SELECT 'FCN Graduates',
        'Ethnicity: ' || COALESCE(NULLIF(TRIM(ethnicity), ''), 'Missing/Unknown'),
        COUNT(*)::text,
        'Source ethnicity values shown separately; mutually exclusive FCN mapping pending'
    FROM graduates
    GROUP BY COALESCE(NULLIF(TRIM(ethnicity), ''), 'Missing/Unknown')

    UNION ALL
    SELECT 'FCN Graduates',
        'Gender: ' || COALESCE(NULLIF(TRIM(gender), ''), 'Missing/Unknown'),
        COUNT(*)::text,
        'AY 2025–2026 formal BSN award population'
    FROM graduates
    GROUP BY COALESCE(NULLIF(TRIM(gender), ''), 'Missing/Unknown')

    UNION ALL
    SELECT 'FCN Graduates', 'Age: ' || age_band, COUNT(*)::text,
        'Age at degree award; survey age bands'
    FROM graduate_bands
    GROUP BY age_band
)
SELECT
    section AS "Section",
    metric AS "Item",
    value AS "Value",
    note AS "Source / Note"
FROM report_rows
ORDER BY section, metric;
