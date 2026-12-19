import argparse
from pathlib import Path

import joblib
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import seaborn as sns
from sklearn.metrics import classification_report, confusion_matrix
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder, StandardScaler
from tensorflow.keras.layers import Dense, Dropout
from tensorflow.keras.models import Sequential
from tensorflow.keras.optimizers import Adam
from tensorflow.keras.utils import to_categorical

PROJECT_ROOT = Path(__file__).resolve().parents[2]
FEATURES_DIR = PROJECT_ROOT / "features"
MODELS_DIR = PROJECT_ROOT / "models"
RESULTS_DIR = PROJECT_ROOT / "results"

CSV_FILES = [
    "AS_MFCC_Features.csv",
    "MR_MFCC_Features.csv",
    "MS_MFCC_Features.csv",
    "MVP_MFCC_Features.csv",
    "N_MFCC_Features.csv",
]


def load_dataset():
    all_features = []
    all_labels = []

    print("--- Loading Feature Matrices ---")
    for filename in CSV_FILES:
        file_path = FEATURES_DIR / filename
        try:
            df = pd.read_csv(file_path)
            all_features.append(df.iloc[:, :-1].values)
            all_labels.extend(df.iloc[:, -1].values)
        except Exception as exc:
            print(f"Warning: Could not load {file_path}: {exc}")

    if not all_features:
        raise RuntimeError(f"No feature CSV files found in {FEATURES_DIR}")

    return np.concatenate(all_features, axis=0), np.array(all_labels)


def build_model(input_dim: int, num_classes: int, learning_rate: float) -> Sequential:
    model = Sequential([
        Dense(128, activation="relu", input_shape=(input_dim,)),
        Dropout(0.2),
        Dense(64, activation="relu"),
        Dense(num_classes, activation="softmax"),
    ])
    model.compile(
        optimizer=Adam(learning_rate=learning_rate),
        loss="categorical_crossentropy",
        metrics=["accuracy"],
    )
    return model


def main():
    parser = argparse.ArgumentParser(description="Train the MFCC Heart Sound DNN Classifier.")
    parser.add_argument("--epochs", type=int, default=20, help="Number of training epochs (default: 20).")
    parser.add_argument("--learning_rate", type=float, default=0.001, help="Adam learning rate (default: 0.001).")
    parser.add_argument("--batch_size", type=int, default=32, help="Training batch size (default: 32).")
    parser.add_argument("--show_plot", action="store_true", help="Display the confusion matrix window.")
    args = parser.parse_args()

    X, y = load_dataset()

    label_encoder = LabelEncoder()
    y_encoded = label_encoder.fit_transform(y)
    class_names = label_encoder.classes_
    y_onehot = to_categorical(y_encoded, num_classes=len(class_names))

    X_train, X_test, y_train, y_test = train_test_split(
        X, y_onehot, test_size=0.2, random_state=42, stratify=y_encoded
    )

    scaler = StandardScaler()
    X_train_scaled = scaler.fit_transform(X_train)
    X_test_scaled = scaler.transform(X_test)

    print(f"Dataset summary: {X.shape[0]} samples, {X.shape[1]} features, {len(class_names)} classes.")

    model = build_model(X_train_scaled.shape[1], len(class_names), args.learning_rate)

    print("\n--- Starting Model Training ---")
    model.fit(
        X_train_scaled,
        y_train,
        epochs=args.epochs,
        batch_size=args.batch_size,
        validation_split=0.2,
        verbose=1,
    )

    _, accuracy = model.evaluate(X_test_scaled, y_test, verbose=0)
    print(f"\nOverall Test Accuracy: {accuracy * 100:.2f}%")

    y_pred_encoded = np.argmax(model.predict(X_test_scaled, verbose=0), axis=1)
    y_test_encoded = np.argmax(y_test, axis=1)

    print("\n" + "=" * 60)
    print("DETAILED CLASSIFICATION REPORT")
    print("=" * 60)
    print(classification_report(y_test_encoded, y_pred_encoded, target_names=class_names, digits=4))

    RESULTS_DIR.mkdir(parents=True, exist_ok=True)
    cm = confusion_matrix(y_test_encoded, y_pred_encoded)
    plt.figure(figsize=(10, 8))
    sns.heatmap(cm, annot=True, fmt="d", cmap="Blues", xticklabels=class_names, yticklabels=class_names)
    plt.title("Confusion Matrix: Heart Sound Classification")
    plt.xlabel("Predicted Pathology")
    plt.ylabel("Actual Pathology")
    plt.tight_layout()
    cm_path = RESULTS_DIR / "confusion_matrix.png"
    plt.savefig(cm_path, dpi=150)
    print(f"Saved confusion matrix to {cm_path}")
    if args.show_plot:
        plt.show()

    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    print("\n--- Saving Model and Preprocessing Assets ---")
    model.save(MODELS_DIR / "heart_model.keras")
    joblib.dump(scaler, MODELS_DIR / "scaler.pkl")
    joblib.dump(label_encoder, MODELS_DIR / "label_encoder.pkl")
    print(f"Saved model assets to {MODELS_DIR}")


if __name__ == "__main__":
    main()
