@echo off
cd /d %~dp0
if not exist venv python -m venv venv
call venv\Scripts\activate
pip install -r backend\requirements.txt
if not exist .env (
  copy .env.example .env
  echo.
  echo  Created .env with optional settings - no API key is needed.
  echo.
)
python backend\app.py
