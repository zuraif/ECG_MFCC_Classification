from pathlib import Path

import joblib
import numpy as np
import tensorflow as tf

PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODELS_DIR = PROJECT_ROOT / "models"


def predict_heart_condition(feature_vector):
    """
    Loads the saved model and preprocessing assets to predict the heart condition
    from a 78-dimensional MFCC feature vector.
    """
    try:
        model = tf.keras.models.load_model(MODELS_DIR / "heart_model.keras")
        scaler = joblib.load(MODELS_DIR / "scaler.pkl")
        label_encoder = joblib.load(MODELS_DIR / "label_encoder.pkl")

        features_reshaped = np.array(feature_vector, dtype=float).reshape(1, -1)
        features_scaled = scaler.transform(features_reshaped)

        predictions = model.predict(features_scaled, verbose=0)
        class_idx = int(np.argmax(predictions, axis=1)[0])
        confidence = float(predictions[0][class_idx] * 100)
        result = label_encoder.inverse_transform([class_idx])[0]

        return result, confidence
    except FileNotFoundError as exc:
        return f"Error: Missing deployment file ({exc.filename}). Run train_model.py first.", 0.0
    except Exception as exc:
        return f"An error occurred: {exc}", 0.0


if __name__ == "__main__":
    # Example 78-D MFCC feature vector (from MATLAB extractMfccFeat.m)
    sample_features = np.array([
        -2.72475422766727, 8.60165640308696, 5.32618383856277, 3.02702892563194,
        1.54756798966935, 1.27382829592729, 0.467821733217888, 0.327288625660943,
        0.136689967793887, -0.0562544817491194, -0.084186760610036, -0.149168280313351,
        -0.210587768916191, 0.000777305287208239, 0.0026175846039227, 0.00122264777433347,
        0.00183515359456627, -2.1018449612653e-05, 0.00218596217302574, 0.000959535683787472,
        0.00229307710639901, 0.00271634127597016, 0.00387932462229874, 0.000278611284473149,
        0.00116817473862629, -0.00186595698797886, -0.0178350037014551, -0.00551782555481799,
        -0.00308351403125305, -0.00215579180231259, -0.00241415546351424, -0.00313252901266294,
        0.00152307803336113, -0.00152008684962361, -0.00170843357786426, 0.00414079587310152,
        0.00331863861307479, 0.00177471713479518, 0.00249746967397981, 3.9502408683265,
        0.746328020624514, 0.64606048229671, 0.604809725681701, 0.536298573264911,
        0.543346070382777, 0.475807447742239, 0.414663029683965, 0.415376025328156,
        0.423918535454186, 0.403283728321963, 0.378000866956066, 0.358194777266254,
        2.27137928649136, 0.752691208359086, 0.640158004016859, 0.615542847811318,
        0.552265024767595, 0.548537390890396, 0.509878324318379, 0.430817588062881,
        0.457470953192769, 0.460619155024062, 0.428553326952878, 0.443400951359412,
        0.425912938176825, 3.01720528232929, 1.14214402088286, 0.989425654713335,
        0.962520802283519, 0.848938353814824, 0.845377272892417, 0.816862849878017,
        0.687331926447699, 0.741198940139236, 0.735664517366951, 0.678686762108496,
        0.718511526408028, 0.690999582596497,
    ])

    print("--- Diagnostic Inference ---")
    diagnosis, score = predict_heart_condition(sample_features)
    if score > 0:
        print(f"Predicted Condition: {diagnosis}")
        print(f"Confidence Level: {score:.2f}%")
    else:
        print(diagnosis)
