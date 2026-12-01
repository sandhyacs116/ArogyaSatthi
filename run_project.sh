#!/usr/bin/env bash
cd "$(dirname "$0")"
[ -d venv ] || python3 -m venv venv
source venv/bin/activate
pip install -r backend/requirements.txt
if [ ! -f .env ]; then cp .env.example .env; echo "Created .env (optional settings only - no API key is needed)."; fi
python backend/app.py
