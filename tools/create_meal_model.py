#!/usr/bin/env python3
"""
Create the MessMate TensorFlow Lite meal recommendation model.

The small training dataset is synthetic and intended for a classroom/demo
prototype. It is not a nutrition dataset and should not be used as dietary
or medical advice.
"""
from pathlib import Path
import numpy as np
import tensorflow as tf

ROOT = Path(__file__).resolve().parents[1]
MODEL_DIR = ROOT / "assets" / "models"
MODEL_DIR.mkdir(parents=True, exist_ok=True)
MODEL_PATH = MODEL_DIR / "meal_recommender.tflite"

rng = np.random.default_rng(42)
count = 6000

# Input features:
# 0: budget per person / BDT 500, clipped to [0, 1]
# 1: diet (0 = vegetarian, 1 = non-vegetarian)
# 2: priority (0 = budget, 0.5 = balanced, 1 = high protein)
budget = rng.uniform(0.05, 1.0, count)
diet = rng.integers(0, 2, count).astype(np.float32)
priority = rng.uniform(0.0, 1.0, count)

features = np.column_stack([budget, diet, priority]).astype(np.float32)

# Synthetic labels create a simple, learnable classroom recommendation task.
budget_score = 1.25 * (1.0 - budget) + 0.45 * (1.0 - priority) + 0.08 * (1.0 - diet)
balanced_score = 1.10 - 0.25 * np.abs(budget - 0.55) - 0.25 * np.abs(priority - 0.5)
protein_score = 1.15 * priority + 0.35 * budget + 0.12 * diet

scores = np.column_stack([budget_score, balanced_score, protein_score])
labels = np.argmax(scores, axis=1).astype(np.int32)

model = tf.keras.Sequential([
    tf.keras.layers.Input(shape=(3,), name="features"),
    tf.keras.layers.Dense(16, activation="relu"),
    tf.keras.layers.Dense(8, activation="relu"),
    tf.keras.layers.Dense(3, activation="softmax", name="recommendation_scores"),
])
model.compile(
    optimizer=tf.keras.optimizers.Adam(learning_rate=0.01),
    loss="sparse_categorical_crossentropy",
    metrics=["accuracy"],
)
model.fit(features, labels, epochs=45, batch_size=64, validation_split=0.15, verbose=0)

converter = tf.lite.TFLiteConverter.from_keras_model(model)
converter.optimizations = [tf.lite.Optimize.DEFAULT]
tflite_bytes = converter.convert()
MODEL_PATH.write_bytes(tflite_bytes)

print(f"Created: {MODEL_PATH}")
print(f"Model size: {len(tflite_bytes):,} bytes")
print("Input shape: [1, 3] float32")
print("Output shape: [1, 3] float32")
print("Classes: 0=budget-friendly, 1=balanced, 2=protein-focused")
