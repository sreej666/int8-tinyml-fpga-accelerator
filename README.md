# Hardware-Efficient INT8 TinyML Accelerator on FPGA

A synthesizable, end-to-end **INT8-quantized Multi-Layer Perceptron (8–16–4 MLP)** hardware accelerator IP core in Verilog RTL for real-time industrial induction motor fault classification.

## Key Performance Metrics
* **Model Topology:** 8 Inputs → 16 Hidden (ReLU) → 4 Output Classes (`Healthy`, `Bearing Fault`, `Rotor Bar Fault`, `Stator Fault`)
* **Quantization Scheme:** Signed `INT8` weights & activations (`32-bit` MAC accumulation) with hardware power-of-2 bit-shift scaling (`SHIFT_L1 = 7`, `SHIFT_L2 = 7`)
* **Accuracy Retention:** **100.00%** bit-exact match against the Python `INT8` golden reference (zero accuracy drop from `FP32`)
* **Deterministic Latency:** **234 clock cycles** (`2.34 µs` at `100 MHz`) per inference
* **Target Hardware:** Xilinx Artix-7 FPGA (`xc7a35tcpg236-1` / `xc7a100tcsg324-1`)

## Repository Structure
```text
├── ml_training/
│   └── train_and_quantize.py       # Python MLP training, INT8 quantization & .mem export
├── quantized_data/
│   ├── weights_l1.mem              # Layer 1 INT8 weights (128 bytes)
│   ├── biases_l1.mem               # Layer 1 INT32 biases (16 x 4 bytes)
│   ├── weights_l2.mem              # Layer 2 INT8 weights (64 bytes)
│   ├── biases_l2.mem               # Layer 2 INT32 biases (4 x 4 bytes)
│   ├── test_inputs.mem             # 20 quantized motor test vectors
│   └── golden_outputs.txt          # Reference classes & raw scores
├── rtl/
│   ├── mac_int8.v                  # Signed 8x8 -> 32-bit Multiply-Accumulate unit
│   ├── relu_requant.v              # Bias add, ReLU, arithmetic shift (>>> 7) & saturation
│   ├── tinyml_accelerator_top.v    # Core 8-state FSM controller, buffers & Argmax unit
│   └── fpga_board_top.v            # Artix-7 switch/LED board demo wrapper
├── tb/
│   └── tb_tinyml_accelerator.v     # Self-checking Verilog testbench (20/20 PASS)
└── constraints/
    └── basys3.xdc                  # 100 MHz clock & pin constraints for Basys 3