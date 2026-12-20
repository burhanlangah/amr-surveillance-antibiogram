-- ============================================================================
-- AMR Surveillance System - Phase 7: SQL Queries (GR-24)
-- Group Members: Fatima Anwaar (BCSF25M049), Burhan Langah (BCSF25M050)
-- Repository: https://github.com/burhanlangah/amr-surveillance-antibiogram
-- Database Target: PostgreSQL
-- Note: 15 core queries (Views, Indexes, and Window Functions excluded).
-- ============================================================================


-- ============================================================================
-- 1. MULTI-TABLE JOIN QUERIES (5 Queries — Includes LEFT JOINs)
-- ============================================================================

-- Q1. Susceptibility Test Report with Optional Strain Name (LEFT JOIN)
SELECT
    st.test_id,
    s.sample_code,
    bs.species_name,
    COALESCE(str.strain_code, 'Untyped') AS strain_code,
    a.antibiotic_name,
    st.result,
    st.test_date
FROM SUSCEPTIBILITY_TEST st
INNER JOIN SAMPLE s ON st.sample_id = s.sample_id
INNER JOIN BACTERIAL_SPECIES bs ON st.species_id = bs.species_id
LEFT JOIN STRAIN str ON st.strain_id = str.strain_id
INNER JOIN ANTIBIOTIC a ON st.antibiotic_id = a.antibiotic_id
ORDER BY st.test_date DESC;


-- Q2. Facilities with Zero Recorded Susceptibility Tests (LEFT JOIN)
SELECT
    f.facility_id,
    f.facility_name,
    d.district_name
FROM FACILITY f
INNER JOIN DISTRICT d ON f.district_id = d.district_id
LEFT JOIN SUSCEPTIBILITY_TEST st ON f.facility_id = st.lab_facility_id
WHERE st.test_id IS NULL
ORDER BY f.facility_name;


-- Q3. Flagged and Reviewed Prescriptions with Lab Details
SELECT
    rx.prescription_id,
    s.sample_code,
    a.antibiotic_name,
    f.facility_name,
    u.username AS prescribed_by,
    rx.status,
    rx.prescription_date
FROM PRESCRIPTION rx
INNER JOIN SAMPLE s ON rx.sample_id = s.sample_id
INNER JOIN ANTIBIOTIC a ON rx.antibiotic_id = a.antibiotic_id
INNER JOIN FACILITY f ON rx.facility_id = f.facility_id
INNER JOIN APP_USER u ON rx.prescribed_by = u.user_id
WHERE rx.status IN ('Flagged', 'Reviewed')
ORDER BY rx.prescription_date DESC;


-- Q4. Outbreak Alerts with Their Linked Resistant Samples
SELECT
    oa.alert_id,
    d.district_name,
    bs.species_name,
    a.antibiotic_name,
    oa.status,
    s.sample_code,
    st.test_date
FROM OUTBREAK_ALERT oa
INNER JOIN DISTRICT d ON oa.district_id = d.district_id
INNER JOIN BACTERIAL_SPECIES bs ON oa.species_id = bs.species_id
INNER JOIN ANTIBIOTIC a ON oa.antibiotic_id = a.antibiotic_id
INNER JOIN ALERT_CASE ac ON oa.alert_id = ac.alert_id
INNER JOIN SUSCEPTIBILITY_TEST st ON ac.test_id = st.test_id
INNER JOIN SAMPLE s ON st.sample_id = s.sample_id
ORDER BY oa.alert_id, st.test_date;


-- Q5. All Users and Their Facility (Keeps Central Admins with NULL Facility)
SELECT
    u.user_id,
    u.username,
    u.role,
    COALESCE(f.facility_name, 'Central / All Facilities') AS facility_name
FROM APP_USER u
LEFT JOIN FACILITY f ON u.facility_id = f.facility_id
ORDER BY u.role, u.username;


-- ============================================================================
-- 2. GROUP BY AND HAVING QUERIES (3 Queries)
-- ============================================================================

-- Q6. BR-10 Outbreak Candidates (5+ Distinct Samples, 2+ Facilities)
SELECT
    d.district_name,
    bs.species_name,
    a.antibiotic_name,
    COUNT(DISTINCT st.sample_id) AS resistant_samples,
    COUNT(DISTINCT st.lab_facility_id) AS facilities_count
FROM SUSCEPTIBILITY_TEST st
INNER JOIN FACILITY f ON st.lab_facility_id = f.facility_id
INNER JOIN DISTRICT d ON f.district_id = d.district_id
INNER JOIN BACTERIAL_SPECIES bs ON st.species_id = bs.species_id
INNER JOIN ANTIBIOTIC a ON st.antibiotic_id = a.antibiotic_id
WHERE st.result = 'R'
GROUP BY d.district_name, bs.species_name, a.antibiotic_name
HAVING COUNT(DISTINCT st.sample_id) >= 5
   AND COUNT(DISTINCT st.lab_facility_id) >= 2
ORDER BY resistant_samples DESC;


-- Q7. Antibiotics Tested at Least 20 Times with High Resistance (> 10%)
SELECT
    a.antibiotic_name,
    COUNT(*) AS total_tests,
    COUNT(*) FILTER (WHERE st.result = 'R') AS resistant_tests
FROM SUSCEPTIBILITY_TEST st
INNER JOIN ANTIBIOTIC a ON st.antibiotic_id = a.antibiotic_id
GROUP BY a.antibiotic_name
HAVING COUNT(*) >= 20
   AND COUNT(*) FILTER (WHERE st.result = 'R') > (0.10 * COUNT(*))
ORDER BY resistant_tests DESC;


-- Q8. High-Volume Testing Facilities (More Than 15 Tests)
SELECT
    f.facility_name,
    f.facility_type,
    COUNT(st.test_id) AS total_tests
FROM FACILITY f
INNER JOIN SUSCEPTIBILITY_TEST st ON f.facility_id = st.lab_facility_id
GROUP BY f.facility_id, f.facility_name, f.facility_type
HAVING COUNT(st.test_id) > 15
ORDER BY total_tests DESC;


-- ============================================================================
-- 3. SUBQUERY QUERIES (3 Queries — Includes Correlated Subquery)
-- ============================================================================

-- Q9. Correlated Subquery: Lab Staff Who Have Never Performed a Test
SELECT
    u.user_id,
    u.username,
    u.role
FROM APP_USER u
WHERE u.role = 'Lab_Personnel'
  AND NOT EXISTS (
      SELECT 1
      FROM SUSCEPTIBILITY_TEST st
      WHERE st.tested_by = u.user_id
  )
ORDER BY u.username;


-- Q10. Samples That Have at Least One Resistant Test
SELECT
    s.sample_id,
    s.sample_code,
    s.sample_type,
    s.collection_date
FROM SAMPLE s
WHERE s.sample_id IN (
    SELECT st.sample_id
    FROM SUSCEPTIBILITY_TEST st
    WHERE st.result = 'R'
)
ORDER BY s.collection_date DESC;


-- Q11. Facilities Running More Tests Than the Average Facility
SELECT
    f.facility_name,
    COUNT(st.test_id) AS total_tests
FROM FACILITY f
INNER JOIN SUSCEPTIBILITY_TEST st ON f.facility_id = st.lab_facility_id
GROUP BY f.facility_id, f.facility_name
HAVING COUNT(st.test_id) > (
    SELECT AVG(test_count)
    FROM (
        SELECT COUNT(*) AS test_count
        FROM SUSCEPTIBILITY_TEST
        GROUP BY lab_facility_id
    ) sub
)
ORDER BY total_tests DESC;


-- ============================================================================
-- 4. CTE QUERIES (2 Queries — 1 Standard CTE + 1 Recursive CTE)
-- ============================================================================

-- Q12. Recursive CTE: Bacterial Strain Mutation Lineage Tree
WITH RECURSIVE strain_tree AS (
    -- Anchor: starting (root) strains with no parent
    SELECT
        strain_id,
        strain_code,
        parent_strain_id,
        0 AS level,
        strain_code::TEXT AS path
    FROM STRAIN
    WHERE parent_strain_id IS NULL

    UNION ALL

    -- Recursive step: child strains linked to their parent
    SELECT
        c.strain_id,
        c.strain_code,
        c.parent_strain_id,
        st.level + 1,
        st.path || ' -> ' || c.strain_code
    FROM STRAIN c
    INNER JOIN strain_tree st ON c.parent_strain_id = st.strain_id
)
SELECT level, strain_code, path
FROM strain_tree
ORDER BY path;


-- Q13. Simple CTE: Antibiotics and Their Resistance Percentage
WITH antibiotic_totals AS (
    SELECT
        a.antibiotic_name,
        COUNT(*) AS total_tests,
        COUNT(*) FILTER (WHERE st.result = 'R') AS resistant_tests
    FROM SUSCEPTIBILITY_TEST st
    INNER JOIN ANTIBIOTIC a ON st.antibiotic_id = a.antibiotic_id
    GROUP BY a.antibiotic_name
)
SELECT
    antibiotic_name,
    total_tests,
    resistant_tests,
    ROUND(100.0 * resistant_tests / total_tests, 2) AS resistance_pct
FROM antibiotic_totals
ORDER BY resistance_pct DESC;


-- ============================================================================
-- 5. SET OPERATION QUERIES (2 Queries)
-- ============================================================================

-- Q14. UNION: Antibiotics That Were Either Tested in a Lab OR Prescribed
SELECT a.antibiotic_name, 'Tested' AS source
FROM ANTIBIOTIC a
INNER JOIN SUSCEPTIBILITY_TEST st ON a.antibiotic_id = st.antibiotic_id

UNION

SELECT a.antibiotic_name, 'Prescribed' AS source
FROM ANTIBIOTIC a
INNER JOIN PRESCRIPTION rx ON a.antibiotic_id = rx.antibiotic_id
ORDER BY antibiotic_name, source;


-- Q15. EXCEPT: Antibiotics Tested in Labs but Never Prescribed
SELECT a.antibiotic_name
FROM ANTIBIOTIC a
INNER JOIN SUSCEPTIBILITY_TEST st ON a.antibiotic_id = st.antibiotic_id

EXCEPT

SELECT a.antibiotic_name
FROM ANTIBIOTIC a
INNER JOIN PRESCRIPTION rx ON a.antibiotic_id = rx.antibiotic_id
ORDER BY antibiotic_name;
