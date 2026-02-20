# LAB 3 — VGA Controller on FPGA

A three-part VHDL lab implementing a **VGA 640×480 @ 60 Hz** display controller on an Intel/Altera **Cyclone V** FPGA (target board: DE10-Lite, device `5CEBA2F17A7`).
Each part builds incrementally on the previous one.

---

## Repository Structure

```
LAB_3/
├── 01_VGA_Color_Quadrants/     # Part 1 – Static colored quadrants
├── 02_VGA_Image_Display/       # Part 2 – Display a QCIF image from ROM
├── 03_VGA_Brightness_Filter/   # Part 3 – Interactive brightness filter
└── FIGURES/                    # Documentation figures
```

---

## Hardware

| Resource | Detail |
|----------|--------|
| FPGA | Intel Cyclone V `5CEBA2F17A7` |
| Board | DE10-Lite (50 MHz on-board oscillator) |
| Display | VGA monitor via 15-pin D-Sub connector |
| User input | Push-buttons `KEY[0..3]` (active-low) |

---

## VGA Timing (shared across all parts)

The on-board 50 MHz clock is divided to **25 MHz** by an Altera PLL megafunction (`mypll`).

| Parameter | Value |
|-----------|-------|
| Pixel clock | 25 MHz |
| Resolution | 640 × 480 |
| Refresh rate | 60 Hz |
| H total pixels | 800 (sync 96 + back porch 48 + display 640 + front porch 16) |
| V total lines | 525 (sync 2 + back porch 33 + display 480 + front porch 10) |

### Reset strategy
- `not_RSTn = NOT(KEY[0])` — fed into the PLL reset input
- `RSTn = locked AND KEY[0]` — internal synchronous reset: the design holds reset until both the PLL is locked **and** the user releases `KEY[0]`

---

## Part 1 — VGA Color Quadrants (`01_VGA_Color_Quadrants/`)

### Description
Displays four static 320×240 colored quadrants on the full 640×480 active area.

| Quadrant | Color |
|----------|-------|
| Top-left | Red |
| Top-right | Green |
| Bottom-left | Blue |
| Bottom-right | White |

### Files
| File | Role |
|------|------|
| `VGA_controller.vhd` | Top-level entity |
| `D_FF.vhd` | D flip-flop with async reset and enable (sync pipeline register) |
| `mypll.vhd` / `mypll.vho` | PLL megafunction wrapper (50 MHz → 25 MHz) |
| `tb_VGA_controller.vhd` | Testbench |

### Port map
| Port | Direction | Width | Description |
|------|-----------|-------|-------------|
| `CLOCK_50` | IN | 1 | 50 MHz board clock |
| `KEY` | IN | 1 | Active-low reset (`KEY[0]`) |
| `VGA_HS` | OUT | 1 | Horizontal sync |
| `VGA_VS` | OUT | 1 | Vertical sync |
| `VGA_CLK` | OUT | 1 | 25 MHz pixel clock to DAC |
| `VGA_R/G/B` | OUT | 8 | RGB color channels |
| `VGA_BLANK_N` | OUT | 1 | Blanking (hardwired `'1'`) |
| `VGA_SYNC_N` | OUT | 1 | Composite sync (hardwired `'1'`) |

---

## Part 2 — VGA Image Display (`02_VGA_Image_Display/`)

### Description
Reads a pre-loaded **QCIF (176×144)** color image from three separate single-port ROMs (planar RGB format) and displays it in the top-left corner of the active area. The rest of the screen is black.

The image used is `tulips_rgb444_prog_planar_qcif` (tulips photo, RGB 4-4-4, 176×144 = 25,344 pixels).

### Files
| File | Role |
|------|------|
| `VGA_controller_image.vhd` | Top-level entity |
| `D_FF.vhd` | Pipeline register |
| `mypll.vhd` / `mypll.vho` | PLL wrapper |
| `img_rom_r.vhd` | Red channel ROM (altsyncram, 32768 × 8 bit) |
| `img_rom_g.vhd` | Green channel ROM |
| `img_rom_b.vhd` | Blue channel ROM |
| `tulips_rgb444_prog_planar_qcif_R.mif` | Red channel memory init file |
| `tulips_rgb444_prog_planar_qcif_G.mif` | Green channel memory init file |
| `tulips_rgb444_prog_planar_qcif_B.mif` | Blue channel memory init file |
| `tulips_rgb444_prog_planar_qcif.yuv` | Original YUV source |
| `tb_VGA_controller_image.vhd` | Testbench |

### Memory addressing
- Address bus: 15 bits → max 32,768 words
- Active addresses: 0 to 25,343 (`"110001011111111"` = 176×144 − 1)
- `mem_pos` increments only when inside the image window; `rden` gating avoids spurious reads

> **Note:** The `.mif` file paths inside `img_rom_r/g/b.vhd` are hardcoded to a local machine path. Update the `init_file` generic in each ROM entity to match your local path before synthesizing.

---

## Part 3 — VGA Brightness Filter (`03_VGA_Brightness_Filter/`)

### Description
Adds an interactive **brightness control** via push-buttons to the display pipeline. Two design variants are provided:

#### `VGA_controller_filter.vhd` — Filter on color quadrants
Extends Part 1. The brightness offset (`flag`) is added to the base color value of each quadrant.
- `KEY[2]` → increase brightness (increment `flag`)
- `KEY[3]` → decrease brightness (decrement `flag`)

#### `VGA_controller_image_filter.vhd` — Filter on image *(recommended)*
Extends Part 2. The brightness offset (`flag`) is **subtracted** from each pixel's R/G/B value read from ROM (darker as `flag` increases). Uses D flip-flops to synchronize button inputs to the pixel clock domain, enabling reliable edge detection.
- `KEY[2]` → increase `flag` (darker image)
- `KEY[3]` → decrease `flag` (brighter image)

### Files
| File | Role |
|------|------|
| `VGA_controller_filter.vhd` | Brightness filter on quadrants |
| `VGA_controller_image_filter.vhd` | Brightness filter on image |
| `tb_VGA_controller_filter.vhd` | Testbench for filter variant |
| `tb_VGA_controller_image_filter.vhd` | Testbench for image+filter variant |

> **Note:** `03_VGA_Brightness_Filter/` does not include local copies of `D_FF.vhd`, `mypll.vhd`, and the ROM files — reference them from `02_VGA_Image_Display/` when setting up the Quartus project.

---

## Shared Components

### `D_FF.vhd`
Parameterless D flip-flop used as a pipeline register to align sync signals with the one-cycle display process latency.

```
CLOCK ─► ┌─────┐
RSTn  ─► │ DFF │ ──► Q
D     ─► │     │
ENABLE─► └─────┘
```
- Asynchronous active-low reset
- Synchronous load controlled by `ENABLE`

### `mypll.vhd`
Altera PLL megafunction wrapper generated by IP Catalog (Quartus 16.1).
- Input: 50 MHz (`refclk`)
- `outclk_0`: 25 MHz → internal pixel clock for counters and display logic
- `outclk_1`: 25 MHz → `VGA_CLK` output to DAC
- `locked`: asserted when PLL is stable (used to gate `RSTn`)

---

## Known Issues

| # | File | Issue |
|---|------|-------|
| 1 | `01_VGA_Color_Quadrants/VGA_controller .vhd` | Filename contains a trailing space — may cause issues with some tools |
| 2 | `02_VGA_Image_Display/img_rom_r/g/b.vhd` | `init_file` path is hardcoded to a specific local machine — must be updated before use |
| 3 | `03_VGA_Brightness_Filter/VGA_controller_filter.vhd` | Uses `'EVENT` on non-clock signals in `flag_cnt` process — not reliably synthesizable |
| 4 | `03_VGA_Brightness_Filter/VGA_controller_filter.vhd` | Brightness addition `255 + flag` can overflow an 8-bit value — no saturation logic |
| 5 | `02_VGA_Image_Display/VGA_controller_image.vhd` | Off-by-one in image window detection (`>` instead of `>=`) — skips the first pixel column |
| 6 | `03_VGA_Brightness_Filter/VGA_controller_image_filter.vhd` | `Q_up`/`Q_down` missing from `flag_cnt` sensitivity list — edge detection unreliable in simulation |

---

## Simulation

All testbenches share the same stimulus structure:
- Clock: 50 MHz (toggle every 10 ns)
- Reset: `KEY[0]` low for 5 ns, then released
- Filter testbenches (Part 3) additionally drive `KEY[2]`/`KEY[3]` with pulse sequences to test increment/decrement of `flag`

Simulate with **ModelSim / QuestaSim** (Altera edition recommended for PLL simulation).

---

## Synthesis

1. Open Quartus Prime (16.1 or later)
2. Create a new project targeting device `5CEBA2F17A7`
3. Add all `.vhd` files from the desired part
4. Set the top-level entity accordingly
5. Update `.mif` file paths in the ROM entities (Part 2 / Part 3)
6. Assign pins according to the DE10-Lite pin assignment file
7. Compile and program via JTAG
