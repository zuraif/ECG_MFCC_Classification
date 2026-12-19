# Heart Sound Classification

Multi-class heart sound (PCG) classification pipeline combining **MATLAB** audio preprocessing & MFCC feature extraction with a **TensorFlow/Keras** deep neural network classifier.

Classifies five cardiac categories:
- **AS** — Aortic Stenosis
- **MR** — Mitral Regurgitation
- **MS** — Mitral Stenosis
- **MVP** — Mitral Valve Prolapse
- **N** — Normal

---

## Project Structure

```text
.
├── src/
│   ├── matlab/
│   │   ├── main.m                     # Interactive menu: normalize audio & extract MFCCs
│   │   ├── normalizeAudio.m           # Peak-normalizes raw PCG recordings
│   │   ├── extractFeatures.m          # Batch-extracts per-class MFCC CSVs
│   │   ├── extractMfccFeat.m          # 78-D MFCC + Δ + ΔΔ (mean & std) extractor
│   │   ├── deltas.m                   # R2023b-compatible delta computation
│   │   ├── denoise_and_normalize.m    # Adaptive bandpass denoiser
│   │   ├── segment_heart_sounds.m     # SWT + Shannon energy S1/S2 peak detector
│   │   ├── visualize_segmentation.m   # Single-file segmentation visualizer
│   │   ├── extract_pcg_peaks.m        # SWT-Shannon peak extraction helper
│   │   ├── plot_normalization.m       # Before/after normalization comparison plot
│   │   └── plot_segmentation.m        # SWT-Shannon + MFCC + Δ/ΔΔ visualization
│   └── python/
│       ├── train_model.py             # Trains the DNN and saves model + metrics
│       └── predict.py                 # Runs inference from a 78-D MFCC vector
├── data/
│   ├── raw/                           # Raw Yaseen 5-class dataset (1,000 .wav files)
│   ├── normalized/                    # Peak-normalized audio (1,000 .wav files)
│   ├── circor/                        # CirCor DigiScope dataset (extracted)
│   └── btraining_normal/              # Challenge B normal recordings & outputs
├── features/                          # Per-class 78-feature MFCC CSV files
├── models/                            # Trained Keras model, scaler, label encoder
├── results/                           # Evaluation plots & signal visualizations
├── docs/
│   ├── papers/                        # Reference research papers (PDF)
│   └── notes/                         # Project notes & summaries
├── requirements.txt
└── .gitignore
```

---

## Quick Start

### 1. Feature Extraction (MATLAB)
Requires Signal Processing Toolbox, Audio Toolbox, and Wavelet Toolbox (for segmentation scripts).

```matlab
cd('src/matlab')
main
```
- **Option 1** normalizes `data/raw/<class>/*.wav` into `data/normalized/<class>/*.wav`.
- **Option 2** extracts 78-D MFCC features (13 MFCC + 13 Δ + 13 ΔΔ, mean & std) into `features/<class>_MFCC_Features.csv`.

### 2. Install Python Dependencies
```bash
pip install -r requirements.txt
```

### 3. Train the Classifier
```bash
python src/python/train_model.py --epochs 20 --learning_rate 0.001 --batch_size 32
```
Pass `--show_plot` to display the confusion matrix interactively. Training saves:
- `models/heart_model.keras`
- `models/scaler.pkl`
- `models/label_encoder.pkl`
- `results/confusion_matrix.png`

### 4. Run Inference
```bash
python src/python/predict.py
```

---

## Dataset & Attribution

Raw audio files and published reference PDFs are excluded from this repository via `.gitignore`. The extracted feature matrices in `features/` and trained model in `models/` are included so you can run training and inference immediately without downloading the raw audio.

To reproduce feature extraction from scratch, download the datasets and place them in `data/`:

1. **Primary 5-Class Heart Sound Dataset (`data/raw/`):**
   - Source: Yaseen et al., *Classification of Heart Sound Signal Using Multiple Features*, Applied Sciences 2018, 8(12), 2344 — https://github.com/yaseen21khan/Classification-of-Heart-Sound-Signal-Using-Multiple-Features-
   - Expected structure: `data/raw/{AS,MR,MS,MVP,N}/*.wav` (200 recordings per class).
2. **CirCor DigiScope Phonocardiogram Dataset v1.0.0 (`data/circor/`, optional):**
   - Source: PhysioNet — https://physionet.org/content/circor-heart-sound/1.0.3/
   - Note: Stored locally for future cross-dataset validation.

## License

The source code in this repository is licensed under the [MIT License](LICENSE). Third-party datasets remain under their respective original licenses and terms of use.
