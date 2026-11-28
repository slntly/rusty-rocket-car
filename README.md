<div align="center">
  <img src="assets/icon/icon.png" alt="Rusty Rocket Car" width="96" height="96" />
</div>

# Rusty Rocket Car

**Rusty Rocket Car** is a low-latency, reliable remote-control stack designed for DIY ESP32 RC builds. 

## Features

- **Zero-Allocation Async Firmware**: Powered by Embassy on bare-metal Rust (`no_std`).
- **Smooth Actuation**: Built-in signal smoothing for both PWM steering servos and H-bridge motor drivers to prevent mechanical jerky movements.
- **Hardware Failsafe**: An independent background task monitors connection health and immediately forces actuators to neutral/safe positions if packets drop or the client disconnects.
- **Broad ESP32 Support**: Compatible with classic Xtensa (`ESP32`, `S2`, `S3`) and modern RISC-V (`C2`, `C3`, `C6`) chips.

## Prerequisites

- **Rust 1.95+** with the `rust-src` component installed
- **espflash 4.x** for flashing and viewing `defmt` logs
- **RISC-V targets (ESP32-C2, C3, C6):**
  ```sh
  rustup target add riscv32imc-unknown-none-elf riscv32imac-unknown-none-elf
  ```
- **Xtensa targets (ESP32, S2, S3):** 
  ```sh
  cargo install espup --locked && espup install && . $HOME/export-esp.sh
  ```
- **Flutter SDK** to build and run the mobile client: [official installation guide](https://docs.flutter.dev/install)

## Hardware & Pinout

### Supported Chips

> [!TIP]
> **Recommended Hardware:** **Seeed Studio XIAO** boards (e.g., XIAO ESP32-C3) are strongly recommended. 
> They are ultra-compact, include an external U.FL antenna connector (dramatically improving Wi-Fi range 
> and packet stability), and do not suffer from RF power brownouts common on generic `SuperMini` clones.

| Chip | Cargo Feature | Target Triple | Toolchain |
| :--- | :--- | :--- | :--- |
| **ESP32** | `esp32` | `xtensa-esp32-none-elf` | `+esp` |
| **ESP32-C2** | `esp32c2` | `riscv32imc-unknown-none-elf` | `stable` |
| **ESP32-C3** *(Default)* | `esp32c3` | `riscv32imc-unknown-none-elf` | `stable` |
| **ESP32-C6** | `esp32c6` | `riscv32imac-unknown-none-elf` | `stable` |
| **ESP32-S2** | `esp32s2` | `xtensa-esp32s2-none-elf` | `+esp` |
| **ESP32-S3** | `esp32s3` | `xtensa-esp32s3-none-elf` | `+esp` |

> [!WARNING]
> `ESP32-C5`, `C61`, `S31`, `H2`, and `P4` are currently **unsupported** due to missing LEDC PWM drivers or lack of Wi-Fi hardware.

### Default Pinout

| Function | `ESP32-C2 / C3 / C6 / S2 / S3` | Classic `ESP32` (DevKit V1) | Description |
| :--- | :--- | :--- | :--- |
| **Servo** | `GPIO4` | `GPIO13` | Steering servo PWM signal |
| **Motor IN1** | `GPIO5` | `GPIO14` | H-Bridge motor driver input 1 |
| **Motor IN2** | `GPIO6` | `GPIO27` | H-Bridge motor driver input 2 |

> [!NOTE]
> - **Modern chips (`C2/C3/C6/S2/S3`)**: `GPIO4`, `GPIO5`, and `GPIO6` are physically 
  adjacent on most DevKits and SuperMini boards, and they avoid boot-strapping side effects.
> - **Classic `ESP32`**: `GPIO13`, `GPIO14`, and `GPIO27` sit side-by-side on 
  standard headers while safely avoiding `GPIO12` (flash voltage strapping pin).

## Flashing

All firmware commands below are run from the `rrc-firmware/` directory.


> [!IMPORTANT]
> Because `esp32c3` is enabled by default, you **must** pass `--no-default-features` 
> when compiling for any other chip. Otherwise, compilation will fail due to conflicting chip features.

- ESP32-C3 (default):
```sh
cargo run
```

- ESP32-C6:
```sh
cargo run --no-default-features --features esp32c6 --target riscv32imac-unknown-none-elf
```

- ESP32-S3:
```sh
cargo +esp run --no-default-features --features esp32s3 --target xtensa-esp32s3-none-elf
```

> [!NOTE]
> For compact SuperMini boards, enable the `supermini` feature to cap Wi-Fi TX power.

- ESP32-C3 SuperMini:
```sh
cargo run --no-default-features --features esp32c3,supermini --target riscv32imc-unknown-none-elf
```

*Refer to the [Supported Chips](#supported-chips) table for target triples and features of other boards.*

## Mobile App

<img src="assets/images/app-showcase.png" alt="Rusty Rocket Car app"/>

All app commands below are run from the `rrc-app/` directory.

Update dependencies:
```sh
flutter pub get
```

If you want to run a Debug version for debugging or further development:
```sh
flutter run
```

If you want to build a Release version of the APK:
```sh
flutter build apk
```

## Control Protocol

Once powered on, the ESP32 creates a Wi-Fi Access Point and listens on **`192.168.4.1:8888`**. 
The mobile app streams **4-byte UDP packets** at **100 Hz** (every 10 ms):

| Byte Offset | Field | Type | Range / Value | Description |
| :--- | :--- | :--- | :--- | :--- |
| `0..=1` | **Magic** | `u16` | `0x5243` | ASCII `"RC"` header signature |
| `2` | **Throttle** | `i8` | `-100` to `100` | Motor speed & direction (`0` = stop) |
| `3` | **Steering** | `i8` | `-100` to `100` | Servo angle (`0` = center) |

*Any UDP datagram with an invalid byte length or mismatched magic header is silently discarded.*


## Configuration

- **Hardware & Network:** Runtime parameters (Wi-Fi credentials, GPIO pin assignments, 
  PWM limits, and smoothing factors) are configured in `rrc-firmware/src/bin/main.rs`.
- **Logging:** `DEFMT_LOG` (defaults to `info`) and runtime flags are 
  located in `rrc-firmware/.cargo/esp-config.toml`.

## Contributing

Interested in helping the project grow? Found a bug? 
Have a super cool idea that no one else has thought of?

> Contributions are welcome!

But, before opening a pull request, please ensure your changes pass 
formatting and linting checks (and that the project builds cleanly):

- **Firmware (`rrc-firmware/`):**
  ```sh
  cargo fmt --check
  cargo clippy --no-default-features --features <chip> --target <target>
  ```
- **Mobile App (`rrc-app/`):**
  ```sh
  dart format --output=none --set-exit-if-changed .
  flutter analyze
  ```

> And if you happen to be a soulless machine, take a look at [our guidelines for agents](AGENTS.md).

## License

This project is licensed under the [MIT License](LICENSE).
