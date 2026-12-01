# Change report – Random Forest only, Uttara Karnataka Kannada lexicon, voice and image checks

**Base:** the uploaded `ArogyaSathi_v2_answers_and_nlp_eval_1.zip` is byte-identical to the original project, so this update
was applied to the previous working version (original + symptom NLP + 5-symptom limit + MobileNetV2). That version is the
backup (`ArogyaSathi_v4_with_skin_image_model.zip`); the uploaded original is untouched. Each model was trained and
tested before being switched on. Final state: **74 of 74 automated tests pass** (`evaluation/test_results.txt`).

## 1. Files changed

| File | Change |
|---|---|
| `backend/app.py` | `/api/chat`: returns `original_input`, `normalized_text`; clear `empty_transcript` error for empty voice input; `ambiguous_symptom` clarification (HTTP 422, no prediction); Random Forest prediction withheld when no recognised symptom is in the model's trained vocabulary. Image route: explicit uncertainty message below 60 % confidence (`image_notice`, `image_uncertain`). |
| `backend/symptom_nlp.py` | Dialect normalisation rules (applied before the existing `kannada_nlp` rules), fuzzy matching with thresholds (0.85 Kannada / 0.90 English) and ambiguity detection, negation checked after the whole Kannada word (fixed: `ನನಗೆ ಕಾಲು ನೋವು ಇಲ್ಲ` was counted as positive), validation status per symptom, optional symptom-name gloss for the model's text features. |
| `scripts/build_symptom_lexicon.py` | Canonical IDs from the ArogyaSathi_5000 file (crosswalk), 5000-file terms as candidate entries, normalisation rules embedded in the lexicon, writes `dialect_lexicon.csv` + `dialect_lexicon_variants.csv`. |
| `scripts/train_symptom_models.py` | **Random Forest only** (Logistic Regression import, grid and selection removed); grid also chooses word vs character TF-IDF and the symptom-name gloss; saves the model's symptom vocabulary. |
| `scripts/write_model_report.py`, `scripts/evaluate_symptom_extraction.py` | Random-Forest-only report; ArogyaSathi_5000 evaluation (before / after, held-out terms, negation). |
| `scripts/train_skin_image_model.py` | Model checkpoints, `training_history.csv`, `training_config.json` (exported for the shipped model; it was not retrained). |
| `frontend/static/script.js` | Shows the clarification message, the "no model prediction for these symptoms" note and the image uncertainty banner. |
| `tests/test_symptom_pipeline.py`, `tests/free_text_cases.csv` | Updated for Random Forest and the dataset IDs; 7 new free-text cases (dialect, typo, negation, unrelated). |
| `README.md` (section 11), `CHANGES_SYMPTOM_MODELS.md`, `PROJECT_STRUCTURE.txt` | Documentation, exact PowerShell commands. |
| `backend/models/department_final.json`, `skin_disease_final.json` | Now point to the Random Forest models. |

## 2. Files added

`backend/data/ArogyaSathi_5000_Kannada_Uttara_Karnataka_Symptom_Texts.csv` · `backend/data/nlp/symptom_id_crosswalk.csv`,
`dialect_normalization_rules.csv`, `dialect_lexicon.csv`, `dialect_lexicon_variants.csv` · `scripts/validate_datasets.py`,
`scripts/evaluate_voice.py` · `voice_eval/README.md`, `voice_eval/manifest_template.csv` ·
`tests/test_regression_master.py` · `backend/models/archive_logistic_regression/` (old LR files, not loaded) ·
`evaluation/dataset_validation/`, `evaluation/model_training/previous_run_lr_vs_rf/`,
`evaluation/nlp_symptom_extraction/baseline_previous_version_5000.json`, `negation_check_5000_terms.csv`,
`dataset_5000_misses.csv`, `evaluation/skin_image_model/training_history.csv`, `training_config.json` · this report.

## 3. Features preserved (tested)

Login / registration / logout, per-user chat history, Kannada and North-Karnataka answer text, Listen / TTS, doctor and
hospital recommendations with Google Maps links, dataset answer engine and its department hint (`nlp_random_forest.pkl`,
`kannada_nlp.py` – `check_nlp_unchanged.py` still reports *identical*), 5-symptom limit for text and voice, skin-photo
route (MobileNetV2 with Random-Forest fallback), all existing Flask endpoints and response fields.

## 4. Models

| Model | Status | Test result (held-out, grouped split) |
|---|---|---|
| Random Forest – department (4 classes) | trained, tested, **active** | accuracy **99.41 %**, macro precision 99.41 %, macro recall 99.41 %, macro F1 **99.41 %** (1,179 texts) |
| Random Forest – skin disease from text (20 classes) | trained, tested, **active** | accuracy **93.82 %**, macro precision 95.42 %, macro recall 93.84 %, macro F1 **93.74 %** (518 texts); confidence not shown (calibration error 0.34) |
| MobileNetV2 – skin image (10 classes) | trained earlier, reloaded + inference tested, **active** | accuracy **62.83 %**, macro F1 63.12 %, top-3 92.13 % (1,461 images) |
| Logistic Regression | **removed** from the pipeline (archived) | previous run: 99.75 % / 95.94 % – Random Forest is now within 1 and 2 points |

Department accuracy is high because the data is synthetic and template-built (healthcare-category accuracy, not disease
accuracy and not clinical accuracy). Harder checks: unseen symptom types 96.08 % (records whose symptoms are all unseen:
74.52 %); a different source file (dermatology dataset) routed to Dermatology 93.17 %.
Data after de-duplication: department 6,000 → 5,902 texts; skin disease 4,000 → 2,548 texts.

**Uttara Karnataka understanding (ArogyaSathi_5000, 2,135 regional texts):** labelled symptom found 33.68 % before →
**98.13 %** now (in-vocabulary). With the file's own terms removed for 10 symptom IDs (held-out terms): 40.4 % regional,
60.0 % standard Kannada, 59.0 % English – the realistic figure for wording the dictionary has never seen. Negation:
1 of 144 negated sentences wrongly positive (a double negative). Remaining misses come from the file itself: ಸುಸ್ತು
is labelled both *weakness* and *fatigue*, ಚಳಿ ಆಗ್ತೈತಿ both *chills* and *feeling cold*.

## 5. Tests

74 passed, 0 failed (`python -m pytest tests -v`, scikit-learn 1.8.0; also 74 passed with scikit-learn 1.9.1). The 20
requested cases are in `tests/test_regression_master.py` (m01–m20) plus the earlier suite.

## 6. Remaining limitations

* **Voice:** no Kannada / Uttara Karnataka recordings were available, so word / character error rates were **not
  measured**. `scripts/evaluate_voice.py` computes them as soon as real, hand-transcribed recordings are added
  (`voice_eval/README.md`). The browser recogniser supporting standard Kannada does not prove dialect accuracy.
* **Dialect terms are not native-speaker verified:** every ArogyaSathi_5000 row is flagged for review; statuses in the
  lexicon say so.
* **No disease labels for most symptoms:** only skin conditions have individual-disease labels; ArogyaSathi_5000 has none,
  so it was not used as classifier training data. Symptoms outside the Random Forest's vocabulary (e.g. tooth pain,
  knee pain) get advice and doctors but no model prediction.
* **Skin images:** public research photos (mostly lighter skin; malignant classes are dermoscope images), 62.8 % accuracy –
  a screening aid only; images are not shipped (licences) and are rebuilt with `prepare_skin_images.py --download`.
* All accuracy figures come from synthetic or research datasets, not from patients in Vijayapura.

---

## Update: strict evaluation of the Random Forest department model

**Changed:** `backend/symptom_nlp.py` (two optional evaluation settings in `SymptomPreprocessor`: `drop_phrase_sources`,
`use_dialect_rules`; defaults unchanged, stable version tags), `scripts/write_model_report.py` (link to the strict
report), `README.md` (section 12).
**Added:** `scripts/evaluate_department_strict.py`, `tests/test_department_strict_eval.py`,
`evaluation/department_strict/` (report, results.json, test / validation / independent predictions, split manifest,
symptom families, seed sensitivity, dataset-generation analysis, run log).
**Not changed:** deployed models (`backend/models/*`), Flask routes, model loading, frontend, skin-image model.

| Evaluation | Test texts | Accuracy | Macro F1 |
|---|---:|---:|---:|
| Existing split (deployed model; phrases shared with training) | 1,179 | 99.41 % | 99.41 % |
| Strict symptom-disjoint, seed 42 (tuned by symptom-disjoint CV on training data, scored once) | 258 | 88.37 % | 88.58 % |
| Strict, all 6 split seeds | 241–415 | 80.08–91.18 % (mean 86.72 %) | mean 86.82 % |
| ArogyaSathi_5000, derived labels, fully independent dictionary | 4,400 | 96.32 % | 90.70 % |

Tests: 84 passed (`evaluation/test_results.txt`).
