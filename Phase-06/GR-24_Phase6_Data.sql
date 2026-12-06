-- ============================================================================
-- AMR Surveillance System - Phase 6: Realistic Sample Data (PostgreSQL)
-- Group: GR-24 | Members: Fatima Anwaar (BCSF25M049), Burhan Langah (BCSF25M050)
-- Row Counts:
--   - Core lookup & transactional tables (FACILITY, APP_USER, STRAIN, SAMPLE, PRESCRIPTION): 30-120 rows
--   - Largest table (SUSCEPTIBILITY_TEST): 600 rows
-- ============================================================================

BEGIN;

-- 1. COUNTRY (5 rows)
INSERT INTO country (country_name) VALUES
    ('Pakistan'),
    ('United Arab Emirates'),
    ('Saudi Arabia'),
    ('United Kingdom'),
    ('Malaysia');

-- 2. PROVINCE (10 rows)
INSERT INTO province (province_name, country_id) VALUES
    ('Punjab', 1),
    ('Sindh', 1),
    ('Khyber Pakhtunkhwa', 1),
    ('Balochistan', 1),
    ('Islamabad Capital Territory', 1),
    ('Dubai', 2),
    ('Abu Dhabi', 2),
    ('Riyadh Region', 3),
    ('Greater London', 4),
    ('Selangor', 5);

-- 3. DISTRICT (15 rows)
INSERT INTO district (district_name, province_id) VALUES
    ('Lahore', 1),
    ('Rawalpindi', 1),
    ('Faisalabad', 1),
    ('Multan', 1),
    ('Karachi Central', 2),
    ('Hyderabad', 2),
    ('Peshawar', 3),
    ('Abbottabad', 3),
    ('Quetta', 4),
    ('Islamabad', 5),
    ('Deira', 6),
    ('Al Ain', 7),
    ('Riyadh City', 8),
    ('Westminster', 9),
    ('Petaling', 10);

-- 4. FACILITY (35 rows across districts)
INSERT INTO facility (facility_name, facility_type, district_id)
SELECT
    CASE (gs % 4)
        WHEN 0 THEN 'City General Hospital #' || gs
        WHEN 1 THEN 'Regional Diagnostic Lab #' || gs
        WHEN 2 THEN 'Community Health Clinic #' || gs
        ELSE 'National Reference Lab #' || gs
    END,
    CASE (gs % 4)
        WHEN 0 THEN 'Hospital'
        WHEN 1 THEN 'Diagnostic_Lab'
        WHEN 2 THEN 'Clinic'
        ELSE 'Reference_Lab'
    END,
    ((gs - 1) % 15) + 1
FROM generate_series(1, 35) AS gs;

-- 5. APP_USER (40 rows: Lab_Personnel, Facility_Admin, and Surveillance_Admin with NULL facility_id)
INSERT INTO app_user (username, role, facility_id)
SELECT
    CASE
        WHEN gs <= 24 THEN 'lab_tech_' || LPAD(gs::text, 2, '0')
        WHEN gs <= 35 THEN 'fac_admin_' || LPAD(gs::text, 2, '0')
        ELSE 'surv_admin_' || LPAD(gs::text, 2, '0')
    END,
    CASE
        WHEN gs <= 24 THEN 'Lab_Personnel'
        WHEN gs <= 35 THEN 'Facility_Admin'
        ELSE 'Surveillance_Admin'
    END,
    CASE
        WHEN gs <= 35 THEN ((gs - 1) % 35) + 1
        ELSE NULL
    END
FROM generate_series(1, 40) AS gs;

-- 6. BACTERIAL_SPECIES (12 rows)
INSERT INTO bacterial_species (species_name) VALUES
    ('Escherichia coli'),
    ('Klebsiella pneumoniae'),
    ('Staphylococcus aureus'),
    ('Pseudomonas aeruginosa'),
    ('Acinetobacter baumannii'),
    ('Salmonella enterica'),
    ('Streptococcus pneumoniae'),
    ('Enterococcus faecium'),
    ('Mycobacterium tuberculosis'),
    ('Neisseria gonorrhoeae'),
    ('Shigella flexneri'),
    ('Vibrio cholerae');

-- 7. STRAIN (36 rows: first 12 root strains with NULL parent_strain_id, next 24 child lineages)
INSERT INTO strain (strain_code, registered_at, species_id, parent_strain_id, facility_id)
SELECT
    'STR-ROOT-' || LPAD(gs::text, 3, '0'),
    DATE '2025-01-10' + (gs * 5),
    gs,
    NULL,
    ((gs - 1) % 35) + 1
FROM generate_series(1, 12) AS gs;

INSERT INTO strain (strain_code, registered_at, species_id, parent_strain_id, facility_id)
SELECT
    'STR-SUB-' || LPAD(gs::text, 3, '0'),
    DATE '2025-06-01' + (gs * 4),
    ((gs - 1) % 12) + 1,
    ((gs - 1) % 12) + 1,
    ((gs + 3) % 35) + 1
FROM generate_series(13, 36) AS gs;

-- 8. ANTIBIOTIC (15 rows)
INSERT INTO antibiotic (antibiotic_name) VALUES
    ('Amoxicillin'),
    ('Ciprofloxacin'),
    ('Ceftriaxone'),
    ('Meropenem'),
    ('Vancomycin'),
    ('Azithromycin'),
    ('Gentamicin'),
    ('Piperacillin-Tazobactam'),
    ('Levofloxacin'),
    ('Doxycycline'),
    ('Colistin'),
    ('Linezolid'),
    ('Cefepime'),
    ('Amikacin'),
    ('Trimethoprim-Sulfamethoxazole');

-- 9. SAMPLE (120 rows)
INSERT INTO sample (sample_code, sample_type, collection_date, facility_id)
SELECT
    'SMP-2026-' || LPAD(gs::text, 5, '0'),
    CASE (gs % 5)
        WHEN 0 THEN 'Blood'
        WHEN 1 THEN 'Urine'
        WHEN 2 THEN 'Sputum'
        WHEN 3 THEN 'Wound Swab'
        ELSE 'Cerebrospinal Fluid'
    END,
    DATE '2026-08-01' + (gs % 90),
    ((gs - 1) % 35) + 1
FROM generate_series(1, 120) AS gs;

-- 10. SUSCEPTIBILITY_TEST (600 rows: 120 samples x 5 distinct antibiotics each)
-- Guarantees UNIQUE (sample_id, antibiotic_id), matching species_id for strain_id,
-- and test_date >= collection_date (and <= CURRENT_DATE).
INSERT INTO susceptibility_test (
    sample_id,
    species_id,
    strain_id,
    antibiotic_id,
    lab_facility_id,
    tested_by,
    test_date,
    result
)
SELECT
    s.sample_id,
    ((s.sample_id - 1) % 12) + 1 AS species_id,
    CASE
        WHEN (s.sample_id + sub.slot) % 3 = 0 THEN NULL
        ELSE (((s.sample_id - 1) % 12) + 1) + (12 * ((s.sample_id + sub.slot) % 3))
    END AS strain_id,
    (((s.sample_id * 3) + sub.slot - 1) % 15) + 1 AS antibiotic_id,
    s.facility_id AS lab_facility_id,
    ((s.sample_id + sub.slot) % 24) + 1 AS tested_by,
    s.collection_date + (sub.slot % 4) AS test_date,
    CASE
        -- Create a dense cluster of Resistant ('R') results for species 1 & antibiotic 2 in district 1
        WHEN s.facility_id IN (1, 16, 31)
             AND (((s.sample_id - 1) % 12) + 1) = 1
             AND ((((s.sample_id * 3) + sub.slot - 1) % 15) + 1) = 2 THEN 'R'
        WHEN (s.sample_id + sub.slot) % 5 = 0 THEN 'R'
        WHEN (s.sample_id + sub.slot) % 5 = 1 THEN 'I'
        ELSE 'S'
    END AS result
FROM sample s
CROSS JOIN generate_series(1, 5) AS sub(slot);

-- 11. PRESCRIPTION (50 rows: mix of Normal, Flagged, and Reviewed prescriptions)
INSERT INTO prescription (
    sample_id,
    antibiotic_id,
    facility_id,
    prescribed_by,
    prescription_date,
    status,
    review_notes,
    reviewed_by
)
SELECT
    st.sample_id,
    st.antibiotic_id,
    s.facility_id,
    ((st.test_id % 11) + 25) AS prescribed_by,
    st.test_date + 1,
    CASE
        WHEN st.result = 'R' AND (st.test_id % 2 = 0) THEN 'Reviewed'
        WHEN st.result = 'R' THEN 'Flagged'
        ELSE 'Normal'
    END AS status,
    CASE
        WHEN st.result = 'R' AND (st.test_id % 2 = 0)
            THEN 'Clinical override documented: patient allergic to alternative beta-lactams; combination therapy initiated.'
        ELSE NULL
    END AS review_notes,
    CASE
        WHEN st.result = 'R' AND (st.test_id % 2 = 0)
            THEN ((st.test_id % 11) + 25)
        ELSE NULL
    END AS reviewed_by
FROM susceptibility_test st
JOIN sample s ON s.sample_id = st.sample_id
WHERE st.test_id <= 50;

-- 12. OUTBREAK_ALERT (6 rows)
INSERT INTO outbreak_alert (
    species_id,
    antibiotic_id,
    district_id,
    period_start,
    period_end,
    generated_at,
    status
) VALUES
    (1, 2, 1, DATE '2026-08-01', DATE '2026-08-30', TIMESTAMP '2026-08-30 14:20:00', 'Open'),
    (2, 3, 2, DATE '2026-08-05', DATE '2026-09-03', TIMESTAMP '2026-09-03 09:45:00', 'Open'),
    (3, 5, 5, DATE '2026-08-10', DATE '2026-09-08', TIMESTAMP '2026-09-08 16:10:00', 'Resolved'),
    (4, 4, 7, DATE '2026-08-15', DATE '2026-09-13', TIMESTAMP '2026-09-13 11:05:00', 'Open'),
    (5, 11, 10, DATE '2026-09-01', DATE '2026-09-30', TIMESTAMP '2026-09-30 18:30:00', 'Open'),
    (6, 6, 3, DATE '2026-09-05', DATE '2026-10-04', TIMESTAMP '2026-10-04 10:15:00', 'Dismissed');

-- 13. ALERT_CASE (Linking resistant susceptibility tests to outbreak alerts)
INSERT INTO alert_case (alert_id, test_id)
SELECT 1, test_id
FROM susceptibility_test
WHERE result = 'R'
LIMIT 8;

INSERT INTO alert_case (alert_id, test_id)
SELECT 2, test_id
FROM susceptibility_test
WHERE result = 'R'
OFFSET 8 LIMIT 6;

INSERT INTO alert_case (alert_id, test_id)
SELECT 3, test_id
FROM susceptibility_test
WHERE result = 'R'
OFFSET 14 LIMIT 5;

COMMIT;

-- Verification query showing row counts across all 13 tables
SELECT 'country' AS table_name, COUNT(*) AS row_count FROM country
UNION ALL SELECT 'province', COUNT(*) FROM province
UNION ALL SELECT 'district', COUNT(*) FROM district
UNION ALL SELECT 'facility', COUNT(*) FROM facility
UNION ALL SELECT 'app_user', COUNT(*) FROM app_user
UNION ALL SELECT 'bacterial_species', COUNT(*) FROM bacterial_species
UNION ALL SELECT 'strain', COUNT(*) FROM strain
UNION ALL SELECT 'antibiotic', COUNT(*) FROM antibiotic
UNION ALL SELECT 'sample', COUNT(*) FROM sample
UNION ALL SELECT 'susceptibility_test', COUNT(*) FROM susceptibility_test
UNION ALL SELECT 'prescription', COUNT(*) FROM prescription
UNION ALL SELECT 'outbreak_alert', COUNT(*) FROM outbreak_alert
UNION ALL SELECT 'alert_case', COUNT(*) FROM alert_case
ORDER BY row_count DESC;
