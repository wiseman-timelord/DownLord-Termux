#!/usr/bin/env python3
# launcher.py - Termux-only entry point for DownLord

print("Starting launcher imports...")
import os
import sys
import time
from pathlib import Path
from typing import Dict

# Force Linux/Termux platform
from scripts import temporary
temporary.PLATFORM = "linux"

from scripts.configure import Config_Manager, get_downloads_path, check_environment
from scripts.interface import prompt_for_download, display_error
from scripts.manage import handle_orphaned_files
from scripts.temporary import APP_TITLE, BASE_DIR, TEMP_DIR

print("Launcher imports complete.")


def initialize_startup() -> Dict:
    """Initialize application for Termux / Linux."""
    print(f"Initializing {APP_TITLE} (Termux)...")

    if not check_environment():
        print("Environment issues detected. Exiting...")
        time.sleep(3)
        sys.exit(1)

    config = Config_Manager.load()
    handle_orphaned_files(config)

    downloads_location_str = config.get("downloads_location", "downloads")
    downloads_path = Path(downloads_location_str)
    if not downloads_path.is_absolute():
        downloads_path = BASE_DIR / downloads_path
    downloads_path = downloads_path.resolve()

    try:
        downloads_path.mkdir(parents=True, exist_ok=True)
        TEMP_DIR.mkdir(parents=True, exist_ok=True)
    except Exception as e:
        print(f"Error creating directories: {e}")
        sys.exit(1)

    print("Startup initialization complete.")
    return config


def main():
    print("Starting DownLord (Termux edition)...")
    try:
        config = initialize_startup()
        if not config:
            display_error("Failed to initialize application")
            time.sleep(3)
            return
        prompt_for_download()
    except KeyboardInterrupt:
        print("\nOperation cancelled by user.")
    except Exception as e:
        display_error(f"Unexpected error: {e}")
        time.sleep(3)


if __name__ == "__main__":
    main()
