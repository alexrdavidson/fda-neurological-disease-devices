# FDA-authorised AI devices for neurological disease

This repository holds the device-level dataset and analysis code for the study **"FDA-Cleared Artificial Intelligence Devices in Neurological Disease: Clinical Evidence and Regulatory Pathways"** (Davidson A, Davidson R, Nabawa J, Yuan-Doré JSJ, Fletcher J, Guni A, Hussain A, Gandhewar R, Ashrafian H, Darzi A), currently under review at *BMJ Neurology Open*.

The dataset covers AI/ML-enabled medical devices for neurological disease on the U.S. Food and Drug Administration (FDA) [list of AI-enabled medical devices](https://www.fda.gov/medical-devices/software-medical-device-samd/artificial-intelligence-enabled-medical-devices), accessed 17 April 2026. Each device was characterised from its public FDA 510(k), De Novo or PMA decision summary.

## Contents

| File | Description |
| --- | --- |
| [`data/fda-neurological-ai-devices.xlsx`](data/fda-neurological-ai-devices.xlsx) | Device-level dataset (Excel workbook) |
| [`code/`](code/) | R scripts that reproduce the figures and every count and percentage in the paper |

The workbook has four sheets:

| Sheet | Rows | Description |
| --- | --- | --- |
| About | – | Overview of the dataset and notes on how it was prepared |
| Devices | 199 devices, one row per device | Clinical application, DDPP function, clinical pathway stage, AI type, validation type and evidence ratings |
| Predicates | The same 199 devices, one row per device | FDA pathway, cited predicate, predicate dates, predicate location, predicate divergence and generations traced |
| Data dictionary | – | Definition of every column and category |

Submission numbers in the workbook link to the device's entry in the FDA database.

## Key definitions

Full definitions are in the *Data dictionary* sheet.

- **DDPP function.** *Descriptive*: analyses or summarises data without making clinical determinations. *Diagnostic*: identifies or classifies a disease or condition. *Predictive*: stratifies risk or anticipates future clinical events. *Prescriptive*: recommends, alters or executes a clinical action.
- **Clinical pathway stage.** Screening, Diagnostic, Medical treatment or Follow-up, according to where the device is used in patient care.
- **Study-design quality** (High / Medium / Low). Rated from the FDA summary using prespecified criteria informed by Newcastle-Ottawa Scale concepts: multicentre validation, an appropriate reference standard, clear participant selection and clinically relevant performance. No composite NOS score was used.
- **Reporting completeness** (High / Medium / Low). How fully the FDA summary describes the study population or test dataset, design, reference standard, analysis and results.
- **Predicate divergence** (High / Medium / Low). How far a 510(k) device differs from its cited predicate across intended use, anatomy, pathology, imaging modality, level of automation and core technology. This is the study team's assessment. It is not an FDA risk designation and does not imply that a device is unsafe.
- **Predicate location.** Whether the predicate is another device in this dataset, on the FDA AI list but outside this dataset, or not on the FDA AI list.

## Notes on the data

- **Scope.** The dataset includes only devices that the study team judged to be specific tools for neurological disease.
- **One review per device.** Each device is counted once, by its FDA submission number; later versions with their own submission number are separate devices. Where a device had been entered more than once in the screening log, the entries were merged and a single review was kept (the lead author's where there was one, otherwise the first).
- **Predicate divergence and the paper's tables.** Ratings for the devices shown in Table 1 and Supplementary Table S1 match the ratings published in those tables.
- **Predicate numbers.** For 20 510(k) devices the predicate submission number was not recorded at extraction; it was added from the device's FDA 510(k) summary (see *Predicate number source*).
- **De-identification.** Reviewer names, screening votes, internal comments and working sheets used to draw figures have been removed.
- **Harmonisation.** Capitalisation, imaging modality names and predicate location labels have been made consistent. Text that was not a submission number has been removed from the predicate submission number column.
- **Dates.** Device decision dates are taken from the FDA AI-enabled device list. Predicate decision dates were checked against the FDA AI list or the FDA 510(k) database where possible, and the *Predicate date check* column shows which ones are verified. *Days between decisions* is calculated from verified dates and is otherwise shown as recorded.

## Code

The scripts in [`code/`](code/) are written in R (tested with R 4.3.3) and use the packages `tidyverse`, `readxl`, `networkD3`, `htmlwidgets`, `jsonlite` and `scales`. Run them with the repository root as the working directory; outputs are written to a `figures/` folder.

| Script | Output |
| --- | --- |
| `figure1_lead_panel_subspecialty_aitype.R` | Figure 1: Sankey diagram of FDA lead panel, neurological subspecialty and AI type (HTML) |
| `figure2_ddpp_pathway_divergence.R` | Figure 2: Sankey diagram of DDPP function, clinical pathway stage and predicate divergence (HTML) |
| `figure3_design_vs_reporting.R` | Figure 3: heat map of study-design quality against reporting completeness (PNG, PDF) |
| `figure4_predicate_dates.R` | Figure 4: decision dates of each device and its predicate (PNG, PDF) |
| `manuscript_numbers.R` | Every count and percentage in the paper, including the predicate chain analysis (CSV) |

## Citation

Please cite the associated article once it is published. Citation details will be added here.

## Licence

The dataset and code are licensed under the [Creative Commons Attribution 4.0 International licence (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/); the full text is in [`LICENSE`](LICENSE). You may share and adapt the data for any purpose, provided you give appropriate credit by citing the associated article and this repository.

The underlying FDA records are U.S. government works in the public domain. The licence covers the study team's classifications, ratings, compilation and code.
