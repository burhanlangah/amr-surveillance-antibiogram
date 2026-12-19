# AMR Surveillance System — Product Requirements Document

AMR Surveillance System

Product Requirements Document (PRD)

Project Name: AMR Surveillance System
Project Type: Database Management System
Primary Technology: PostgreSQL
Project Level: Undergraduate  3rd Semester Computer Science

## Project Overview

The **AMR (Antimicrobial Resistance) Surveillance System** is a centralized system for recording, monitoring, and analyzing antimicrobial susceptibility results reported by laboratories and healthcare facilities.

Antimicrobial resistance occurs when microorganisms such as bacteria develop the ability to survive medicines that were previously effective against them. This makes infections increasingly difficult to treat and creates a significant challenge for healthcare systems worldwide.

## 1. Project Aim

AMR aims to:

- Bring laboratory test results from multiple facilities into one centralized platform.
- Make resistance patterns searchable and comparable across bacterial species, antibiotics, facilities, regions, and time periods.
- Record and trace documented parent child relationships between bacterial strains.
- Flag antibiotic prescriptions that conflict with recorded laboratory resistance results.
- Raise rule based alerts when reported resistance in a region meets defined surveillance thresholds.

The system operates strictly on data entered by authorized users. It supports human decision making and does not diagnose patients, prescribe medications, or confirm epidemiological outbreaks. The system is operated through SQL queries and scripts; no graphical interface is provided.

---

## 2. Problems the System Solves

Antimicrobial resistance is a growing public health concern. Monitoring its spread requires collecting and analyzing information from multiple laboratories and healthcare facilities.

However, managing this information can become difficult when:

- Laboratory test results are stored in separate, isolated records with no unified view.
- Antimicrobial resistance trends over time are difficult to track.
- Healthcare facilities cannot easily compare their reported resistance patterns with other facilities.
- Unusual regional increases in resistance can go unnoticed until they escalate.
- Antibiotic prescriptions are not systematically cross checked against available susceptibility test results.
- Documented connections between bacterial strains reported across different facilities are difficult to trace.

The absence of an organized surveillance platform can make it difficult to recognize emerging resistance patterns and respond to potential public health threats.

The AMR Surveillance System aims to address these challenges by providing a centralized platform for recording, monitoring, and analyzing antimicrobial resistance data.

---

## 3. Target Users

| User Role | Intended Responsibilities & Actions |
| :--- | :--- |
| **Laboratory Personnel** | Register bacterial sample test results and view recorded laboratory results. |
| **Healthcare Facility Administrators** | Register antibiotic prescriptions, view facility-level resistance summaries, and review flagged prescription warnings. |
| **Surveillance Administrators** | View aggregated data across all facilities, record strain lineage links, and review or resolve outbreak alerts. |

---

## 4. What the System Will Do

### 4.1 Laboratory Test Registration
- Register a susceptibility test with: sample identification, bacterial species (and optional strain), antibiotic tested, susceptibility result, test date, and the laboratory that performed the test.
- Classify results strictly as **Susceptible (`S`)**, **Intermediate (`I`)**, or **Resistant (`R`)**. No other classification values are accepted.
- Reject a test submission if any required field is missing, the result is not `S`, `I`, or `R`, the bacterial species or antibiotic is unrecognized, or the test date is in the future.
- Reject duplicate entries for the same antibiotic tested on the same sample.
- Allow users to retrieve and filter previously registered test results.

### 4.2 Resistance Monitoring
- Display which bacterial species and strains are resistant to specific antibiotics.
- Filter records by bacterial species, antibiotic, facility, geographical region, susceptibility result, and date range.
- Calculate the **resistance rate** (`resistant results ÷ total results`) for a given species and antibiotic over a selected period.
- Compare resistance counts and rates between two chosen time periods.
- Rank antibiotics by the total number of resistant results reported.

### 4.3 Strain Lineage Tracking
- Allow surveillance administrators to record that one bacterial strain is the documented parent of another.
- Enforce a single parent model where each strain has at most one documented parent.
- Display a strain's immediate parent, its direct child strains, its full recorded ancestry, and all descendant strains.
- Show the facilities and registration dates associated with each strain in a lineage chain.
- Reject lineage links that connect a strain to itself or connect strains belonging to different bacterial species.
- Adding a lineage link never deletes or overwrites existing strain records.

> **Limitation:** The system tracks documented lineage relationships entered by users. It does not perform genetic sequencing or prove biological transmission between facilities.

### 4.4 Facility and Regional Monitoring
- Organize participating laboratories and healthcare facilities into a four-level hierarchy: **Country → Province → District → Facility**.
- Display resistance counts and rates for an individual facility, or aggregated totals for a district, province, or country.
- Ensure aggregated figures at every higher geographical level equal the exact sum of the levels beneath it.

### 4.5 Prescription Safety Monitoring
- Each prescription records the linked sample, antibiotic, prescribing facility, and prescription date.
- When a prescription is registered, check the recorded susceptibility test result for that sample and prescribed antibiotic.
- If the result is **Resistant (`R`)**, save the prescription with a **`Flagged`** status so it is excluded from validated (`Normal`) prescriptions until reviewed.
- If the result is **Susceptible (`S`)**, **Intermediate (`I`)**, or no test result exists yet, save the prescription as **`Normal`**.
- Allow authorized facility administrators to review flagged prescriptions and mark them as **`Reviewed`** along with a written justification note.

> **Limitation:** The system does not recommend treatments or alternative antibiotics and does not replace clinical judgment.

### 4.6 Automated Outbreak Alerts
- **Alert Rule:** Automatically generate an alert when **5 or more Resistant (`R`) cases** for the same bacterial species and antibiotic are reported by **at least 2 different facilities** within the **same district** over a **30 day period**.
- Cases are counted as distinct samples. The 30-day period is measured by test date, and a result is assigned to the district of the laboratory that performed the test.
- Record the affected species, antibiotic, district, matching case count, reporting period, generation date, and alert status on each alert.
- While an **`Open`** alert exists, further matching results do not create a new alert or change its case count.
- Allow surveillance administrators to update alert statuses across **`Open`**, **`Resolved`**, and **`Dismissed`**.

> **Limitation:** Alerts indicate that defined thresholds were met for investigation; they do not confirm an actual disease outbreak.

### 4.7 Search and Reporting
Users can filter surveillance records by species, antibiotic, result, facility, region, and date range. The system provides six core summary reports:

1. Resistance rate by bacterial species and antibiotic for a chosen period.
2. Resistance counts and rates by district for a chosen antibiotic.
3. Facility level resistance summary.
4. Full ancestry and descendant lineage view for a chosen strain.
5. List of flagged prescriptions and their review status.
6. List of outbreak alerts filtered by status and region.

---

## 5. Scenarios and Expected Behaviour

- **Scenario 1 — Registering a Valid Test:** A laboratory user enters a complete, valid test record.
  - *Expected:* The record is saved and immediately appears in searches and resistance summaries.
- **Scenario 2 — Recording Resistance:** A laboratory user registers a Resistant (`R`) result.
  - *Expected:* The resistance classification is stored and included when searching or calculating resistance rates for that species and antibiotic.
- **Scenario 3 — Conflicting Prescription:** A prescription is registered for an antibiotic to which the linked bacterial sample has a recorded Resistant (`R`) result.
  - *Expected:* The prescription is saved as `Flagged` and excluded from `Normal` prescriptions until reviewed with a written note. A prescription without a resistance conflict is saved as `Normal`.
- **Scenario 4 — Potential Regional Outbreak:** Five distinct samples test Resistant (`R`) for the same species and antibiotic across three different laboratories in the same district within 30 days.
  - *Expected:* Exactly one `Open` alert is generated with a case count of 5, and subsequent matching results while the alert remains `Open` do not create duplicate alerts or alter its count. A smaller cluster (such as 4 distinct samples, or 5 samples from only 1 laboratory) generates no alert.
- **Scenario 5 — Strain Lineage Tracking:** An administrator records that Strain B descends from Strain A.
  - *Expected:* Strain A's descendants and Strain B's ancestry both reflect the link along with facility and date details, without altering historical records. A link that connects a strain to itself or joins different species is rejected.
- **Scenario 6 — Regional Comparison:** An administrator selects an antibiotic, multiple districts, and a date range.
  - *Expected:* The system returns accurate resistant counts and resistance rates grouped by district.
- **Scenario 7 — Invalid or Duplicate Data:** A user submits a test missing a required field, with a result other than `S`/`I`/`R`, with a future test date, or duplicating an existing test for the same sample and antibiotic.
  - *Expected:* The submission is rejected with a clear validation error, and no partial or duplicate record is saved.

---

## 6. Project Scope

### Included in Scope
- Registration, validation, and retrieval of laboratory susceptibility test results
- Resistance search, rate calculation, period comparison, and antibiotic ranking
- Single parent bacterial strain lineage recording and ancestry/descendant exploration
- Four tier geographical facility hierarchy with consistent roll up summaries
- Automated prescription conflict flagging and review tracking
- Rule based regional outbreak alerts with deduplication while open
- Multi criteria filtering and the six summary reports listed in Section 4.7

### Excluded from Scope (What the System Will NOT Do)
- Direct integration with live Hospital Information Systems (HIS) or automated lab machines
- Storage or processing of real patient medical records or personally identifiable patient data
- DNA/genetic sequencing or automated biological similarity detection
- Machine learning or AI based outbreak forecasting
- Clinical diagnosis, treatment recommendations, or alternative antibiotic suggestions
- Multi parent strain lineage graphs or dynamic runtime threshold configuration
- Independent verification of the physical authenticity of laboratory results
- Web, desktop, or mobile graphical user interfaces, or integration with external government health networks

---

## 7. System Limitations

1. **Data Accuracy Dependency:** System outputs are only as reliable as the data entered by authorized users.
2. **Documented Lineage Only:** Strain lineage reflects manually documented relationships rather than confirmed genetic evolution.
3. **Fixed Rule Alerts:** Outbreak alerts rely strictly on predefined count, facility, and time rules and cannot confirm an actual outbreak.
4. **Limited Clinical Context:** Prescription warnings evaluate recorded susceptibility results (`R`) only and do not account for patient allergies, age, or dosage.
5. **Decision-Support Role:** The system assists but does not replacelaboratory specialists, doctors, or public health authorities.
6. **Simulated Data:** All testing and demonstration will use realistic simulated surveillance data.

---

## 8. Success Criteria

The project will be considered successful when, using simulated demonstration data:

1. Valid susceptibility tests are saved and accurately retrieved.
2. Every invalid and duplicate test case described in Scenario 7 is rejected.
3. Searches and filters by species, antibiotic, facility, region, and date range return accurate results.
4. Parent, child, full ancestry, and descendant views display accurately for a linked strain, and invalid lineage links (self links and cross species links) are rejected.
5. Facility, district, province, and country resistance totals roll up with zero discrepancy.
6. Conflicting prescriptions are automatically flagged and require review with a note, while non-conflicting prescriptions are saved as `Normal`.
7. A cluster meeting all threshold conditions generates one `Open` alert without duplicates or count drift while open, while clusters below the threshold generate none.
8. All six summary reports produce accurate, consistent outputs.
