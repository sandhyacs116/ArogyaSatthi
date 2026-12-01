# ArogyaSathi AI — Preliminary Health Assistant (Vijayapura)

Flask + SQLite web app. Users log in (Google or email/password), describe symptoms in English,
standard Kannada, Uttara Karnataka (North Karnataka) Kannada, Kannada in English letters, or mixed
Kannada + English — by typing, by voice, or with a skin photo — and get:

1. a **single paragraph answer taken from the local ArogyaSathi symptom dataset** (possible causes, which
   specialist, what to do, basic safe advice, caution),
2. a **🔊 Listen** button directly under that paragraph (Kannada voice for Kannada, English voice for English),
3. the **recommended department**, and
4. **real doctors from `backend/data/vijayapura_doctors_hospitals.csv`** with **📍 View on Google Maps**.

**No AI API, no API key and no internet connection are needed to generate answers.** Every answer is a stored
response from the two supplied datasets (4,000 records), found with a local matching method (section 5).

Every conversation is saved per user in SQLite (chat history, New chat, delete).

> Academic screening project — not a medical diagnosis. Always consult a qualified doctor.

---

## 1. Quick start (Windows PowerShell)

```powershell
cd C:\path\to\Healthcare_ArogyaSathi_2000_Skin_Diseases_FIXED
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r backend\requirements.txt
copy .env.example .env      # optional: Google login, SMTP, answer settings - no API key needed
python backend\app.py
```

Mac / Linux:

```bash
cd Healthcare_ArogyaSathi_2000_Skin_Diseases_FIXED
python3 -m venv venv && source venv/bin/activate
pip install -r backend/requirements.txt
cp .env.example .env
python backend/app.py
```

Or just double-click **`run_project.bat`** (Windows) / run **`./run_project.sh`** (Mac/Linux).

Open **http://localhost:5000/** → you are sent to the login page → *Create account* → you're in.

The console shows the answer engine and how many dataset records were loaded:

```
Answer engine: local dataset (no AI API, no API key, works offline)
Dataset records loaded: 4000 (text 2000, dermatology 2000)
Match thresholds: {'accept_threshold': 0.545, 'strong_threshold': 0.662, ...} from backend/data/retrieval_config.json
```

An existing `.env` from the earlier AI version keeps working: the old `AI_API_KEY` / `AI_PROVIDER` / `AI_MODEL`
lines are simply ignored and can be deleted.

---

## 2. Configuration (`.env` — never in the frontend)

All settings go in **`.env`** in the project root (copy it from `.env.example`). `.env` is in `.gitignore`.

| What | Variable | Notes |
|---|---|---|
| **Kannada answer style** | `KANNADA_OUTPUT_STYLE=` | `auto` (default) mirrors the user: North-Karnataka forms in → North-Karnataka answer, standard Kannada in → textbook answer. Or force `north_karnataka` / `textbook`. |
| Style without Kannada input | `KANNADA_STYLE_FALLBACK=` | Used in `auto` mode when the user types English with ಕನ್ನಡ selected. Default `textbook`. |
| Match thresholds (optional) | `MATCH_ACCEPT_THRESHOLD`, `MATCH_STRONG_THRESHOLD`, `MATCH_PARTIAL_THRESHOLD` | Override `backend/data/retrieval_config.json` (calibrated on validation data — see section 5.4). |
| Match details (debug) | `SHOW_MATCH_DETAILS=0` | `1` shows a debug line “match type · record # · similarity · department” under each answer. Off by default; the same data is always in the response (`match_type`, `similarity`, `matched_record`, `analysis.retrieval`) and in the server log. |
| Image uncertainty | `IMAGE_UNCERTAIN_BELOW=60` | Image-model confidence (%) below which a photo result is flagged `image_uncertain` in the debug data. |
| **Session secret** | `FLASK_SECRET_KEY=` | `python -c "import secrets; print(secrets.token_hex(32))"`. If empty, one is generated into `backend/instance/secret_key` (git-ignored). |
| **Google OAuth** | `GOOGLE_CLIENT_ID=`, `GOOGLE_CLIENT_SECRET=` | See section 4. Leave empty to hide Google login (button shows disabled). |
| Public address (optional) | `PUBLIC_BASE_URL=` | e.g. `http://localhost:5000`. Fixes the Google redirect URI and reset-email links. |
| **Reset e-mails** | `SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `SMTP_FROM` | Gmail: `smtp.gmail.com`, `587`, a Google **App password**. If empty, the reset link is printed in the **server console** (development only). |
| HTTPS (production) | `SESSION_COOKIE_SECURE=1` | Only when served over HTTPS. |

A request can also choose the Kannada style directly: `POST /api/chat` with `"kannada_style": "north_karnataka"`
or `"textbook"` (optional field; the UI does not send it, so `auto` applies).

---

## 3. Database setup / migration

Nothing to do manually — on start the app runs a **safe, idempotent migration** of `backend/arogyasathi.db`
(tables are created only if missing, columns added only if missing; existing data is kept).

To run it explicitly and see the tables:

```powershell
python scripts\init_db.py
```

| Table | Purpose |
|---|---|
| `users` | id, name, email (unique), password_hash (scrypt), auth_provider (`email` / `google` / `email+google`), google_id, created_at, last_login_at |
| `user_sessions` | SHA-256 hash of each login token, user_id, expiry — deleted on logout (server-side logout) |
| `password_resets` | SHA-256 hash of reset tokens, 30-minute expiry, single use |
| `conversations` | existing table **+ new `user_id` column** — every conversation belongs to one user |
| `messages` | existing table (id, conversation_id, role, content, payload = metadata, created_at) |
| `history` | existing flat log, still written; API access is filtered by the owner's conversations |

**Old history (before login existed)** has no owner, so nobody sees it. To give it to your account:

```powershell
python scripts\assign_legacy_history.py your@email.com
```

---

## 4. Google login setup (exact steps)

1. Go to **https://console.cloud.google.com/** → create/select a project.
2. **APIs & Services → OAuth consent screen** → *External* → app name “ArogyaSathi AI”, your support e-mail →
   scopes: `openid`, `email`, `profile` → while in *Testing*, add your Gmail address(es) under **Test users**.
3. **APIs & Services → Credentials → Create credentials → OAuth client ID → Web application**.
4. **Authorized redirect URIs** — add exactly:
   ```
   http://localhost:5000/auth/google/callback
   http://127.0.0.1:5000/auth/google/callback
   ```
   For a deployed site also add `https://YOUR-DOMAIN/auth/google/callback`.
   (Authorized JavaScript origins are not needed — the OAuth flow runs on the server.)
5. Copy the **Client ID** and **Client secret** into `.env`:
   ```
   GOOGLE_CLIENT_ID=1234567890-abc.apps.googleusercontent.com
   GOOGLE_CLIENT_SECRET=GOCSPX-...
   PUBLIC_BASE_URL=http://localhost:5000
   ```
6. Restart `python backend\app.py` and open **http://localhost:5000** (use the same host you set in
   `PUBLIC_BASE_URL`; `localhost` and `127.0.0.1` are different sites to the browser).

Flow: *Continue with Google* → `/auth/google` → Google → `/auth/google/callback` (Authlib checks state, nonce
and the ID token) → server session → ArogyaSathi home. If a Google account's **verified** e-mail matches an
existing e-mail/password account, the two are linked.

---

## 5. How answers are produced (local dataset retrieval)

### 5.1 Data

| File | Records | Used for |
|---|---|---|
| `backend/data/ArogyaSathi_Text_2000_Symptom_Specific_Outputs.csv` | 2,000 | General Medicine, ENT, Dermatology, Ophthalmology symptom answers in English, textbook Kannada and North-Karnataka Kannada |
| `backend/data/ArogyaSathi_Dermatology_Image_2000_Symptom_Specific_Outputs.csv` | 2,000 | 20 skin-condition labels; answers for typed skin symptoms and for the label predicted by the local image model |

Both files are loaded with paths relative to the project. On start the app validates the columns and reports
rows read / indexed / invalid / duplicate (`GET /api/status`, and in full in `evaluation/EVALUATION_REPORT.md`).

### 5.2 Symptom flow

```
Login → Home → New chat → symptoms (text / voice transcript)
  → Flask /api/chat (login required)
  → symptom_nlp.py  NEW: normalise (Uttara Karnataka → standard Kannada) → extract the recognised symptoms
        → BACKEND RULE: 1-5 unique symptoms = continue;  0 or 6+ = HTTP 422 with a clear message, NO prediction
          (section 9)
  → kannada_nlp.py (unchanged): language detection + North-Karnataka normalisation + symptom concepts
  → existing keyword rules + nlp_random_forest.pkl (unchanged): local department prediction
  → dataset_service.py: find the closest dataset record
        1. exact       same words as a stored input (ignoring case / spaces)
        2. normalized  same after punctuation removal + kannada_nlp.normalize()  (e.g. ಬರ್ತದ → ಬರುತ್ತಿದೆ)
        3. similarity  character n-gram TF-IDF + word TF-IDF + kannada_nlp concepts (works across English,
                       Kannada, romanised Kannada and code-mixed text); filler words such as "I have",
                       ನನಗೆ, ತುಂಬಾ are ignored
                       score ≥ strong threshold → "close";  accept ≤ score < strong → "weak – uncertain"
        4. partial     a multi-symptom sentence whose parts match different departments, or that mentions
                       something the dataset does not cover (teeth, knees, pregnancy, BP, bites …): the covered
                       part is answered and the user is told which part is not covered
        5. none        safe "no sufficiently close match" message in the selected language
  → stored output column for the selected language (English / textbook Kannada / North-Karnataka Kannada)
  → department mapped to the doctor CSV → doctor lookup + Google Maps links
  → Random Forest department model (+ Random Forest skin-disease text model for skin symptoms)  (sections 9, 11)
  → saved to SQLite under the user's conversation → UI: paragraph → 🔊 Listen → department →
    recognised symptoms → model prediction → doctor cards
```

- **The answer starts directly with the possible causes** (then associated symptoms / precautions, the department
  and next steps, and urgent warning signs) — this is the dataset's stored response. The answer never talks about
  the dataset, matching or similarity scores; match type and score stay in the debug data and server log.
- **Nothing is translated.** Kannada answers come from the dataset's Kannada columns; if a record had no answer in
  the selected language, a clear message is shown instead of substituting English.
- **Match details for debugging:** every response carries `match_type` (exact / normalized / close / weak / partial /
  none), `similarity`, `matched_record` and `analysis.retrieval`; set `SHOW_MATCH_DETAILS=1` to also show them under
  answers. Matches are logged on the server.
- **Warning signs** (chest pain, difficulty breathing, fainting, confusion, heavy bleeding, sudden vision loss …,
  in English, Kannada and romanised Kannada) show the existing red emergency banner.
- **Dermatology records matched from typed text** start at the stored possible-causes sentence (their stored first
  sentence describes an image result that did not happen, so it is skipped; the North-Karnataka version, which has no
  causes sentence, gets one built from the record's `possible_causes_kannada`). If several skin labels match about
  equally, the answer adds “Similar symptoms can also occur with …”.
- **Combinations not in the dataset**, e.g. “My ear is hurting and I have fever” (no record has ear pain *and*
  fever): the answer covers one part and ends with a next step for the other (“You also mentioned “I have fever”,
  which is usually assessed in General Medicine …”). The existing local department prediction (`route_department`)
  decides only which part leads — here ENT. Uncovered topics (teeth, knees …) end with “This guidance does not cover …”.
- If the dataset cannot be loaded, the app still starts; chat answers then say so safely, and login, history,
  voice and Listen keep working.

### 5.3 Kannada / English

- The top-right **English ↔ ಕನ್ನಡ** selector is unchanged. Kannada selected → Kannada answer. English selected but the
  user writes Kannada (script or English letters) → Kannada answer. Otherwise English.
- Kannada answers use `output_north_karnataka_kannada` / `expected_output_north_karnataka_kannada` or the textbook
  columns. `KANNADA_OUTPUT_STYLE=auto` mirrors the user: if `kannada_nlp` finds North-Karnataka / colloquial forms
  (ಐತಿ, ಬರ್ತದ, ನೋವಾಗ್ತಿದೆ …) or the text is closer to a record's North-Karnataka input, the North-Karnataka answer is
  used, otherwise the textbook answer. Regional answers are never replaced by textbook Kannada automatically.
- The department is shown in Kannada from the dataset (`recommended_department_kannada`, e.g. ಕಿವಿ-ಮೂಗು-ಗಂಟಲು (ENT) ವಿಭಾಗ).

### 5.4 Thresholds and evaluation

`backend/data/retrieval_config.json` holds the weights and thresholds. They were chosen on a **validation split**
and reported on a separate **test split** by:

```powershell
python scripts\evaluate_retrieval.py                  # evaluate with the current settings
python scripts\evaluate_retrieval.py --write-config   # re-calibrate on validation data, then evaluate
python scripts\check_nlp_unchanged.py                 # proves kannada_nlp + department prediction are unchanged
```

Results: **`evaluation/EVALUATION_REPORT.md`** (also `results.json` and `test_predictions.csv`). The held-out
numbers measure generalisation within this synthetic dataset — not accuracy on real patients' free text, and not
clinical accuracy.

### 5.4b NLP evaluation by number of symptoms (1–5), TP / TN / FP / FN

Evaluates the **department classifier** (`kannada_nlp` + keyword rules + `nlp_random_forest.pkl`, via
`app.route_department`) on independent held-out records grouped by exactly 1, 2, 3, 4 and 5 symptoms, with per-class
TP/TN/FP/FN, precision, recall, specificity, F1, macro/weighted averages, confusion matrices and a graph. Dataset
retrieval is reported separately. Windows PowerShell, from the project folder:

```powershell
.\venv\Scripts\Activate.ps1
pip install -r scripts\requirements-eval.txt          # matplotlib, only for the graph
python scripts\prepare_nlp_1_to_5_testset.py           # builds evaluation\nlp_1_to_5\nk_accuracy_test_1_to_5.csv
python scripts\evaluate_nlp_1_to_5_symptoms.py         # about 2-3 minutes
```

Results: **`evaluation/nlp_1_to_5/NLP_1_TO_5_EVALUATION_REPORT.md`**, `summary_by_symptom_count.csv`,
`per_class_tp_tn_fp_fn.csv`, `confusion_matrices.csv`, `classification_reports.txt`, `detailed_predictions.csv`,
`excluded_cases.csv`, `accuracy_by_symptom_count.png`, `terminal_output.txt`.

### 5.5 Skin photos

- The **local** image model **MobileNetV2** (`backend/models/skin_image_mobilenetv2.onnx`, ImageNet pre-trained, fine-tuned
  on 10 skin classes, run with onnxruntime – section 10) classifies the photo — no vision API. If it is missing or cannot
  be loaded, the older `dermatology_random_forest.pkl` (HOG + colour features, Random Forest, 7 classes) is used. The class
  is mapped to the dermatology dataset's `disease_label`
  and that label's stored answer is shown (the other person's symptom description in that record is left out).
- The stored image answer itself says the label is uncertain and not a diagnosis; the model confidence is kept in the
  response (`confidence`, `analysis`) and flagged `image_uncertain` below `IMAGE_UNCERTAIN_BELOW` (60%).
- Optional: type skin symptoms in the box **before** choosing/capturing the photo. They are sent with the photo and
  used only to pick the closest record *within the label the image model predicted*.
- Melanoma has no record in the dataset → the existing local explanation is shown, with a notice.
- If the image model file is missing: with typed symptoms the answer comes from the text only and says clearly that
  the photo was **not** analysed; without symptoms a clear error explains that a local image model is needed.
- The MobileNetV2 training photos (public DermNet + HAM10000 images) are not shipped in the zip; `python scripts\prepare_skin_images.py --download` rebuilds them (section 10).

### 5.6 Listen / TTS (unchanged)
- The text spoken is **exactly the paragraph shown** — never translated.
- First the browser voice is used: `kn-IN` for Kannada, `en-IN` (then en-GB / en-US) for English. A Kannada answer is
  never read with an English voice.
- If the browser has no voice for that language (common: Chrome on Windows has no Kannada voice), the same text is
  sent to the backend **`/api/tts`** (login required), which returns an MP3 made with gTTS (`kn` / `en`, needs internet
  on the server — this is the only feature that uses the internet). Best native Kannada voices: **Microsoft Edge** on
  Windows (“Microsoft Sapna/Gagan – Kannada (India)”).

### 5.7 Security
- Passwords: Werkzeug **scrypt** hashes; never returned by any API. Minimum 8 characters incl. a letter and a number.
- Sessions: random token in an HttpOnly, SameSite=Lax signed cookie; only its hash is stored; logout deletes it
  server-side. New token on every login. Password reset logs out all sessions.
- Every chat/history route uses `@login_required` and filters by the **session's** user id —
  `GET /api/chat/<id>` returns 404 for another user's conversation. A `user_id` from the browser is never trusted.
- State-changing API calls require same-origin + `X-Requested-With` header (CSRF protection); CORS is off by default.
- Login and reset endpoints are rate-limited; “forgot password” never reveals whether an e-mail exists.
- The Google secret is read from `.env` only; `/api/status` shows no secrets.

---

## 6. API

| Method | Endpoint | Auth | Purpose |
|---|---|---|---|
| GET | `/login`, `/signup`, `/reset-password?token=` | – | Pages |
| POST | `/api/auth/signup` | – | `{name,email,password,confirm_password}` |
| POST | `/api/auth/login` | – | `{email,password}` |
| POST | `/api/auth/logout` | – | Ends the session (server-side) |
| GET | `/api/auth/me` | ✓ | Current user (no password data) |
| POST | `/api/auth/forgot-password` / `/api/auth/reset-password` | – | Reset flow |
| GET | `/auth/google` → `/auth/google/callback` | – | Google sign-in |
| POST | `/api/chat` (= `/api/predict`) | ✓ | `{text, language, input_type, conversation_id?, kannada_style?}` → 200 with `extracted_symptoms`, `symptom_count`, `model_prediction`, `transcript`; **422** `{code: too_many_symptoms / no_symptoms, error, extracted_symptoms, prediction_made: false}` |
| POST | `/api/dermatology/predict` | ✓ | form-data `image`, `language`, `text?` (typed skin symptoms), `conversation_id?` |
| GET | `/api/chats` (= `/api/chat/history`) | ✓ | The user's conversations only |
| GET | `/api/chats/<id>` (= `/api/chat/<id>`) | ✓ | One conversation — 404 if not yours |
| DELETE | `/api/chats/<id>`, `/api/history` | ✓ | Delete one / all of **your** history |
| POST | `/api/tts` | ✓ | `{text, lang: "kn-IN"/"en-IN"}` → MP3 |
| GET | `/api/health`, `/api/status` | – | Health / configuration incl. dataset records loaded (no secrets) |

The chat response keeps every field the frontend used before (`paragraph`, `department`, `department_kannada`,
`specialist_*`, `recommended_doctors`, `other_doctors`, `urgency`, `speech_text`, `speech_lang`, `ai_notice`, chat
metadata …). Added fields: `possible_causes`, `possible_causes_english`, `possible_causes_kannada`, `match_type`,
`similarity`, `matched_record`, `kannada_style`, and `analysis.retrieval` (top candidates, thresholds, matched
column). `engine` is now `"dataset"`.

---

## 7. Testing checklist

1. `python backend\app.py` → console shows `Dataset records loaded: 4000`.
2. Open http://localhost:5000 → redirected to **/login**.
3. **Create account** (name, email, password, confirm) → home page; your name + **Logout** in the header.
4. Type each and check the paragraph, the department and the doctor cards:

| Input | Mode | Expected |
|---|---|---|
| `I have fever.` | English | General Medicine, **exact match** (record #1) |
| `My ear is hurting and I have fever.` | English | ENT, partial match – fever part named |
| `ನನಗೆ ಕಿವಿ ನೋವು ಮತ್ತು ಜ್ವರ ಇದೆ` | ಕನ್ನಡ | ENT, textbook Kannada |
| `ನನಗೆ ಕಿವಿ ತುಂಬಾ ನೋವಾಗ್ತಿದೆ ಜ್ವರಾನೂ ಇದೆ` | ಕನ್ನಡ | ENT, North-Karnataka Kannada |
| `ಕಿವಿ pain ಇದೆ ಮತ್ತು fever ಕೂಡ ಇದೆ` | ಕನ್ನಡ | ENT |
| `ಕಣ್ಣು ಸರಿಯಾಗಿ ಕಾಣುತ್ತಿಲ್ಲ ಮತ್ತು ಕಣ್ಣೀರು ಬರುತ್ತಿದೆ` | ಕನ್ನಡ | Ophthalmology |
| `ಚರ್ಮದ ಮೇಲೆ ಕೆಂಪು ದದ್ದು ಬಂದಿದೆ ಮತ್ತು ತುಂಬಾ itch ಆಗ್ತಿದೆ` | ಕನ್ನಡ | Dermatology |
| `I have stomach pain and vomiting.` | English | General Medicine |
| `nange kivi novu ide` | either | ENT, Kannada answer |
| `I have chest pain and difficulty breathing` | English | red emergency banner |
| `I have a toothache` / `hello` | English | “No recognised symptom …” validation message, no prediction (HTTP 422) |
| `I have fever, cough, cold, headache, vomiting and body pain` | English | “Please enter a maximum of 5 symptoms …” – the 6 recognised symptoms are listed in red, no prediction, the text is put back in the box |
| `ಜ್ವರ ಬರ್ತದ, ತಲಿ ನೋವ್ತದ` | ಕನ್ನಡ | 2 recognised symptoms (fever, headache) + model prediction General Medicine |

5. Click **🔊 Listen** under each paragraph: English is read in English, Kannada in Kannada (use Edge for the best Kannada voice).
6. Click **📍 View on Google Maps** on a doctor card → Google Maps opens.
7. **Upload** / **Camera** a skin photo → Skin Image Assessment + dermatologists. A non-image file → “Unsupported image”.
8. **Microphone** (Chrome/Edge) in Kannada mode → text appears → Send.
9. **New chat**, open an old chat from the sidebar, delete a chat.
10. **Logout** → back to /login; `/` redirects to /login.
11. Create a **second account** → its sidebar is empty (it cannot see the first user's chats).
12. **Forgot password?** → with SMTP set you get an e-mail; without SMTP the link is printed in the server console.
13. **Continue with Google** (after section 4) → returns logged in.
14. Disconnect from the internet, restart → answers still work (only the server Listen fallback and Google login need internet).
15. Resize the browser to phone width → no horizontal scrolling; ☰ opens the history.

---

## 8. Project files

```
backend/app.py              Flask app: routes, local NLP -> dataset retrieval -> department -> doctors, chat history, /api/tts
backend/symptom_nlp.py      NEW  symptom normalisation + extraction + 5-symptom validation + sklearn preprocessing step
backend/prediction_service.py NEW  safe loading of the trained models (missing / corrupt / label mismatch) + prediction
backend/data/nlp/           NEW  symptom dictionary: symptom_keywords.tsv, symptom_synonyms.csv, symptom_names.csv (hand-written),
                                 symptom_lexicon.json, dialect_mapping.csv (built from the datasets)
backend/data/processed/     NEW  de-duplicated training data + preprocessing_config.json
backend/models/department_random_forest.joblib, skin_disease_random_forest.joblib   Random Forest (+ metadata, *_final.json)
backend/models/archive_logistic_regression/   old LR files, NOT loaded
scripts/build_symptom_lexicon.py, train_symptom_models.py, write_model_report.py, evaluate_symptom_extraction.py   NEW
tests/                      NEW  pytest tests (python -m pytest tests -v)
backend/dataset_service.py  NEW  local dataset retrieval (matching, language/style selection, safety text, image-label answers)
backend/kannada_nlp.py      Language detection + North-Karnataka Kannada normalisation (unchanged)
backend/auth.py             Login, signup, logout, sessions, password reset, Google OAuth, CSRF check (unchanged)
backend/data/ArogyaSathi_Text_2000_Symptom_Specific_Outputs.csv              NEW  2,000 text records
backend/data/ArogyaSathi_Dermatology_Image_2000_Symptom_Specific_Outputs.csv NEW  2,000 dermatology records
backend/data/retrieval_config.json  NEW  calibrated weights + thresholds
backend/data/*.csv          Doctors, departments, diseases, earlier symptom datasets (unchanged)
backend/models/*.pkl        NLP + dermatology Random Forest models (unchanged)
frontend/templates/*.html   App + login pages (unchanged)
frontend/static/style.css   UI styles (unchanged)
frontend/static/script.js   Chat UI, Listen/TTS, voice input, camera, history (one addition: typed symptoms are sent with a photo)
frontend/static/auth.js     Login page logic (unchanged)
scripts/evaluate_retrieval.py   NEW  reproducible evaluation + threshold calibration
scripts/check_nlp_unchanged.py  NEW  regression check against the original NLP behaviour
scripts/prepare_nlp_1_to_5_testset.py, evaluate_nlp_1_to_5_symptoms.py, requirements-eval.txt   NEW  1-5 symptom evaluation
evaluation/                 NEW  EVALUATION_REPORT.md, results.json, test_predictions.csv, nlp_baseline.json
evaluation/nlp_1_to_5/      NEW  1-5 symptom TP/TN/FP/FN report, CSVs, confusion matrices, graph
scripts/init_db.py, assign_legacy_history.py, train_*.py   (unchanged)
.env.example                Optional settings (no API key)
```

`backend/ai_service.py` (the external AI API client) was removed.

---

## 9. Symptom NLP, maximum 5 symptoms, Random Forest

### 9.1 What happens to a message

1. **Normalise** (`symptom_nlp.normalize_text`): Unicode / zero-width-joiner cleanup, lower case, punctuation, the existing
   `kannada_nlp.normalize()` rules (Uttara Karnataka → standard Kannada, e.g. *ಬರ್ತದ → ಬರುತ್ತಿದೆ*, *ತಲಿ → ತಲೆ*).
2. **Extract symptoms** (`symptom_nlp.SymptomExtractor`): dataset phrases (validated NK ↔ textbook Kannada ↔ English
   mapping, `backend/data/nlp/dialect_mapping.csv`), then hand-written keyword patterns (English, Kannada, romanised
   Kannada, code-mixed), then generic words (*pain / ನೋವು*) only where nothing more specific was found. Negated
   symptoms (*no fever*, *ಜ್ವರ ಇಲ್ಲ*) are not counted; repeated mentions count once.
3. **Validate in the backend** (`/api/chat`, for typed text **and** voice transcripts):
   1–5 unique recognised symptoms → continue; **6 or more → HTTP 422** “Please enter a maximum of 5 symptoms. You entered
   more than 5 recognized symptoms. Remove some symptoms and try again.”; **0 → HTTP 422** “No recognised symptom …”.
   Nothing is predicted, nothing is saved, extra symptoms are never silently dropped. The skin-**image** route is not limited.
4. **Answer + model prediction**: the existing dataset answer, plus the trained department model and – when it predicts
   Dermatology – the skin-disease text model. The UI shows the recognised symptoms as chips and
   “Trained model prediction: ENT (Random Forest · model confidence 97%)”, with the note that model confidence is
   **not** the probability of having the disease.

### 9.2 Results (actual measurements – details in the reports)

* `evaluation/model_training/MODEL_EVALUATION_REPORT.md` – Random Forest, accuracy / precision / recall / macro-F1, per class,
  confusion matrices, by language, by symptom count, unseen-symptom and source-independent checks, why accuracy is above 90 %.
* `evaluation/nlp_symptom_extraction/SUPPORTED_EXPRESSIONS_REPORT.md` – which Kannada / Uttara Karnataka / romanised
  expressions are supported, with coverage numbers.
* `evaluation/test_results.txt` – output of the automated tests.

### 9.3 Windows PowerShell commands

```powershell
cd C:\path\to\Healthcare_ArogyaSathi_2000_Skin_Diseases_FIXED
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r backend\requirements.txt
pip install -r tests\requirements-test.txt          # pytest, only for the tests

# (optional) rebuild the symptom dictionary after editing backend\data\nlp\*.tsv / *.csv
python scripts\build_symptom_lexicon.py

# (optional) re-train the Random Forest models (about 15-25 minutes)
python scripts\train_symptom_models.py
python scripts\write_model_report.py
python scripts\evaluate_symptom_extraction.py

# automated tests
python -m pytest tests -v

# run the app
python backend\app.py
# open http://127.0.0.1:5000/
```

The trained models are already included, so re-training is only needed after changing the data / dictionary, or when
your scikit-learn version cannot load them (the app then starts anyway, shows the reason in `/api/status` and answers
without the model prediction).

### 9.4 Limitations

* Accuracy is measured on synthetic, template-built datasets – not on real patients and not as clinical accuracy.
* Romanised Kannada is not in any dataset: it is handled by hand-written patterns only.
* Kannada / Uttara Karnataka **speech** recognition (browser Web Speech API, `kn-IN`, unchanged) was not evaluated – no
  recorded regional speech samples were available.
* The skin-image model is described in section 10.

---

## 10. Skin-image model (MobileNetV2)

The project had no skin photos, so the image model is trained on **public research images** (Hugging Face):
DermNet clinical photos (Eczema, Atopic Dermatitis, Psoriasis / Lichen Planus, Seborrheic Keratoses, Tinea / Ringworm /
Candidiasis, Warts / Molluscum) and HAM10000 dermoscopic images (Melanoma, Basal Cell Carcinoma, Melanocytic Nevi, Benign
Keratosis). These are exactly the 10 classes the app's labels were written for.

* Cleaning: duplicate HAM10000 rows removed, near-duplicate photos (perceptual hash) removed, photos that appear under two
  different labels removed, at most 600 images per class, groups (HAM10000 lesion, DermNet photo series) never split
  between train / validation / test.
* Training: MobileNetV2 (ImageNet) → stage 1 frozen base + new head, stage 2 fine-tuning of the top blocks; the stage with
  the higher **validation** macro-F1 is kept; the test split is reported in
  **`evaluation/skin_image_model/SKIN_IMAGE_MODEL_REPORT.md`** (accuracy, macro precision / recall / F1, top-3, per class,
  confusion matrix, comparison with the old Random Forest image model).
* The app runs the exported **ONNX** model with `onnxruntime` (no TensorFlow needed). Same preprocessing in training and
  in the app: `skin_image_model.load_rgb_224()` + `preprocess()`.
* The 5-symptom limit does not apply to photos.

Re-build the image data and re-train (Windows PowerShell, optional – the trained model is included):

```powershell
pip install -r scripts\requirements-image-training.txt     # TensorFlow etc. (Python 3.11 or 3.12 recommended)
python scripts\prepare_skin_images.py --download             # downloads ~4.7 GB, keeps a balanced, de-duplicated subset
python scripts\train_skin_image_model.py                     # about 30-40 minutes on a laptop CPU
```

**Limitations:** the malignant / mole classes are dermoscope images and the others are clinical photos, so the model
partly learns the photo type; both datasets contain mostly lighter skin tones and no photos from Vijayapura; HAM10000 is
CC BY-NC 4.0 and DermNet images are © DermNet NZ (non-commercial academic use, images not redistributed). It is a
screening aid, not a diagnosis.

---

## 11. Random Forest only, Uttara Karnataka dialect lexicon, voice evaluation (master update)

**What changed (details: `CHANGE_REPORT.md`)**

* **Random Forest is the only symptom classifier.** Logistic Regression was removed from training
  (`scripts/train_symptom_models.py`), loading (`backend/models/*_final.json` → Random Forest) and prediction. Old LR
  files are archived in `backend/models/archive_logistic_regression/` and never loaded. The original
  `nlp_random_forest.pkl` (TF-IDF character n-grams of the raw text → 4 departments) is still used, unchanged, only as
  the department hint of the dataset-answer engine.
* **Dialect lexicon.** `backend/data/nlp/dialect_lexicon.csv` (one row per canonical symptom ID: standard Kannada term,
  Uttara Karnataka variants, English, spelling variants, validation status) and `dialect_lexicon_variants.csv` (one row
  per variant / rule / pattern). Sources: the 2,000-record project datasets (clause-aligned), the new
  `ArogyaSathi_5000_Kannada_Uttara_Karnataka_Symptom_Texts.csv` (every row flagged for native-speaker review), and
  hand-written patterns. **No entry is marked as native-speaker verified** – statuses are `project_dataset_aligned`,
  `candidate_native_review_required` or `developer_pattern_unverified`.
* **Normalisation rules** (`dialect_normalization_rules.csv`): e.g. `ಕಾಲು ಬೇನೆಯಾಗ್ತಾ ಇದೆ` → `ಕಾಲು ನೋವು ಆಗುತ್ತಿದೆ` →
  canonical symptom `leg_pain` (same as `ಕಾಲು ನೋವು` and `leg pain`).
* **Matching order:** dataset phrases → keyword patterns → fuzzy match of the unmatched part (similarity ≥ 0.85 for
  Kannada, ≥ 0.90 for English; two close candidates → the user is asked to clarify) → generic words. Negation
  (`ನನಗೆ ಜ್ವರ ಇಲ್ಲ`) is never positive; words such as `ನನಗೆ` / `ಇದೆ` never trigger a prediction.
* **Unknown to the model:** a recognised symptom the Random Forest never saw in training (e.g. tooth pain) gets the
  dataset answer / doctor advice but **no model prediction** (`model_prediction.withheld_reason`).
* **Voice:** the transcript, original input and normalised text are returned; empty transcripts get a clear message;
  `scripts/evaluate_voice.py` measures WER / CER on real recordings (none were available, so no voice metric exists yet –
  see `voice_eval/README.md`).
* **Skin photos:** explicit uncertainty message when the MobileNetV2 confidence is below 60 %.

**Windows PowerShell – complete sequence** (Python 3.11 or 3.12 recommended: scikit-learn 1.8 needs ≥ 3.11, TensorFlow
is only needed for re-training the image model)

```powershell
cd C:\path\to\Healthcare_ArogyaSathi_2000_Skin_Diseases_FIXED
py -3.12 -m venv venv                      # or: python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r backend\requirements.txt
pip install -r tests\requirements-test.txt

python scripts\validate_datasets.py                 # dataset checks -> evaluation\dataset_validation\
python scripts\build_symptom_lexicon.py             # after editing backend\data\nlp\*.csv / *.tsv
python scripts\train_symptom_models.py              # Random Forest (department + skin disease), ~15-25 min
python scripts\write_model_report.py
python scripts\evaluate_symptom_extraction.py       # dialect / 5000-text / negation checks

# MobileNetV2 skin-image model (optional - the trained model is included)
pip install -r scripts\requirements-image-training.txt
python scripts\prepare_skin_images.py --download    # ~4.7 GB of public images
python scripts\train_skin_image_model.py            # ~30-60 min on a CPU

# voice evaluation (needs your own recordings, see voice_eval\README.md)
python scripts\evaluate_voice.py --manifest voice_eval\manifest.csv --asr none

python -m pytest tests -v                           # automated regression tests
python backend\app.py                               # http://127.0.0.1:5000/
```

---

## 12. Strict evaluation of the Random Forest department model

`python scripts\evaluate_department_strict.py` (about 5 minutes) → `evaluation\department_strict\STRICT_EVALUATION_REPORT.md`.

* The 2,000-record department dataset is template-generated: every single-symptom phrase is reused in the multi-symptom
  records and 886 records are subsets of other records, so the original split (99.41 %) mostly tests new combinations of
  phrases the model has already seen.
* The strict evaluation holds out whole **symptom families** (train / validation / test, stratified by department, all
  three language versions together, dictionary phrases of held-out symptoms removed), tunes Random Forest with
  symptom-disjoint cross-validation on the training records only, and scores the test split once. Seeds: 42 (main) and
  1–5 (sensitivity).
* It also tests the separately written ArogyaSathi_5000 Kannada / Uttara Karnataka / English sentences with department
  labels **derived** from the project data (that file has none).
* The deployed model and the app are unchanged by this evaluation.

```powershell
python scripts\evaluate_department_strict.py
python -m pytest tests\test_department_strict_eval.py -v
```
