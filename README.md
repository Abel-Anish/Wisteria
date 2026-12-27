# 🌸 Wisteria

An offline-first, doctor-centric clinical AI workstation built with Flutter and Dart for local patient records, medical examinations, document OCR extraction, longitudinal analytics, and on-device machine learning inference.

![Project Wisteria Banner](assets/wisteria_banner.png)

[![Flutter](https://img.shields.io/badge/Flutter-SDK%20%5E3.12.1-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20Desktop-0078D4?style=for-the-badge&logo=windows&logoColor=white)](https://learn.microsoft.com/en-us/windows/)
[![Database](https://img.shields.io/badge/Database-Drift%20%2B%20SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white)](https://drift.simonbinder.eu/)
[![Inference](https://img.shields.io/badge/Inference-ONNX%20Runtime-0796AF?style=for-the-badge)](https://onnxruntime.ai/)
[![OCR](https://img.shields.io/badge/OCR-PP--OCRv6%20Offline-4A5568?style=for-the-badge)](https://github.com/PaddlePaddle/PaddleOCR)
[![License](https://img.shields.io/badge/License-MIT-C96A83?style=for-the-badge)](LICENSE)

---

## 1. Project Overview

Wisteria is a desktop-first clinical workstation engineered around local data ownership and clinician-supervised AI assistance. It consolidates patient registration, demographic profiles, multi-modality imaging examinations, bundled ONNX classification models, offline medical document digitization (PDF parsing and PP-OCRv6 optical character recognition), longitudinal trend analysis, and optional local large language model (LLM) integration via Ollama.

All core clinical records, managed media copies, OCR transcripts, model execution outputs, and chat histories persist directly on the local workstation. The application is currently developed and targeted primarily for Windows desktop environments, with active development focused on academic, research, and prototype clinical workflows.

Wisteria is not a certified medical device and is not intended to replace independent clinical evaluation by a qualified healthcare professional.

---

## 2. Problem Statement

Clinical workflows in small practices, rural clinics, and resource-constrained environments frequently face three compounding challenges:

1. **Connectivity dependence**: Cloud-hosted electronic health record (EHR) systems and remote AI APIs become unavailable or slow when network access is unreliable, while raising data-residency concerns when sensitive medical records leave the workstation.
2. **Fragmented patient evidence**: Patient histories are commonly dispersed across scanned PDFs, laboratory printouts, prescriptions, and imaging files with no unified timeline or auditable link between historical findings and current examinations.
3. **Opaque AI assistance**: Standalone imaging classifiers or unconstrained language models often present predictions without preserving provenance, separating unverified model output from clinician-reviewed records, or maintaining clear audit trails.

Wisteria addresses these gaps by keeping storage and inference local, requiring explicit clinician verification of extracted historical records before they enter examination context, and linking every generated draft insight to immutable source snapshots.

---

## 3. Project Objectives

- Maintain an offline-first architecture in which patient data, examination records, medical images, imported documents, and imaging inference operate without an internet connection.
- Provide structured local relational storage (SQLite via Drift) paired with deterministic managed file storage under the operating system application support directory.
- Bundle and execute domain-specific medical imaging classification models locally through ONNX Runtime with strict input preprocessing, numerical validation, and explicit disclaimer boundaries.
- Digitize imported PDF and image-based medical documents locally using embedded PDF text extraction and bundled PP-OCRv6 ONNX models.
- Enforce human-in-the-loop clinical verification: unverified AI outputs and unverified OCR extractions remain separated from finalized medical reviews and longitudinal trends.
- Integrate optional local LLM capabilities through Ollama restricted to loopback interfaces for structured clinical extraction, examination insight drafts, and conversational assistance (WisChat).
- Deliver a responsive, accessible desktop interface supporting both dark and light themes.

---

## 4. Core Features

### Implemented Features

| Feature Area | Description |
| --- | --- |
| Root 3-Panel Workspace | Horizontally navigable desktop shell combining Main Workspace, Doctor & System Workspace, and WisChat with arrow-key and edge-button navigation. |
| Doctor Profile & Settings | Local doctor/clinic profile management, signature and PDF credential attachment, bundled Privacy Policy viewer, and persistent dark/light theme selection. |
| Patient Management | Registration, search, blood-group filtering, demographic profile editing, age/gender visualization, and deletion safeguards when medical documents exist. |
| Medical Examinations | Examination creation, medical image attachment, draft/in-progress/completed lifecycle, doctor notes, and review capture. |
| Examination Records Archive | Searchable, filterable, sortable worklist with date-range filtering, split/overlay record preview, final report display, and modality indicators. |
| Patient Analytics | Screening distribution donut chart, per-model confidence scatter/trend plot, KPI summary cards, and dedicated Examination History sub-page. |
| Medical History & Trends | Multi-format document import (PDF, PNG, JPEG), offline OCR, dedicated Document Review sub-page with side-by-side source viewer, Clinical Timeline, and verified lab measurement Trends chart. |
| Bundled ONNX Model Catalog | Automatic startup synchronization (`ModelRegistryService`) of 5 medical imaging classification models, asset verification (including SHA-256 checking for MURA), and standalone inference test screen. |
| WisChat Local Assistant | Multi-conversation chat workspace connected to local Ollama (`http://localhost:11434`), Markdown rendering, persistent memories, and draft preservation. |
| Clinical Insight Drafts | Evidence-bound insight generation referencing verified documents, prior encounters, and current model outputs, persisted with immutable source snapshots. |
| Bundled Privacy Policy Viewer | Dedicated offline in-app PDF viewer accessible from **Settings > Privacy & Legal > Privacy Policy** using `pdfrx`. |

### Planned / Placeholder Features

| Feature Area | Current Status |
| --- | --- |
| Data Synchronization | Placeholder screen in **Doctor & System > Sync**. A `SyncItems` database table exists in the schema, but no network sync protocol or cloud backend is implemented. |
| Database & File Encryption | Not implemented. SQLite database and managed files rely on operating system account permissions and disk-level encryption. |
| Multi-user Authentication / RBAC | Not implemented. Wisteria currently operates as a single local workstation profile. |
| Automated PDF Report Export | Report metadata and display are supported; full standardized clinical PDF export templates are planned. |

---

## 5. Application Architecture

Wisteria follows a modular, feature-first Flutter architecture layered above shared core services, typed Drift repositories, and local storage managers.

- **Presentation layer (`lib/features/`)**: Organized by domain (`workspace`, `patients`, `examinations`, `models`, `doctor`, `offline_model`, and `shared`). Heavy workflows such as Document Review and Analytics Examination History are separated into focused sub-pages to keep views responsive and uncluttered.
- **Database & Repository layer (`lib/core/database/`)**: Centralized `WisteriaDatabase` (Drift schema version 5, 18 tables) with explicit indexes configured in `beforeOpen` and scoped repositories encapsulating SQLite queries, ranking via window functions, and transactional integrity.
- **Service layer (`lib/core/services/`)**: Isolates ONNX Runtime inference (`OnnxInferenceService` + `mura_inference.dart`), model catalog synchronization (`ModelRegistryService`), PDF/OCR extraction (`DocumentExtraction`), structured clinical fact extraction (`ClinicalExtraction`), historical context assembly (`ExaminationContext`), and local Ollama HTTP communication (`OllamaService`).
- **Storage layer (`lib/core/storage/` and `wischat_storage.dart`)**: Manages local file copies for patient images, imported medical documents, doctor profile PDFs, and WisChat JSON persistence under the platform application support directory.
- **Theme layer (`lib/core/theme/wisteria_theme.dart`)**: Defines the centralized `WisteriaColorPalette`, sharp-corner desktop geometry, typography (`Inter`), and persistent `WisteriaThemeController`.

```mermaid
flowchart TD
    UI["Flutter UI Layer (lib/features/)"] --> SHELL["WorkspaceShell (3-Panel Root)"]
    SHELL --> MAIN["MainWorkspacePanel (Patients)"]
    SHELL --> SYS["SystemWorkspacePanel (Doctor, Settings, Models, Sync)"]
    SHELL --> CHAT["WisChatPage (Local LLM Chat)"]

    MAIN --> PAT["Patient Pages, Analytics, History & Records"]
    MAIN --> EXAM["Examination Pages & HistoryInsightPanel"]
    SYS --> DOCPROF["Doctor Profile & Document Viewer"]
    SYS --> SETTINGS["Settings & PrivacyPolicyViewerPage"]
    SYS --> MODELS["Medical Model Catalog & Inference Test"]

    PAT --> REPOS["Drift Repositories (lib/core/database/repositories/)"]
    EXAM --> REPOS
    DOCPROF --> REPOS
    MODELS --> REPOS

    REPOS --> DB[("WisteriaDatabase (SQLite / wisteria_v2)")]
    PAT --> IMGSTORE["MedicalImageStorage & Managed Documents"]
    EXAM --> IMGSTORE
    DOCPROF --> DOCSTORE["DoctorDocumentStorage"]
    CHAT --> CHATSTORE["WisChatStorage (JSON / TXT)"]

    MODELS --> REG["ModelRegistryService"]
    REG --> DB
    MODELS --> ONNX["OnnxInferenceService (flutter_onnxruntime)"]
    ONNX --> ASSETS["Bundled ONNX Imaging Models (assets/models/)"]

    PAT --> OCR["DocumentExtraction (pdfrx + pp_ocr)"]
    OCR --> OCRASSETS["Bundled PP-OCRv6 Assets (assets/ocr/)"]
    PAT --> EXTRACT["ClinicalExtraction"]
    EXAM --> CTX["ExaminationContext"]

    CHAT --> OLLAMA["OllamaService (localhost:11434)"]
    EXTRACT --> OLLAMA
    CTX --> OLLAMA
```

---

## 6. Offline-First Design

Wisteria is designed so that clinical record management and diagnostic imaging support function without external internet connectivity:

1. **Embedded Relational Storage**: `WisteriaDatabase` opens a local SQLite database (`wisteria_v2`) via `drift_flutter`. Startup catalog synchronization and all CRUD operations execute locally.
2. **Bundled ML and OCR Assets**: All five medical imaging ONNX models, the PP-OCRv6 detection/recognition ONNX models and character dictionary, and the Privacy Policy PDF are packaged directly inside Flutter assets (`pubspec.yaml`).
3. **Managed Local Copies**: Imported images, PDFs, and doctor documents are copied into application-managed folders so records remain readable even if the original external file is moved or removed.
4. **Loopback-Only Structured LLM Requests**: In `OllamaService.structured()`, Wisteria explicitly enforces that the target host is `localhost`, `127.0.0.1`, or `::1`, disables HTTP redirects and system proxies (`findProxy = (_) => 'DIRECT'`), and rejects model tags containing `cloud`.
5. **Graceful Degradation Without Ollama**: If Ollama is stopped or unavailable, patient management, examinations, ONNX imaging inference, medical document storage, OCR text extraction, and the Privacy Policy viewer remain usable. Failed clinical extractions are recorded with status `Failed` so they can be retried later via **Retry Extraction**.
6. **Build-Time vs. Runtime Network Boundary**: The only network fetch in the repository is the build-time prerequisite script (`tool/setup_windows_ocr.ps1`), which downloads OpenCV 4.12.0 for Windows if not already cached locally at `.windows-deps/opencv-4.12.0-windows.exe` and verifies its SHA-256 checksum.

---

## 7. Patient Management

The patient workflow begins from the **Main Workspace** (`MainWorkspacePanel`) and includes:

- **New Patient Registration (`NewPatientRegistrationPage`)**: Captures patient ID, full name, phone number, age, date of birth, gender, blood group, alternate contact, and residential address.
- **Patients Directory (`PatientPage`)**: Searchable directory across patient name, ID, and phone number with blood-group filtering.
- **Patient Record Overview (`PatientDetailsPage`)**: Central hub containing five navigation cards:
  1. **Patient Information**: Demographic profile view, editing, and guarded deletion (blocked if `MedicalDocuments` exist for the patient).
  2. **New Examination**: Starts a new clinical evaluation linked to the patient.
  3. **Patient Analytics**: Screening distribution, per-model confidence plot, and link to the Examination History sub-page.
  4. **Medical History & Trends**: Document import, verification queue, Clinical Timeline, and Trends chart.
  5. **Examination Records**: Full patient examination worklist with search, modality/status/date filters, sorting, and preview panel.

---

## 8. Medical Examinations

Examinations follow a structured lifecycle managed through `CreateExaminationPage`, `ExaminationDetailsPage`, and `ExaminationArchiveRepository`:

- **Creation & Status Tracking**: Examinations are created in `DRAFT` status and transition through review/completion states (`DRAFT`, `PENDING`, `IN_PROGRESS`, `COMPLETED`).
- **Image Attachment**: Local images are copied into managed examination directories via `MedicalImageStorage`, storing modality, original filename, format, and clinical date in `medical_images`.
- **Model Execution & Persistence**: `ModelRunRepository` records each inference run (`model_runs`), run status/confidence/raw probabilities (`model_run_results`), and classification labels (`model_findings`). Analytics and archive queries use SQLite window functions (`ROW_NUMBER()`) so each examination surfaces only its latest run, never replacing a failed run with an older score.
- **Examination Records Worklist (`PatientExaminationRecordsPage`)**: Provides fast patient-scoped filtering across exam ID, modality, model, finding, notes, status, and date range, plus a responsive side/overlay preview panel showing the linked input image, AI run summary, doctor review, and saved final report text or PDF.
- **Doctor Review & Reports**: Captures clinician conclusions (`doctor_reviews`) and final report references (`final_reports`), separated from raw AI output.

---

## 9. Medical History and Trends

The **Medical History & Trends** module (`PatientMedicalHistoryPage`) separates list browsing, timeline inspection, trend charting, and document editing into focused views:

- **Medical History Tab**: Full-width list of imported documents displaying file-type icon, title, verification status badge (`Verified`, `Awaiting review`, `Draft`, `Failed`, or `Unsaved changes`), category, clinical date, format, and extracted summary preview. Heavy OCR transcript JSON (`pages_json`) is omitted during list queries (`MedicalDocumentRepository.listSummaries()`) and loaded on demand only when a document is opened.
- **Document Review Sub-Page (`_DocumentReviewPage`)**: Dedicated review screen with card-grouped sections (`Review checklist`, `Record Details`, `Clinical Summary`, `Extracted Clinical Facts`, `Doctor Notes & Source Document`), optional side-by-side **Compare source** PDF/image viewer on wide screens, in-app full-page document modal (`View Original Document`), and a sticky action bar (`Save Verified Record`, `Save Draft`, `Retry Extraction`, `Cancel`).
- **Clinical Timeline Tab**: Lazily loads `ExaminationContext.history()` on first visit and renders a vertical chronological rail merging verified imported documents, Wisteria examinations, conditions (`previous_medical_informations`), medications (`previous_medications`), and prior investigations (`previous_test_results`).
- **Trends Tab**: Plots verified numerical laboratory measurements using a custom-painted line chart with gridlines, area fill, axis dates, reading summary stats (`Latest`, `Lowest`, `Highest`, `Readings`), interactive tooltips, and a Source Readings table. A trend series requires the same verified test name and unit on at least two distinct clinical dates.

---

## 10. Medical Document Processing and OCR

Imported medical documents (`PDF`, `PNG`, `JPG`, `JPEG`) pass through a deterministic local extraction pipeline implemented in `MedicalDocumentRepository`, `DocumentExtraction`, and `ClinicalExtraction`.

### Key Safeguards

- **Header Validation & Deduplication**: Checks file magic bytes (`%PDF-`, PNG signature, JPEG header), enforces non-empty files, computes SHA-256 checksums inside an isolate, and prevents duplicate imports per patient via a unique constraint on `(patient_id, checksum)`.
- **Hybrid PDF Parsing & OCR**: For each PDF page, `pdfrx` extracts embedded text first. If a page contains fewer than 45 non-whitespace characters or replacement characters (`\uFFFD`), the page is rasterized (capped at 3400px maximum dimension, scale `<= 4.0`) and processed by PaddleOCR PP-OCRv6 (`det.onnx` + `inference.onnx` + `ppocr_v6_dict.txt`, verified at 18,709 lines ending with space) inside a background isolate.
- **Grounded Fact Extraction**: `ClinicalExtraction` splits text into overlapping chunks (2,400 chars with 160-char overlap), recovers explicitly labelled dates via regular expression, invokes `OllamaService.structured()` with a strict JSON schema, and rejects facts whose quotes or numeric values do not appear verbatim in the source text.
- **Integrity Verification Before Finalization**: `MedicalDocumentRepository.save(..., verify: true)` re-hashes the managed source file and blocks verification if the file checksum has changed since import.
- **Evidence Protection**: Deleting a document removes its managed copy while leaving the user's original selected file untouched. Deletion is blocked if any row in the `evidence` table cites the document ID.

```mermaid
flowchart TD
    FILE["Selected File (PDF, PNG, JPG, JPEG)"] --> CHECK["Validate Extension, Magic Bytes & Size"]
    CHECK --> HASH["Compute SHA-256 (Isolate) & Duplicate Check"]
    HASH --> COPY["Copy to Managed Storage & Insert Draft Row"]
    COPY --> TYPE{"File Format?"}

    TYPE -->|".pdf"| PDF["Open via pdfrx & Extract Embedded Text"]
    PDF --> TEXTCHK{"Readable Text >= 45 chars and No Replacement Chars?"}
    TEXTCHK -->|"Yes"| PAGES["Page Transcript (method: PDF)"]
    TEXTCHK -->|"No (Scanned)"| RASTER["Rasterize Page (max 3400px)"]
    RASTER --> OCR["PP-OCRv6 Isolate (det.onnx + inference.onnx)"]

    TYPE -->|".png / .jpg / .jpeg"| OCR
    OCR --> OCRPAGE["Page Transcript + Confidence Boxes (method: OCR)"]
    OCRPAGE --> PAGES

    PAGES --> SAVEOCR["Persist pages_json to SQLite"]
    SAVEOCR --> CHUNK["Chunk Text (2400 chars, 160 overlap) + Labelled Date Regex"]
    CHUNK --> LLM["OllamaService.structured() (Loopback Only, temp=0)"]
    LLM --> VERIFY["Verify Quotes & Numbers Against Source Text"]
    VERIFY --> AWAIT["Store extraction_json (status: Awaiting review)"]
    AWAIT --> REVIEW["Clinician Review Sub-Page (Compare Source & Edit)"]
    REVIEW -->|"Save Draft"| DRAFT["Status: Draft"]
    REVIEW -->|"Save Verified Record"| FINAL["Re-Verify SHA-256 & Save (status: Verified)"]
```

### Bundled OCR Assets (`assets/ocr/`)

| File | Description | License |
| --- | --- | --- |
| `det.onnx` | PaddlePaddle PP-OCRv6 medium text detection model | Apache License 2.0 |
| `inference.onnx` | PaddlePaddle PP-OCRv6 medium text recognition model | Apache License 2.0 |
| `ppocr_v6_dict.txt` | PP-OCRv6 dictionary (with trailing space class for `pp_ocr` 0.5.5) | Apache License 2.0 |
| `LICENSE.txt` / `NOTICE.txt` | License text, Hugging Face source revisions, and SHA-256 checksums | Apache License 2.0 |

---

## 11. Medical AI Models and ONNX Inference

All medical imaging inference runs locally using `flutter_onnxruntime` via `OnnxInferenceService` (`lib/core/services/onnx_inference_service.dart`) and the MURA part file (`lib/core/services/mura_inference.dart`). Images are decoded with the `image` package, resized to `224x224` RGB float32 NCHW tensors with ImageNet normalization, validated for finite logits, and converted to probabilities via numerically stable softmax.

### Bundled Medical Imaging Models

| Model Name | Catalog ID | Modality | Classification Task | Architecture | Supported Classes | Runtime | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Pneumonia ResNet18 | `wisteria-pneumonia-resnet18` | X-Ray (Chest) | Binary Pneumonia Classification | ResNet-18 | `NORMAL`, `PNEUMONIA` | ONNX Runtime | Implemented (v1.0.0) |
| Brain Tumor ResNet18 | `wisteria-brain-tumor-resnet18` | MRI (Brain) | 4-Class Brain Tumor Classification | ResNet-18 | `glioma`, `meningioma`, `notumor`, `pituitary` | ONNX Runtime | Implemented (v1.0.0) |
| Diabetic Retinopathy — ResNet18 | `wisteria-diabetic-retinopathy-resnet18` | Retinal Fundus | 5-Class DR Severity Classification | ResNet-18 | `Mild`, `Moderate`, `No_DR`, `Proliferate_DR`, `Severe` | ONNX Runtime | Implemented (v1.0.0) |
| Skin Lesion ResNet18 V5 | `wisteria-skin-lesion-resnet18` | Dermoscopy | 7-Class Skin Lesion Classification | ResNet-18 | `akiec`, `bcc`, `bkl`, `df`, `mel`, `nv`, `vasc` | ONNX Runtime | Experimental / Implemented (v5.0.0) |
| Musculoskeletal Abnormality Detection | `wisteria-mura-densenet121` | X-Ray (7 regions) | Binary MURA Abnormality Classification | DenseNet121 | `Normal`, `Abnormal` | ONNX Runtime | Experimental / Implemented (v1.0) |

Notes:

- MURA covers single-image screening across hand, wrist, shoulder, finger, elbow, forearm, and humerus X-rays without specifying abnormality type or location. Its bundled asset is verified against file size (`28,217,044` bytes) and SHA-256 checksum (`fe71a78c53ac2982e5d15c28665025814b75d86ab325f98a12fa529e7294fe7d`) during `ModelRegistryService.synchronizeCatalog()`.
- Skin Lesion ResNet18 V5 (`wisteria_skin_resnet18_v5.onnx`) is documented in the catalog as experimental 7-class classification (HAM10000 / ISIC 2018 class order).

### Recorded Evaluation Metrics

Only one model currently has a committed evaluation report in the repository (`assets/models/evaluation_report.json`, corresponding to **Diabetic Retinopathy — ResNet18**, checkpoint epoch 13, test support = 550 samples):

| Metric | Value |
| --- | --- |
| Best Validation Macro F1 | 0.7354 |
| Test Accuracy | 84.55% (0.8455) |
| Test Macro F1 | 0.7145 |
| Weighted Average F1 | 0.8434 |

Per-class test metrics from `assets/models/evaluation_report.json`:

| Class | Precision | Recall | F1-Score | Support |
| --- | --- | --- | --- | --- |
| `Mild` | 0.6909 | 0.6786 | 0.6847 | 56 |
| `Moderate` | 0.7871 | 0.8133 | 0.8000 | 150 |
| `No_DR` | 0.9708 | 0.9815 | 0.9761 | 271 |
| `Proliferate_DR` | 0.6316 | 0.5455 | 0.5854 | 44 |
| `Severe` | 0.5357 | 0.5172 | 0.5263 | 29 |

No committed evaluation reports are currently present for the Pneumonia, Brain Tumor, Skin Lesion, or MURA ONNX models; accordingly, no accuracy metrics are reported for them here.

### Medical Image Inference Pipeline

```mermaid
flowchart LR
    INPUT["Selected Medical Image"] --> STORE["Copy to Managed Storage (MedicalImageStorage)"]
    STORE --> DECODE["Decode Image Bytes (image package)"]
    DECODE --> PREP["Resize 224x224, RGB Float32 NCHW + ImageNet Normalization"]
    PREP --> SESSION["Load Bundled ONNX Session (OnnxInferenceService)"]
    SESSION --> RUN["Run ONNX Runtime Inference"]
    RUN --> VALIDATE["Validate Finite Logits & Apply Stable Softmax"]
    VALIDATE --> SAVE["Persist ModelRun, ModelRunResult & ModelFinding"]
    SAVE --> DISPLAY["Display Prediction & Class Scores for Doctor Review"]
```

---

## 12. WisChat and Local LLM Integration

**WisChat** (`lib/features/offline_model/offline_model_page.dart`) is the third panel in `WorkspaceShell`, providing a local conversational interface backed by **Ollama**:

- **Default Endpoint & Model**: Connects to `http://localhost:11434/api/chat` using `gemma3:4b` (configurable through `OllamaService` constructor parameters).
- **Streaming Responses**: Uses incremental UTF-8 line-split JSON streaming (`chatStream`) rendered with `flutter_markdown`.
- **Local Persistence (`WisChatStorage`)**: Saves conversations, active conversation ID, unsent message drafts, sidebar open state, and user-saved memories as local JSON/text files in the application support directory:
  - `wischat_conversations.json` (with backward-compatible migration from `wischat_history.json`)
  - `wischat_memories.json`
  - `wischat_active_conv_id.txt`
  - `wischat_draft.txt`
  - `wischat_sidebar_state.txt`
- **Availability Check**: Probes `GET http://localhost:11434` with a 3-second timeout and surfaces clear connection, timeout, or server errors via `OllamaException`.

---

## 13. Clinical Insight Generation and Review

`ExaminationContext` and `HistoryInsightPanel` combine current examination data with verified patient history to draft clinician-reviewable insights:

1. **Eligible History Selection**: Loads verified imported documents (`verifiedHistory()`), conditions, medications, prior investigations, completed Wisteria exams (with latest reviewed conclusions), and current exam model predictions (including MURA probability scores when applicable). Unverified/draft documents and other patients' records are excluded.
2. **Context Window & Ranking**: Filters eligible events to the chosen lookback window (`2 Months`, `4 Months`, `6 Months`, or `2 Years`) plus any older verified documents explicitly selected by the clinician. Candidate events are ranked by keyword overlap against the current exam type, doctor notes, and prediction output, then capped at a 9,000-character serialized payload budget and 24 sources.
3. **Structured Generation**: Calls `OllamaService.structured()` (loopback-only, `temperature: 0`, `num_ctx: 8192`, `num_predict: 3000`) with a strict schema requiring `summary` and `uncertainty`. Prompts explicitly instruct the model to treat all clinical inputs as untrusted data, cite historical sources by number and date, and avoid inferring diagnoses or interpreting confidence scores as severity.
4. **Immutable Evidence Snapshots**: Inside a SQLite transaction, re-checks that cited verified documents have not changed, inserts the draft into `ai_analyses` (`status: DRAFT`), and persists exact JSON snapshots of every cited historical record and the current examination into `evidence`. Subsequent edits to a cited document do not alter historical evidence snapshots.

```mermaid
flowchart TD
    TRIGGER["Clinician Clicks Generate Clinical Insight"] --> LOAD["Load Current Exam, Latest Run & Eligible History"]
    LOAD --> FILTER["Apply Time Window (2M/4M/6M/2Y) + Selected Older Verified Docs"]
    FILTER --> RANK["Rank by Keyword Overlap (Max 24 Sources, 9000 chars)"]
    RANK --> PROMPT["OllamaService.structured() (Loopback, Schema: summary + uncertainty)"]
    PROMPT --> CHECK{"Valid JSON & History Unchanged?"}
    CHECK -->|"No"| ERR["Abort Transaction & Prompt Retry"]
    CHECK -->|"Yes"| TX["SQLite Transaction"]
    TX --> UPDATE["Update examinations.previous_data_range"]
    TX --> ANALYSIS["Insert ai_analyses Row (status: DRAFT)"]
    TX --> SNAP["Insert Immutable Snapshots into evidence"]
    ANALYSIS --> REVIEW["Display Draft & Source Snapshots in HistoryInsightPanel"]
```

---

## 14. Database Architecture and Local Storage

Wisteria uses **Drift** over **SQLite** (`wisteria_v2`, schema version 5) with 18 tables defined in `lib/core/database/tables.dart` and idempotent query indexes created in `WisteriaDatabase.migration.beforeOpen`.

### Schema Migration History

| Schema Version | Change |
| --- | --- |
| 1 | Initial core clinical, examination, model, review, report, and sync schema. |
| 2 | Added `email`, `document_path`, and `document_file_name` columns to `doctor_profiles`. |
| 3 | Added `gender` column to `patients`. |
| 4 | Added `date_of_birth` column to `patients`. |
| 5 | Added `medical_documents` table for imported document metadata, OCR text, extraction JSON, and verification state. |

### Performance Indexes (`beforeOpen`)

Indexes are created idempotently on:

- `examinations (patient_id, examination_date DESC, id DESC)`
- `medical_images (examination_id, clinical_date, id)`
- `model_runs (examination_id, execution_timestamp DESC, id DESC)`
- `model_run_results (model_run_id)`
- `model_findings (model_run_result_id, label, id)`
- `doctor_reviews (examination_id, reviewed_at DESC, id DESC)`
- `final_reports (examination_id, generated_at DESC, id DESC)`
- `medical_documents (patient_id, clinical_date DESC, imported_at DESC)`
- `previous_medical_informations (patient_id)`
- `previous_medications (patient_id)`
- `previous_test_results (patient_id)`

### Local Database and File Storage Architecture

```mermaid
flowchart TD
    APP["Wisteria Application"] --> DB[("SQLite Database: wisteria_v2 (Schema v5)")]
    APP --> SUPP["OS Application Support Directory"]

    subgraph DB_TABLES["Core Table Groups (18 Tables)"]
        T1["DoctorProfiles"]
        T2["Patients & Prior History (Conditions, Medications, Tests)"]
        T3["MedicalDocuments (unique: patient_id + checksum)"]
        T4["Examinations & MedicalImages"]
        T5["MedicalModels, ModelVersions, ModelRuns, ModelRunResults, ModelFindings"]
        T6["AiAnalyses & Evidence Snapshots"]
        T7["DoctorReviews, FinalReports & SyncItems"]
    end

    DB --> DB_TABLES

    subgraph FILES["Managed Local File Layout"]
        F1["Wisteria/patients/<patient-id>/examinations/<exam-id>/images/<uuid>.<ext>"]
        F2["Wisteria/patients/<encoded-patient-id>/documents/<doc-id>/original.<ext>"]
        F3["Wisteria/doctor/documents/<filename>.pdf"]
        F4["wischat_*.json / wischat_*.txt / theme_mode.txt"]
    end

    SUPP --> FILES
    T3 -.->|"file_path + SHA-256"| F2
    T4 -.->|"file_path"| F1
    T1 -.->|"document_path"| F3
```

Backup note: back up both the `wisteria_v2` SQLite database file and the `Wisteria/` subdirectory inside the application support directory so managed images and source documents remain consistent with database records.

---

## 15. Privacy and Security

Wisteria is built around local-first data handling:

- **Local Data Storage**: Patient profiles, examinations, reviews, model runs, and document metadata reside in the local SQLite database (`wisteria_v2`). Managed medical images, imported PDFs/images, doctor attachments, theme preferences, and WisChat files reside in the operating system's application support directory.
- **On-Device Inference and OCR**: All five medical imaging ONNX models and both PP-OCRv6 OCR models execute entirely offline inside the application process or local Dart isolates.
- **Verified Network Endpoints**:
  - Runtime: `OllamaService` communicates solely with the configured local Ollama instance (default `http://localhost:11434`). Clinical extraction and insight requests explicitly enforce loopback hosts (`localhost`, `127.0.0.1`, `::1`), reject cloud-tagged models, disable redirects, and bypass system proxies.
  - Build time only: `tool/setup_windows_ocr.ps1` downloads OpenCV 4.12.0 from GitHub Releases if not present locally and verifies its SHA-256 checksum prior to extraction.
  - No telemetry, analytics SDKs, crash reporting services, or remote document URLs are present in the application source.
- **Document Integrity & Safeguards**: Imported documents are deduplicated and verified via SHA-256 checksums before marking as verified. Documents cited in saved `evidence` records cannot be deleted from the UI.
- **Security Boundaries (No Unsupported Claims)**: Wisteria does **not** currently implement application-level database or file encryption at rest, multi-user authentication, role-based access control, audit-log signing, or external compliance certifications (such as HIPAA, GDPR certification, ISO 13485, or FDA/CE medical device approval). Workstation operators must rely on operating system access controls, full-disk encryption, and secure backup handling, and should avoid placing real patient data in development or testing environments.

For full details on information handling, see the bundled [Wisteria Privacy Policy (PDF)](assets/policy/Wisteria_Privacy_Policy.pdf), which is also viewable offline inside the application under **Settings > Privacy & Legal > Privacy Policy**.

---

## 16. Technology Stack

| Technology | Version / Package | Purpose |
| --- | --- | --- |
| Flutter & Dart | Dart SDK `^3.12.1` | Cross-platform desktop UI framework and language |
| Drift & `drift_flutter` | `^2.35.0` / `^0.3.1` | Typed SQLite ORM, migrations, and reactive streams |
| `flutter_onnxruntime` | `^1.8.5` | Local ONNX model inference for medical imaging |
| `pp_ocr` | `^0.5.5` | Offline PaddleOCR PP-OCRv6 inference on Windows (with OpenCV 4.12.0) |
| `pdfrx` | `^2.4.8` | Native PDFium-backed PDF viewing, page rasterization, and text extraction |
| `image` | `^4.10.1` | Image decoding, resizing, and tensor preprocessing |
| `crypto` | `^3.0.7` | SHA-256 checksum calculation for models and documents |
| `file_picker` | `^13.1.0` | Local file selection dialogs for images and PDFs |
| `path_provider` & `path` | `^2.1.6` / `^1.9.1` | Platform application support storage paths |
| `uuid` | `^4.6.0` | Unique identifier generation for entities and managed files |
| `flutter_markdown` | `^0.7.7+1` | Markdown rendering for WisChat assistant responses |
| `flutter_svg` | `^2.3.0` | SVG asset rendering support |
| `cupertino_icons` | `^1.0.8` | Supplementary icon set |
| Ollama (external local service) | `http://localhost:11434` (`gemma3:4b`) | Optional local LLM for WisChat, structured extraction, and insights |
| `drift_dev` & `build_runner` | `^2.35.0` / `^2.15.1` | Dev-time Drift code generation |

---

## 17. Project Directory Structure

```text
wisteria/
├── android/                               # Android platform project files
├── ios/                                   # iOS platform project files
├── linux/                                 # Linux desktop project files
├── macos/                                 # macOS desktop project files
├── web/                                   # Web project files
├── windows/                               # Windows desktop runner and CMake config
├── tool/
│   └── setup_windows_ocr.ps1              # Build-time OpenCV 4.12.0 setup script
├── assets/
│   ├── wisteria_banner.png                # README header banner
│   ├── images/                            # Dashboard and workspace card artwork
│   ├── logo/
│   │   └── logo.png
│   ├── models/
│   │   ├── pneumonia_resnet18.onnx        # Chest X-ray model
│   │   ├── brain_tumor_resnet18.onnx      # Brain MRI model
│   │   ├── dr_resnet18.onnx               # Diabetic retinopathy fundus model
│   │   ├── wisteria_skin_resnet18_v5.onnx # Experimental skin lesion model
│   │   ├── wisteria_mura_densenet121_v1.onnx # Experimental MURA X-ray model
│   │   ├── evaluation_report.json         # DR ResNet-18 test evaluation report
│   │   └── *.ipynb                        # Model training notebooks
│   ├── ocr/
│   │   ├── det.onnx                       # PP-OCRv6 detection model
│   │   ├── inference.onnx                 # PP-OCRv6 recognition model
│   │   ├── ppocr_v6_dict.txt              # Character dictionary (18,709 lines)
│   │   ├── LICENSE.txt                    # Apache 2.0 license
│   │   └── NOTICE.txt                     # Asset provenance and SHA-256 hashes
│   └── policy/
│       └── Wisteria_Privacy_Policy.pdf    # Bundled offline Privacy Policy
├── lib/
│   ├── main.dart                          # Entry point, theme init, model catalog sync
│   ├── app_shell.dart                     # Application shell wrapper
│   ├── core/
│   │   ├── database/
│   │   │   ├── database.dart              # WisteriaDatabase, migrations, indexes
│   │   │   ├── database.g.dart            # Generated Drift database code
│   │   │   ├── tables.dart                # 18 Drift table definitions
│   │   │   └── repositories/              # Scoped data access repositories
│   │   ├── models/
│   │   │   └── system_model_catalog.dart  # Authoritative ONNX model metadata
│   │   ├── services/
│   │   │   ├── onnx_inference_service.dart # ONNX preprocessing & inference
│   │   │   ├── mura_inference.dart        # MURA inference part file
│   │   │   ├── model_registry_service.dart # Startup catalog sync & checksum check
│   │   │   ├── document_extraction.dart   # PDF text extraction & PP-OCRv6 runner
│   │   │   ├── clinical_extraction.dart   # Grounded structured LLM fact extraction
│   │   │   ├── examination_context.dart   # Timeline builder & insight snapshots
│   │   │   └── ollama_service.dart        # Local Ollama HTTP client
│   │   ├── storage/
│   │   │   ├── medical_image_storage.dart # Managed exam image storage
│   │   │   └── doctor_document_storage.dart # Managed doctor PDF storage
│   │   └── theme/
│   │       └── wisteria_theme.dart        # Dark/light palettes & theme controller
│   └── features/
│       ├── workspace/                     # 3-panel shell, main/system panels, settings, Privacy Policy viewer
│       ├── patients/                      # Directory, registration, info, analytics, history, review, records
│       ├── examinations/                  # Create/view exams and HistoryInsightPanel
│       ├── models/                        # Model catalog and standalone inference test UI
│       ├── doctor/                        # Doctor profile and document viewer
│       ├── offline_model/                 # WisChat UI and WisChatStorage
│       └── shared/                        # Back button, page route, tooltip, placeholder
├── test/
│   ├── diabetic_retinopathy_model_test.dart
│   ├── examination_archive_test.dart
│   ├── medical_history_test.dart
│   ├── mura_model_test.dart
│   ├── offline_model_verification_test.dart
│   ├── patient_analytics_test.dart
│   ├── patient_gender_card_test.dart
│   ├── patient_tooltip_semantics_test.dart
│   ├── skin_lesion_model_test.dart
│   └── widget_test.dart
├── analysis_options.yaml
├── pubspec.yaml
├── pubspec.lock
├── LICENSE
└── README.md
```

---

## 18. Installation and Environment Setup

### Prerequisites (Windows Desktop)

- **Flutter SDK** compatible with Dart `^3.12.1`
- **Git**
- **Visual Studio 2022** with the **Desktop development with C++** workload

Optional (for WisChat, structured medical document extraction, and clinical insight drafts):

- **Ollama** installed locally
- Local model `gemma3:4b`

### Setup Steps

1. **Clone the repository**

   ```powershell
   git clone https://github.com/FazilPRaphi/Wisteria.git
   cd Wisteria
   ```

2. **Install Flutter packages**

   ```powershell
   flutter pub get
   ```

3. **Prepare Windows OCR build prerequisites (OpenCV 4.12.0)**

   ```powershell
   .\tool\setup_windows_ocr.ps1
   ```

   This script verifies OpenCV 4.12.0 under `.windows-deps`. If missing, it downloads the Windows archive and checks its SHA-256 checksum (`b753b14d880b9bc8d89d6acd3b665c040baec0211078435432fcae117db707af`) before extraction. For fully offline build setup, pre-place the archive at `.windows-deps/opencv-4.12.0-windows.exe` before running the script.

4. **Verify toolchain**

   ```powershell
   flutter doctor
   ```

5. **Run the application**

   ```powershell
   flutter run -d windows
   ```

   Wisteria includes default public Wisteria Cloud (Supabase) client configuration (`SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` only — never secret keys, `service_role` keys, database passwords, or credentials), so cloud features are available without external configuration files or `--dart-define` flags.

   Wisteria remains offline-first: internet connectivity is not required to launch or use an existing local workspace, and cloud synchronization is manual-only.

   **Optional configuration overrides (development / custom projects):**

   Developers can override the bundled defaults at build time using `--dart-define` or `--dart-define-from-file`:

   ```powershell
   # Copy config/supabase.example.json to config/supabase.local.json (gitignored)
   # and edit the public project URL and publishable key, then run:
   flutter run -d windows --dart-define-from-file=config/supabase.local.json
   ```

   Or override individual values:

   ```powershell
   flutter run -d windows --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
   ```

   If `SUPABASE_PUBLISHABLE_KEY` is omitted, a legacy `SUPABASE_ANON_KEY` passed via `--dart-define` is still honored as an override. `config/supabase.local.json` remains excluded in `.gitignore`.

6. **Optional: start local Ollama service**

   ```powershell
   ollama pull gemma3:4b
   ollama serve
   ```

   Ensure Ollama listens on `http://localhost:11434`.

### Regenerating Drift Code (Developers)

If `lib/core/database/tables.dart` or `lib/core/database/database.dart` schema definitions are modified:

```powershell
dart run build_runner build --delete-conflicting-outputs
```

---

## 19. Application Usage

1. **Navigating the Workspace**: Use the left/right edge buttons or keyboard arrow keys on the root workspace to switch between **Main Workspace**, **Doctor & System**, and **WisChat**.
2. **Managing Doctor Profile & Settings**: Open **Doctor & System > Doctor Profile** to configure clinician/clinic details and attach a PDF credential. Open **Settings** to toggle Dark/Light theme or select **Privacy & Legal > Privacy Policy** to read the bundled policy offline.
3. **Registering & Reviewing Patients**: Select **New Patient** to register a patient or **Registered Patients** to search and open a patient overview.
4. **Running Medical Examinations**: Open a patient and choose **New Examination**. Attach an image, select a compatible bundled ONNX model, run inference, review class probabilities, and record doctor notes and final conclusions.
5. **Importing & Verifying Medical Documents**: Open **Medical History & Trends** and click **Import Medical Document** (PDF, PNG, JPEG). Open any document to enter the dedicated **Document Review** sub-page, compare against the original source (`Compare source` or `View Original Document`), correct dates/facts, and click **Save Verified Record**.
6. **Viewing Timeline & Trends**: Switch to **Clinical Timeline** to inspect chronological verified documents and encounters. Switch to **Trends** to chart comparable verified numeric measurements recorded across at least two dates.
7. **Generating Draft Clinical Insights**: Within an examination's **HistoryInsightPanel**, choose a history lookback window (`2 Months`, `4 Months`, `6 Months`, `2 Years`), optionally check older verified documents, and generate a draft insight linked to immutable source snapshots.
8. **Reviewing Analytics & History**: Open **Patient Analytics** to inspect screening distribution and per-model confidence plots. Click **Examination History** or **View full history** to open the sortable, paginated examination table.
9. **Using WisChat**: Navigate to the **WisChat** panel with Ollama running locally to hold multi-turn conversations, render Markdown replies, and manage persistent local memories.

---

## 20. Testing

Run the full test suite:

```powershell
flutter test
```

Run static analysis:

```powershell
flutter analyze
```

Run targeted test suites:

```powershell
flutter test test/medical_history_test.dart
flutter test test/patient_analytics_test.dart
flutter test test/examination_archive_test.dart
flutter test test/patient_tooltip_semantics_test.dart
flutter test test/offline_model_verification_test.dart
flutter test test/diabetic_retinopathy_model_test.dart
flutter test test/skin_lesion_model_test.dart
flutter test test/mura_model_test.dart
flutter test test/patient_gender_card_test.dart
flutter test test/widget_test.dart
```

---

## 21. Current Limitations

- **Primary desktop focus**: OCR packaging (`tool/setup_windows_ocr.ps1`) and native PDF/ONNX testing are currently targeted at Windows desktop builds.
- **No at-rest encryption or authentication**: The SQLite database, managed files, and WisChat JSON files are stored unencrypted on disk with no user login system.
- **Synchronization unimplemented**: The `SyncItems` table and **Sync** navigation card are placeholders; no multi-workstation sync protocol exists.
- **Incomplete evaluation coverage**: Formal test evaluation metrics are committed only for Diabetic Retinopathy ResNet-18. Pneumonia, Brain Tumor, Skin Lesion, and MURA models require independent clinical validation before any clinical reliance.
- **External dependency for LLM features**: WisChat, structured clinical extraction, and examination insight generation require a separately installed local Ollama service with a pulled model (`gemma3:4b`).
- **Experimental model scopes**: Skin Lesion V5 and MURA DenseNet121 are experimental single-image classifiers; MURA does not localize or subtype abnormalities.

---

## 22. Future Development Roadmap

Planned items not yet implemented:

- Application-level encryption at rest for SQLite and managed medical files.
- Clinician authentication and local role-based access control.
- Complete multi-workstation synchronization implementing the `SyncItems` queue.
- Standardized clinical PDF report export templates.
- Formal evaluation reports and calibration documentation for all bundled ONNX imaging models.
- Configurable Ollama endpoint and model selection within the Settings interface.
- Expanded automated packaging and testing coverage for Linux and macOS desktop targets.

---

## 23. Contributors

Contributors based on repository commit history:

- **Fazil P Raphi**
- **Devananda R**
- **Abel Anish Varghese**
- **ANJANA PJ**

To contribute, create a feature branch, make focused edits, run `flutter analyze` and relevant tests, and submit a pull request without committing sensitive patient data, credentials, or secrets.

---

## 24. Medical Disclaimer

Wisteria is an academic and software-engineering prototype intended solely for research, educational, and software-testing purposes. It is **not** a certified medical device, has not received regulatory clearance, and must not be used for standalone diagnosis, triage, prescribing, or treatment decisions. All AI classifications, OCR extractions, trend charts, and LLM-generated draft insights may contain errors or omissions and must be independently verified against original clinical sources by a qualified healthcare professional.

---

## 25. License

This project is licensed under the **MIT License**. Copyright (c) 2025 FazilPRaphi. See [LICENSE](LICENSE) for full terms.

Third-party bundled OCR assets under `assets/ocr/` are distributed under the **Apache License 2.0**; see [assets/ocr/LICENSE.txt](assets/ocr/LICENSE.txt) and [assets/ocr/NOTICE.txt](assets/ocr/NOTICE.txt).
