CNN FPGA Implementation

Overview

This project implements a Convolutional Neural Network-based handwritten digit recognition system on a Basys 3 FPGA.

The classifier is trained using Python on a CPU, and quantized model parameters are deployed to the FPGA for hardware-based inference using Verilog HDL.

Technologies Used

Python

NumPy

Scikit-learn

Verilog HDL

SystemVerilog

Xilinx Vivado

Basys 3 FPGA (Artix-7)

HTML and JavaScript

Key Features

Handwritten digit recognition

Integer-based convolution

ReLU activation and max pooling

Quantized dense classifier

RTL simulation and verification

Seven-segment display output

Interactive browser-based demonstration

Project Status

Repository organization, verification and documentation are in progress.

## Model Training and Quantization

The software training pipeline is implemented in Python using NumPy and Scikit-learn.

### Training Pipeline

- Load the Scikit-learn handwritten digits dataset.
- Preprocess images into 28 × 28 dimensions.
- Extract features using eight fixed 3 × 3 convolution filters.
- Apply ReLU activation and max pooling.
- Train a Ridge-based classifier on the extracted features.
- Quantize classifier weights into signed integers.
- Export model parameters and reference outputs into memory files for FPGA inference.

### Installation

```bash
pip install -r requirements.txt
```

### Run Training

```bash
python train.py
```

### Model Performance

- Training samples: 1,437
- Testing samples: 360
- Correct test predictions in existing results: 348
- Quantized model accuracy: 96.67%

The model parameters are generated on the CPU and subsequently used for hardware-based inference on the FPGA.