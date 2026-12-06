-- ============================================================================
-- AMR Surveillance System - Phase 6: Physical Database DDL (PostgreSQL)
-- Group: GR-24 | Members: Fatima Anwaar (BCSF25M049), Burhan Langah (BCSF25M050)
-- Repository: https://github.com/burhanlangah/amr-surveillance-antibiogram
-- ============================================================================

-- Clean drop in reverse dependency order so script runs cleanly on re-execution
DROP TABLE IF EXISTS alert_case CASCADE;
DROP TABLE IF EXISTS outbreak_alert CASCADE;
DROP TABLE IF EXISTS prescription CASCADE;
DROP TABLE IF EXISTS susceptibility_test CASCADE;
DROP TABLE IF EXISTS sample CASCADE;
DROP TABLE IF EXISTS strain CASCADE;
DROP TABLE IF EXISTS antibiotic CASCADE;
DROP TABLE IF EXISTS bacterial_species CASCADE;
DROP TABLE IF EXISTS app_user CASCADE;
DROP TABLE IF EXISTS facility CASCADE;
DROP TABLE IF EXISTS district CASCADE;
DROP TABLE IF EXISTS province CASCADE;
DROP TABLE IF EXISTS country CASCADE;

-- 1. COUNTRY
CREATE TABLE country (
    country_id   SERIAL       PRIMARY KEY,
    country_name VARCHAR(100) NOT NULL UNIQUE
);

-- 2. PROVINCE
CREATE TABLE province (
    province_id   SERIAL       PRIMARY KEY,
    province_name VARCHAR(100) NOT NULL,
    country_id    INT          NOT NULL,
    CONSTRAINT fk_province_country
        FOREIGN KEY (country_id) REFERENCES country(country_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_province_country_name
        UNIQUE (country_id, province_name)
);

-- 3. DISTRICT
CREATE TABLE district (
    district_id   SERIAL       PRIMARY KEY,
    district_name VARCHAR(100) NOT NULL,
    province_id   INT          NOT NULL,
    CONSTRAINT fk_district_province
        FOREIGN KEY (province_id) REFERENCES province(province_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_district_province_name
        UNIQUE (province_id, district_name)
);

-- 4. FACILITY
CREATE TABLE facility (
    facility_id   SERIAL       PRIMARY KEY,
    facility_name VARCHAR(150) NOT NULL,
    facility_type VARCHAR(30)  NOT NULL,
    district_id   INT          NOT NULL,
    CONSTRAINT chk_facility_type
        CHECK (facility_type IN ('Hospital', 'Clinic', 'Diagnostic_Lab', 'Reference_Lab')),
    CONSTRAINT fk_facility_district
        FOREIGN KEY (district_id) REFERENCES district(district_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 5. APP_USER
CREATE TABLE app_user (
    user_id     SERIAL      PRIMARY KEY,
    username    VARCHAR(50) NOT NULL UNIQUE,
    role        VARCHAR(30) NOT NULL,
    facility_id INT         NULL,
    CONSTRAINT chk_app_user_role
        CHECK (role IN ('Lab_Personnel', 'Facility_Admin', 'Surveillance_Admin')),
    CONSTRAINT fk_app_user_facility
        FOREIGN KEY (facility_id) REFERENCES facility(facility_id)
        ON UPDATE CASCADE ON DELETE SET NULL
);

-- 6. BACTERIAL_SPECIES
CREATE TABLE bacterial_species (
    species_id   SERIAL       PRIMARY KEY,
    species_name VARCHAR(150) NOT NULL UNIQUE
);

-- 7. STRAIN
CREATE TABLE strain (
    strain_id        SERIAL      PRIMARY KEY,
    strain_code      VARCHAR(60) NOT NULL UNIQUE,
    registered_at    DATE        NOT NULL DEFAULT CURRENT_DATE,
    species_id       INT         NOT NULL,
    parent_strain_id INT         NULL,
    facility_id      INT         NOT NULL,
    CONSTRAINT chk_strain_no_self_parent
        CHECK (parent_strain_id IS NULL OR parent_strain_id <> strain_id),
    CONSTRAINT fk_strain_species
        FOREIGN KEY (species_id) REFERENCES bacterial_species(species_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_strain_parent
        FOREIGN KEY (parent_strain_id) REFERENCES strain(strain_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_strain_facility
        FOREIGN KEY (facility_id) REFERENCES facility(facility_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 8. ANTIBIOTIC
CREATE TABLE antibiotic (
    antibiotic_id   SERIAL       PRIMARY KEY,
    antibiotic_name VARCHAR(100) NOT NULL UNIQUE
);

-- 9. SAMPLE
CREATE TABLE sample (
    sample_id       SERIAL      PRIMARY KEY,
    sample_code     VARCHAR(50) NOT NULL UNIQUE,
    sample_type     VARCHAR(50) NOT NULL,
    collection_date DATE        NOT NULL DEFAULT CURRENT_DATE,
    facility_id     INT         NOT NULL,
    CONSTRAINT chk_sample_collection_date
        CHECK (collection_date <= CURRENT_DATE),
    CONSTRAINT fk_sample_facility
        FOREIGN KEY (facility_id) REFERENCES facility(facility_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 10. SUSCEPTIBILITY_TEST
CREATE TABLE susceptibility_test (
    test_id         SERIAL  PRIMARY KEY,
    sample_id       INT     NOT NULL,
    species_id      INT     NOT NULL,
    strain_id       INT     NULL,
    antibiotic_id   INT     NOT NULL,
    lab_facility_id INT     NOT NULL,
    tested_by       INT     NOT NULL,
    test_date       DATE    NOT NULL DEFAULT CURRENT_DATE,
    result          CHAR(1) NOT NULL,
    CONSTRAINT chk_test_result
        CHECK (result IN ('S', 'I', 'R')),
    CONSTRAINT chk_test_date_not_future
        CHECK (test_date <= CURRENT_DATE),
    CONSTRAINT uq_test_sample_antibiotic
        UNIQUE (sample_id, antibiotic_id),
    CONSTRAINT fk_test_sample
        FOREIGN KEY (sample_id) REFERENCES sample(sample_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_test_species
        FOREIGN KEY (species_id) REFERENCES bacterial_species(species_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_test_strain
        FOREIGN KEY (strain_id) REFERENCES strain(strain_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_test_antibiotic
        FOREIGN KEY (antibiotic_id) REFERENCES antibiotic(antibiotic_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_test_lab_facility
        FOREIGN KEY (lab_facility_id) REFERENCES facility(facility_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_test_tested_by
        FOREIGN KEY (tested_by) REFERENCES app_user(user_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 11. PRESCRIPTION
CREATE TABLE prescription (
    prescription_id   SERIAL      PRIMARY KEY,
    sample_id         INT         NOT NULL,
    antibiotic_id     INT         NOT NULL,
    facility_id       INT         NOT NULL,
    prescribed_by     INT         NOT NULL,
    prescription_date DATE        NOT NULL DEFAULT CURRENT_DATE,
    status            VARCHAR(15) NOT NULL DEFAULT 'Normal',
    review_notes      TEXT        NULL,
    reviewed_by       INT         NULL,
    CONSTRAINT chk_prescription_status
        CHECK (status IN ('Normal', 'Flagged', 'Reviewed')),
    CONSTRAINT chk_prescription_reviewed_requirements
        CHECK (
            status <> 'Reviewed'
            OR (reviewed_by IS NOT NULL AND review_notes IS NOT NULL AND LENGTH(TRIM(review_notes)) > 0)
        ),
    CONSTRAINT fk_prescription_sample
        FOREIGN KEY (sample_id) REFERENCES sample(sample_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_prescription_antibiotic
        FOREIGN KEY (antibiotic_id) REFERENCES antibiotic(antibiotic_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_prescription_facility
        FOREIGN KEY (facility_id) REFERENCES facility(facility_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_prescription_prescribed_by
        FOREIGN KEY (prescribed_by) REFERENCES app_user(user_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_prescription_reviewed_by
        FOREIGN KEY (reviewed_by) REFERENCES app_user(user_id)
        ON UPDATE CASCADE ON DELETE SET NULL
);

-- 12. OUTBREAK_ALERT
CREATE TABLE outbreak_alert (
    alert_id      SERIAL      PRIMARY KEY,
    species_id    INT         NOT NULL,
    antibiotic_id INT         NOT NULL,
    district_id   INT         NOT NULL,
    period_start  DATE        NOT NULL,
    period_end    DATE        NOT NULL,
    generated_at  TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status        VARCHAR(15) NOT NULL DEFAULT 'Open',
    CONSTRAINT chk_alert_period_order
        CHECK (period_end >= period_start),
    CONSTRAINT chk_alert_status
        CHECK (status IN ('Open', 'Resolved', 'Dismissed')),
    CONSTRAINT fk_alert_species
        FOREIGN KEY (species_id) REFERENCES bacterial_species(species_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_alert_antibiotic
        FOREIGN KEY (antibiotic_id) REFERENCES antibiotic(antibiotic_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_alert_district
        FOREIGN KEY (district_id) REFERENCES district(district_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- Partial unique index preventing duplicate Open alerts for the same district, species, and antibiotic
CREATE UNIQUE INDEX uq_open_outbreak_alert
    ON outbreak_alert (district_id, species_id, antibiotic_id)
    WHERE status = 'Open';

-- 13. ALERT_CASE (Weak Associative Entity)
CREATE TABLE alert_case (
    alert_id INT NOT NULL,
    test_id  INT NOT NULL,
    PRIMARY KEY (alert_id, test_id),
    CONSTRAINT fk_alert_case_alert
        FOREIGN KEY (alert_id) REFERENCES outbreak_alert(alert_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_alert_case_test
        FOREIGN KEY (test_id) REFERENCES susceptibility_test(test_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);
