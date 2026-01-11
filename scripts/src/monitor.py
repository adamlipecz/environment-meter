"""Serial monitor with auto-reconnect for CircuitPython devices."""

import argparse
import glob
import sys
import time

try:
    import serial
    from serial.tools import list_ports
except Exception:
    print("Error: pyserial is required.")
    print("Install with: ./.venv/bin/pip install pyserial")
    sys.exit(1)

BAUD = 115200


def parse_args():
    parser = argparse.ArgumentParser(
        description="Monitor CircuitPython serial output with auto-reconnect."
    )
    parser.add_argument(
        "--no-reset",
        action="store_true",
        help="Do not reset the board when connecting.",
    )
    return parser.parse_args()


def find_port():
    ports = list(list_ports.comports())
    preferred_prefixes = (
        "/dev/tty.usbmodem",
        "/dev/cu.usbmodem",
        "/dev/tty.usbserial",
        "/dev/cu.usbserial",
        "/dev/ttyACM",
        "/dev/ttyUSB",
    )
    blocked_prefixes = (
        "/dev/tty.debug-console",
        "/dev/tty.Bluetooth-",
        "/dev/cu.debug-console",
        "/dev/cu.Bluetooth-",
    )

    for port in ports:
        dev = port.device
        if dev.startswith(blocked_prefixes):
            continue
        if dev.startswith(preferred_prefixes):
            return dev

    patterns = [
        "/dev/tty.usbmodem*",
        "/dev/cu.usbmodem*",
        "/dev/tty.usbserial*",
        "/dev/cu.usbserial*",
        "/dev/ttyACM*",
        "/dev/ttyUSB*",
    ]
    for pattern in patterns:
        matches = glob.glob(pattern)
        if matches:
            return sorted(matches)[0]
    return None


def reset_board(ser):
    try:
        ser.dtr = False
        ser.rts = True
        time.sleep(0.1)
        ser.dtr = True
        ser.rts = False
        time.sleep(0.2)
    except Exception:
        pass

    try:
        # Ctrl+C to interrupt, Ctrl+D to soft reboot in CircuitPython
        ser.write(b"\x03\x03")
        ser.flush()
        time.sleep(0.1)
        ser.write(b"\x04")
        ser.flush()
        time.sleep(0.2)
    except Exception:
        pass

    try:
        ser.reset_input_buffer()
    except Exception:
        pass


def main():
    args = parse_args()
    print("Monitoring serial output (auto-reconnect). Press Ctrl+C to exit.")
    last_port = None

    while True:
        port = find_port()
        if not port:
            if last_port is not None:
                print("Waiting for device...")
                last_port = None
            time.sleep(1)
            continue

        if port != last_port:
            print(f"Connecting to {port} at {BAUD}...")
            last_port = port

        try:
            with serial.Serial(port, BAUD, timeout=0.5) as ser:
                if not args.no_reset:
                    print("Resetting board...")
                    reset_board(ser)
                while True:
                    data = ser.read(ser.in_waiting or 1)
                    if data:
                        sys.stdout.buffer.write(data)
                        sys.stdout.buffer.flush()
        except KeyboardInterrupt:
            print("\nExiting.")
            sys.exit(0)
        except (serial.SerialException, OSError) as exc:
            print(f"\nDisconnected ({exc}). Reconnecting...")
            time.sleep(1)


if __name__ == "__main__":
    main()
