ArogyaSathi - General Skin Disease Dataset (2000 rows)

Added:
backend/data/dermatology_skin_diseases_2000.csv
20 dermatology conditions x 100 structured examples = 2000 rows.

The dataset is intended for academic/demo training and is not a clinically validated dataset.
It should not be presented as evidence of diagnostic accuracy.

Train:
python scripts\train_dermatology_symptom_model.py

Output:
backend/models/dermatology_symptom_random_forest.pkl

The existing image-based dermatology Random Forest remains in:
backend/models/dermatology_random_forest.pkl

The existing 4-department NLP model remains in:
backend/models/nlp_random_forest.pkl
