# Change log – symptom NLP, 5-symptom limit, Random Forest, skin-image model

> Latest update (Random Forest only, Uttara Karnataka lexicon, voice evaluation): see `CHANGE_REPORT.md`. Logistic Regression, compared in the first update, has since been removed from the prediction pipeline.

Targeted change. Login, Google sign-in, chat history, dataset answers, Kannada / North-Karnataka answer style, Listen / TTS,
voice input, camera / upload, doctor recommendations and Google Maps links are kept as they were.
`kannada_nlp.py`, `dataset_service.py`, `auth.py`, the HTML templates, `nlp_random_forest.pkl` and
`dermatology_random_forest.pkl` (kept as fallback) are **unchanged** (`python scripts\check_nlp_unchanged.py` still passes).

## New files

| File | What it does |
|---|---|
| `backend/symptom_nlp.py` | Normalisation (incl. existing Uttara Karnataka rules), symptom extraction (dataset phrases → keyword patterns → generic words, negation, de-duplication), `validate_symptom_count()` (max 5), and `SymptomPreprocessor` – the same preprocessing inside the saved sklearn pipelines. |
| `backend/prediction_service.py` | Loads the trained models safely (missing / corrupt file, label mismatch → model marked unavailable, app keeps running) and returns predictions with model confidence only when supported. |
| `backend/data/nlp/symptom_keywords.tsv` | Hand-written free-text patterns: English, Kannada, romanised Kannada, code-mixed. |
| `backend/data/nlp/symptom_synonyms.csv`, `symptom_names.csv` | Hand-checked synonym merges (same symptom = one id) and readable names. |
| `backend/data/nlp/symptom_lexicon.json`, `dialect_mapping.csv`, `record_symptom_ids.json`, `lexicon_build_report.json` | Built by `scripts/build_symptom_lexicon.py` from the datasets (validated NK ↔ textbook Kannada ↔ English mapping). |
| `backend/data/processed/department_training_data.csv`, `skin_disease_training_data.csv`, `preprocessing_config.json` | De-duplicated, grouped training data and the preprocessing configuration. |
| `backend/models/department_random_forest.joblib`, `skin_disease_random_forest.joblib` (+ `*_metadata.json`, `*_final.json`; the first update also saved LR files, now in `archive_logistic_regression/`) | Trained pipelines; `*_final.json` names the model the app loads. |
| `scripts/build_symptom_lexicon.py` | Builds the symptom dictionary. |
| `scripts/train_symptom_models.py` | Dataset inspection, overlap check, de-duplication, grouped split, grid search, Random Forest evaluation, robustness checks, saving models. |
| `scripts/write_model_report.py` | Writes `evaluation/model_training/MODEL_EVALUATION_REPORT.md` from `results.json`. |
| `scripts/evaluate_symptom_extraction.py` | Extraction coverage + `evaluation/nlp_symptom_extraction/SUPPORTED_EXPRESSIONS_REPORT.md`. |
| `tests/test_symptom_pipeline.py`, `tests/free_text_cases.csv`, `tests/requirements-test.txt` | Automated tests (the 14 required cases and more) and the hand-written free-text sanity set. |
| `evaluation/model_training/*`, `evaluation/nlp_symptom_extraction/*`, `evaluation/test_results.txt` | Reports, metrics, test predictions, test output. |

## Changed files

| File | Change |
|---|---|
| `backend/app.py` | Loads the symptom extractor and the final models at start-up. `/api/chat`: extracts symptoms and enforces the 5-symptom limit **before** any answer or prediction (HTTP 422 `too_many_symptoms` / `no_symptoms`, nothing saved); adds `extracted_symptoms`, `symptom_count`, `transcript`, `model_prediction` to the response. `/api/status` and the start-up banner report lexicon and model status. The image route is unchanged (no symptom limit). |
| `frontend/static/script.js` | Shows recognised symptoms as chips and the trained-model prediction (+ confidence note) in the answer card; shows validation errors with the recognised symptoms and puts the text / voice transcript back in the input box. |
| `frontend/static/style.css` | Styles for the symptom chips, model-prediction box and validation error. |
| `backend/requirements.txt` | `scikit-learn>=1.8` (the models were trained with 1.8.0). |
| `README.md` | Flow, API and testing checklist updated; new section 9 (NLP, 5-symptom rule, models, PowerShell commands, limitations). |

## Skin-image model (MobileNetV2) – added in the second update

| File | What it does |
|---|---|
| `backend/skin_image_model.py` | NEW. Shared image preprocessing (224×224, MobileNetV2 scaling) and safe ONNX loading / prediction (missing, corrupt or label-mismatched model → unavailable, app falls back). |
| `scripts/prepare_skin_images.py` | NEW. Downloads DermNet + HAM10000 images from Hugging Face, removes duplicates / near-duplicates / conflicting labels, builds groups, balanced 70/15/15 split, manifest + report. |
| `scripts/train_skin_image_model.py` | NEW. MobileNetV2 transfer learning (frozen → fine-tuned), validation-based choice, test evaluation incl. the old Random Forest image model, ONNX export + parity check, report. |
| `scripts/requirements-image-training.txt` | NEW. TensorFlow, tf2onnx, pyarrow, ImageHash (training only). |
| `backend/models/skin_image_mobilenetv2.onnx`, `.keras`, `_metadata.json` | NEW. The trained model (ONNX for the app, Keras for re-training). |
| `backend/data/processed/skin_image_manifest.csv`, `skin_image_dataset_report.json` | NEW. Which public image is in which split, with source ids. |
| `evaluation/skin_image_model/` | NEW. `SKIN_IMAGE_MODEL_REPORT.md`, `results.json`, `test_predictions.csv`. |
| `backend/app.py` | `image_predict()` uses MobileNetV2 first and the old Random Forest only as a fallback; the analysis records which image model was used and its top 3; `/api/status` reports the image model. |
| `backend/requirements.txt` | `onnxruntime>=1.17`. |
| `tests/test_symptom_pipeline.py` | 5 more tests (image model loads / predicts, route uses it, missing / corrupt fallback, label mismatch, same preprocessing). |
| `.gitignore`, `README.md` (section 10) | Image data folders ignored; documentation and commands. |

## Not done (and why)

* **Skin images from Indian / rural patients:** none were available; the image model is trained on public research images (mostly lighter skin) – see its report.
* **Regional speech evaluation:** no Kannada / Uttara Karnataka recordings were available; speech recognition (browser Web Speech API) was not measured.
* **Accuracy in the 80–90 % range:** the measured accuracies are higher and are reported as measured, with the reasons (see the evaluation report).
