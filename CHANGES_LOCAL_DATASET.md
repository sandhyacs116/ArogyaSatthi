# Change log – external AI API replaced by local dataset retrieval

Targeted backend replacement. Frameworks, routes, login, chat history, Kannada NLP, microphone, Listen/TTS,
language selector, styling and doctor recommendations are kept.

## Changed

| File | Change |
|---|---|
| `backend/dataset_service.py` | **New.** Loads and validates the two supplied CSVs (relative paths), indexes all 4,000 records, matches symptoms (exact → normalised → similarity → partial → none), picks the stored answer column for English / textbook Kannada / North-Karnataka Kannada, adds the short framing sentences, flags warning signs. |
| `backend/app.py` | `analyse_symptoms()` and the image route call the dataset service instead of `ai_service`. Response JSON keeps every existing field; adds `possible_causes*`, `match_type`, `similarity`, `matched_record`, `kannada_style`, `analysis.retrieval`. `/api/status` and the start-up banner report dataset loading. Image route: maps the local image model's class to the dataset's `disease_label`, accepts optional typed symptoms, handles a missing model honestly. |
| `backend/ai_service.py` | **Removed** (external Claude/OpenAI/Gemini/Groq client). |
| `backend/data/ArogyaSathi_Text_2000_Symptom_Specific_Outputs.csv`, `…Dermatology_Image_2000…csv` | **Added** – the supplied datasets, unchanged. |
| `backend/data/retrieval_config.json` | **New.** Weights + thresholds calibrated on validation data. |
| `frontend/static/script.js` | One additive change in `analyzeImage()`: text typed in the box before choosing a photo is sent with it (`text` form field) and shown in the user bubble. No other frontend change. |
| `scripts/evaluate_retrieval.py`, `scripts/check_nlp_unchanged.py`, `evaluation/` | **New.** Evaluation, calibration, NLP regression check, report. |
| `.env.example`, `run_project.*`, `backend/requirements.txt`, `README.md`, `PROJECT_STRUCTURE.txt` | AI-key instructions removed; dataset settings documented. |

## Not changed (verified)

`kannada_nlp.py`, `nlp_random_forest.pkl`, `dermatology_random_forest.pkl` are byte-identical to the original;
`route_department()` and its keyword rules are unchanged; `scripts/check_nlp_unchanged.py` reproduces
identical `analyse()`, `detect_language()` and department predictions for all 10,006 test inputs.
`auth.py`, `index.html`, `login.html`, `style.css`, `auth.js`, the doctor CSV and the database schema are unchanged.

## Decisions worth knowing

* **Kannada style.** The UI has a single English ↔ ಕನ್ನಡ selector, so no new selector was added. In Kannada mode the
  answer mirrors the user's own Kannada (North-Karnataka forms → North-Karnataka answer, standard → textbook).
  Force one style with `KANNADA_OUTPUT_STYLE=north_karnataka` or `textbook` in `.env`.
* **Dermatology records matched from typed text.** Their stored first sentence says an image-screening label was
  produced. When no photo was analysed, that one sentence is replaced by “No photo was analysed here; … the closest
  dataset record is labelled …”. The rest of the stored answer is unchanged.
* **Photo-only answers** leave out the matched record's own symptom description (it describes a different person).
* **Multi-symptom sentences with no matching combination** in the dataset are answered as *partial*; the existing
  local department prediction decides which part leads, and the answer names the other part.
* **Out-of-scope topics** (teeth, knees, pregnancy, blood pressure, bites …) that appear nowhere in the dataset's inputs
  get the “no sufficiently close match” message (or a partial answer for the covered part). The term list is checked
  against the dataset at start-up, so a covered topic can never be blocked.
* **Fixed framing sentences in Kannada** (close/weak/partial notices, “no match”, “no photo analysed”) were written for
  this change. The North-Karnataka versions use light regional forms (ಐತಿ, ಹಂಗಾಗಿ, ಹೇಳ್ರಿ); please have a native
  speaker review them – they are in `LEADS`, `DERM_TEXT_LEAD`, `OTHER_PART`, `UNCOVERED_PART`, `NO_MATCH` at the top
  of `backend/dataset_service.py`.

---

# Update 2 – answers start with possible causes; 1–5 symptom NLP evaluation

## Answer format (user-facing text only)

| File | Change |
|---|---|
| `backend/dataset_service.py` | `render()` no longer adds the close / weak / partial dataset-matching sentences; the answer starts with the stored possible-causes sentence. Dermatology records matched from typed text start at their stored causes sentence (North-Karnataka: built from `possible_causes_kannada`). Partial-match notes moved to the END as next steps without dataset wording (“You also mentioned …”, “This guidance does not cover …”). The image-confidence sentence was removed from the answer (confidence stays in the payload, `image_uncertain` flag added to debug data). The “no match” message no longer mentions the dataset. |
| `backend/app.py` | `SHOW_MATCH_DETAILS` now defaults to **off** (the debug line under answers); the “dataset has no record for this image label” notice is shown only when it is on. |
| `.env.example` | `SHOW_MATCH_DETAILS=0`. |

Unchanged: datasets, matching algorithm, thresholds, retrieval evaluation, Kannada NLP, microphone, speech, TTS, language
selector, UI files, API routes. `match_type`, `similarity`, `matched_record`, `analysis.retrieval` and server logging remain.

## NLP evaluation for 1–5 symptoms (new files only)

`scripts/prepare_nlp_1_to_5_testset.py`, `scripts/evaluate_nlp_1_to_5_symptoms.py`, `scripts/requirements-eval.txt`,
`evaluation/nlp_1_to_5/*`. The production model is only read; experimental models exist in memory during the run.
