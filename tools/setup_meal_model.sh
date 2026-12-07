#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

python3 -m venv .venv_meal_model
source .venv_meal_model/bin/activate
python -m pip install --upgrade pip
python -m pip install tensorflow numpy
python tools/create_meal_model.py
deactivate

echo "TensorFlow Lite meal model is ready."
