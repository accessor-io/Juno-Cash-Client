#!/usr/bin/env python3
"""
Juno Cash Installation Wizard
Cross-platform installer for macOS, Linux, and Windows
"""

import os
import sys
import platform
import subprocess
import json
import urllib.request
import urllib.error
import shutil
import threading
import time
from pathlib import Path
from typing import Optional, Tuple, Dict, List

try:
    import tkinter as tk
    from tkinter import ttk, messagebox, scrolledtext
except ImportError:
    print("ERROR: tkinter is not available. Please install Python with tkinter support.")
    sys.exit(1)

# Configuration
GITHUB_REPO = "junocash/junocash"
GITHUB_RELEASES_URL = f"https://api.github.com/repos/{GITHUB_REPO}/releases/latest"

# Platform-specific paths
if platform.system() == "Windows":
    INSTALL_DIR = os.path.join(os.environ.get("LOCALAPPDATA", ""), "JunoCash")
    CONFIG_DIR = os.path.join(os.environ.get("APPDATA", ""), "JunoCash")
    BIN_DIR = os.path.join(INSTALL_DIR, "bin")
    DOWNLOADS_DIR = os.path.join(os.environ.get("USERPROFILE", ""), "Downloads")
elif platform.system() == "Darwin":  # macOS
    INSTALL_DIR = os.path.join(os.path.expanduser("~"), "Applications", "JunoCash")
    CONFIG_DIR = os.path.join(os.path.expanduser("~"), ".junocash")
    BIN_DIR = os.path.join(INSTALL_DIR, "bin")
    DOWNLOADS_DIR = os.path.join(os.path.expanduser("~"), "Downloads")
else:  # Linux
    INSTALL_DIR = os.path.join(os.path.expanduser("~"), ".local", "share", "junocash")
    CONFIG_DIR = os.path.join(os.path.expanduser("~"), ".junocash")
    BIN_DIR = os.path.join(INSTALL_DIR, "bin")
    DOWNLOADS_DIR = os.path.join(os.path.expanduser("~"), "Downloads")

CONFIG_FILE = os.path.join(CONFIG_DIR, "junocashd.conf")


class InstallerWizard:
    def __init__(self, root):
        self.root = root
        self.root.title("Juno Cash Installation Wizard")
        self.root.geometry("800x600")
        self.root.resizable(True, True)
        
        # State
        self.os_type = platform.system()
        self.arch = platform.machine()
        self.release_info = None
        self.download_url = None
        self.download_path = None
        self.rpc_username = None
        self.rpc_password = None
        self.backup_enabled = False
        self.backup_dir = None
        
        # Create main container
        self.container = ttk.Frame(root, padding="10")
        self.container.pack(fill=tk.BOTH, expand=True)
        
        # Create notebook for wizard steps
        self.notebook = ttk.Notebook(self.container)
        self.notebook.pack(fill=tk.BOTH, expand=True)
        
        # Create pages
        self.create_welcome_page()
        self.create_download_page()
        self.create_config_page()
        self.create_backup_page()
        self.create_install_page()
        self.create_complete_page()
        
        # Start on welcome page
        self.notebook.select(0)
        
    def create_welcome_page(self):
        frame = ttk.Frame(self.notebook, padding="20")
        self.notebook.add(frame, text="Welcome")
        
        title = ttk.Label(frame, text="Juno Cash Installation Wizard", 
                         font=("Arial", 16, "bold"))
        title.pack(pady=10)
        
        info_text = f"""
Welcome to the Juno Cash installation wizard.

This wizard will guide you through installing Juno Cash on your system.

System Information:
  Operating System: {self.os_type}
  Architecture: {self.arch}
  Install Directory: {INSTALL_DIR}
  Config Directory: {CONFIG_DIR}

Click "Next" to continue.
        """
        
        info = ttk.Label(frame, text=info_text.strip(), justify=tk.LEFT)
        info.pack(pady=20, padx=20)
        
        btn_frame = ttk.Frame(frame)
        btn_frame.pack(side=tk.BOTTOM, pady=10)
        
        next_btn = ttk.Button(btn_frame, text="Next >", 
                              command=lambda: self.notebook.select(1))
        next_btn.pack(side=tk.RIGHT, padx=5)
        
    def create_download_page(self):
        frame = ttk.Frame(self.notebook, padding="20")
        self.notebook.add(frame, text="Download")
        
        title = ttk.Label(frame, text="Download Juno Cash", 
                         font=("Arial", 14, "bold"))
        title.pack(pady=10)
        
        self.download_status = ttk.Label(frame, text="Ready to download")
        self.download_status.pack(pady=10)
        
        self.progress = ttk.Progressbar(frame, mode='indeterminate')
        self.progress.pack(fill=tk.X, pady=10, padx=20)
        
        self.download_log = scrolledtext.ScrolledText(frame, height=10, width=70)
        self.download_log.pack(fill=tk.BOTH, expand=True, pady=10, padx=20)
        
        btn_frame = ttk.Frame(frame)
        btn_frame.pack(side=tk.BOTTOM, pady=10)
        
        self.download_btn = ttk.Button(btn_frame, text="Download", 
                                       command=self.start_download)
        self.download_btn.pack(side=tk.LEFT, padx=5)
        
        prev_btn = ttk.Button(btn_frame, text="< Previous", 
                             command=lambda: self.notebook.select(0))
        prev_btn.pack(side=tk.LEFT, padx=5)
        
        self.next_download_btn = ttk.Button(btn_frame, text="Next >", 
                                            command=lambda: self.notebook.select(2),
                                            state=tk.DISABLED)
        self.next_download_btn.pack(side=tk.RIGHT, padx=5)
        
    def create_config_page(self):
        frame = ttk.Frame(self.notebook, padding="20")
        self.notebook.add(frame, text="Configuration")
        
        title = ttk.Label(frame, text="RPC Configuration", 
                         font=("Arial", 14, "bold"))
        title.pack(pady=10)
        
        info = ttk.Label(frame, 
                        text="Configure RPC credentials for Juno Cash daemon.\n"
                             "These are used to communicate with the daemon.",
                        justify=tk.LEFT)
        info.pack(pady=10)
        
        # Username
        user_frame = ttk.Frame(frame)
        user_frame.pack(fill=tk.X, pady=5, padx=20)
        ttk.Label(user_frame, text="RPC Username:").pack(side=tk.LEFT, padx=5)
        self.username_entry = ttk.Entry(user_frame, width=30)
        self.username_entry.pack(side=tk.LEFT, padx=5, fill=tk.X, expand=True)
        self.username_entry.insert(0, "junocashrpc")
        
        # Password
        pass_frame = ttk.Frame(frame)
        pass_frame.pack(fill=tk.X, pady=5, padx=20)
        ttk.Label(pass_frame, text="RPC Password:").pack(side=tk.LEFT, padx=5)
        self.password_entry = ttk.Entry(pass_frame, width=30, show="*")
        self.password_entry.pack(side=tk.LEFT, padx=5, fill=tk.X, expand=True)
        
        # Generate password button
        gen_pass_btn = ttk.Button(frame, text="Generate Secure Password", 
                                  command=self.generate_password)
        gen_pass_btn.pack(pady=10)
        
        # Port info
        port_info = ttk.Label(frame, 
                             text=f"RPC Port: 8332 (default)\n"
                                  f"RPC will bind to: 127.0.0.1 (localhost only)",
                             justify=tk.LEFT)
        port_info.pack(pady=10)
        
        btn_frame = ttk.Frame(frame)
        btn_frame.pack(side=tk.BOTTOM, pady=10)
        
        prev_btn = ttk.Button(btn_frame, text="< Previous", 
                             command=lambda: self.notebook.select(1))
        prev_btn.pack(side=tk.LEFT, padx=5)
        
        next_btn = ttk.Button(btn_frame, text="Next >", 
                             command=lambda: self.notebook.select(3))
        next_btn.pack(side=tk.RIGHT, padx=5)
        
    def create_backup_page(self):
        frame = ttk.Frame(self.notebook, padding="20")
        self.notebook.add(frame, text="Backup")
        
        title = ttk.Label(frame, text="Wallet Backup Configuration", 
                         font=("Arial", 14, "bold"))
        title.pack(pady=10)
        
        info = ttk.Label(frame, 
                        text="Configure automatic wallet backups to protect your funds.",
                        justify=tk.LEFT)
        info.pack(pady=10)
        
        # Enable backup checkbox
        self.backup_var = tk.BooleanVar(value=True)
        backup_check = ttk.Checkbutton(frame, text="Enable automatic wallet backups", 
                                      variable=self.backup_var)
        backup_check.pack(pady=10)
        
        # Backup directory
        backup_dir_frame = ttk.Frame(frame)
        backup_dir_frame.pack(fill=tk.X, pady=5, padx=20)
        ttk.Label(backup_dir_frame, text="Backup Directory:").pack(side=tk.LEFT, padx=5)
        self.backup_dir_entry = ttk.Entry(backup_dir_frame, width=40)
        default_backup = os.path.join(os.path.expanduser("~"), "JunoCashBackups")
        self.backup_dir_entry.insert(0, default_backup)
        self.backup_dir_entry.pack(side=tk.LEFT, padx=5, fill=tk.X, expand=True)
        
        browse_btn = ttk.Button(backup_dir_frame, text="Browse...", 
                               command=self.browse_backup_dir)
        browse_btn.pack(side=tk.LEFT, padx=5)
        
        # Schedule info
        schedule_info = ttk.Label(frame, 
                                 text="Backups will be scheduled daily at 2:00 AM",
                                 justify=tk.LEFT)
        schedule_info.pack(pady=10)
        
        btn_frame = ttk.Frame(frame)
        btn_frame.pack(side=tk.BOTTOM, pady=10)
        
        prev_btn = ttk.Button(btn_frame, text="< Previous", 
                             command=lambda: self.notebook.select(2))
        prev_btn.pack(side=tk.LEFT, padx=5)
        
        next_btn = ttk.Button(btn_frame, text="Next >", 
                             command=lambda: self.notebook.select(4))
        next_btn.pack(side=tk.RIGHT, padx=5)
        
    def create_install_page(self):
        frame = ttk.Frame(self.notebook, padding="20")
        self.notebook.add(frame, text="Install")
        
        title = ttk.Label(frame, text="Installation", 
                         font=("Arial", 14, "bold"))
        title.pack(pady=10)
        
        self.install_status = ttk.Label(frame, text="Ready to install")
        self.install_status.pack(pady=10)
        
        self.install_progress = ttk.Progressbar(frame, mode='indeterminate')
        self.install_progress.pack(fill=tk.X, pady=10, padx=20)
        
        self.install_log = scrolledtext.ScrolledText(frame, height=10, width=70)
        self.install_log.pack(fill=tk.BOTH, expand=True, pady=10, padx=20)
        
        btn_frame = ttk.Frame(frame)
        btn_frame.pack(side=tk.BOTTOM, pady=10)
        
        self.install_btn = ttk.Button(btn_frame, text="Install", 
                                     command=self.start_installation)
        self.install_btn.pack(side=tk.LEFT, padx=5)
        
        prev_btn = ttk.Button(btn_frame, text="< Previous", 
                             command=lambda: self.notebook.select(3))
        prev_btn.pack(side=tk.LEFT, padx=5)
        
        self.next_install_btn = ttk.Button(btn_frame, text="Next >", 
                                           command=lambda: self.notebook.select(5),
                                           state=tk.DISABLED)
        self.next_install_btn.pack(side=tk.RIGHT, padx=5)
        
    def create_complete_page(self):
        frame = ttk.Frame(self.notebook, padding="20")
        self.notebook.add(frame, text="Complete")
        
        title = ttk.Label(frame, text="Installation Complete!", 
                         font=("Arial", 16, "bold"))
        title.pack(pady=20)
        
        success_text = f"""
Juno Cash has been successfully installed!

Installation Details:
  Install Directory: {INSTALL_DIR}
  Config Directory: {CONFIG_DIR}
  RPC Username: (configured)
  Backup Enabled: (configured)

Next Steps:
  1. The Juno Cash daemon should be starting automatically
  2. Wait for the blockchain to sync (this may take several hours)
  3. Use the command line tools or GUI to interact with your wallet

You can now close this wizard.
        """
        
        success_label = ttk.Label(frame, text=success_text.strip(), justify=tk.LEFT)
        success_label.pack(pady=20, padx=20)
        
        btn_frame = ttk.Frame(frame)
        btn_frame.pack(side=tk.BOTTOM, pady=10)
        
        close_btn = ttk.Button(btn_frame, text="Close", command=self.root.quit)
        close_btn.pack(padx=5)
        
    def log(self, text, widget=None):
        """Add text to log widget"""
        if widget is None:
            widget = self.install_log
        widget.insert(tk.END, f"{text}\n")
        widget.see(tk.END)
        self.root.update()
        
    def detect_platform_info(self) -> Tuple[str, str]:
        """Detect OS and architecture"""
        os_type = platform.system()
        arch = platform.machine()
        
        # Normalize architecture names
        if arch in ["x86_64", "AMD64"]:
            arch = "x86_64"
        elif arch in ["arm64", "aarch64"]:
            arch = "arm64"
            
        return os_type, arch
        
    def get_download_url(self) -> Optional[str]:
        """Fetch download URL from GitHub"""
        try:
            self.log("Fetching release information from GitHub...", self.download_log)
            with urllib.request.urlopen(GITHUB_RELEASES_URL) as response:
                data = json.loads(response.read())
                
            self.release_info = data
            tag = data.get("tag_name", "unknown")
            self.log(f"Found release: {tag}", self.download_log)
            
            # Determine file pattern based on OS and architecture
            os_type, arch = self.detect_platform_info()
            
            # Build search patterns
            patterns = []
            if os_type == "Windows":
                patterns = [
                    f"*-windows-{arch}.exe",
                    f"*-windows-{arch}.zip",
                    "*-windows-x86_64.exe",
                    "*-windows-x86_64.zip",
                    "*.exe",
                    "*.zip"
                ]
            elif os_type == "Darwin":
                patterns = [
                    f"*-macos-{arch}.dmg",
                    f"*-macos-{arch}.zip",
                    "*-macos-x86_64.dmg",  # Fallback for Intel
                    "*-macos-arm64.dmg"     # Fallback for Apple Silicon
                ]
            else:  # Linux
                patterns = [
                    f"*-linux-{arch}.tar.gz",
                    f"*-linux-{arch}.zip",
                    "*-linux-x86_64.tar.gz",
                    "*-linux-arm64.tar.gz",
                    "*-linux.tar.gz"
                ]
            
            # Find matching asset
            assets = data.get("assets", [])
            for pattern in patterns:
                for asset in assets:
                    url = asset.get("browser_download_url", "")
                    name = asset.get("name", "").lower()
                    
                    # Check if URL or name matches pattern
                    pattern_lower = pattern.lower().replace("*", "")
                    if pattern_lower in url.lower() or pattern_lower in name:
                        self.download_url = url
                        filename = asset.get("name", "unknown")
                        self.log(f"Found download: {filename}", self.download_log)
                        return url
                    
            self.log(f"ERROR: Could not find download for {os_type} {arch}", self.download_log)
            self.log(f"Searched pattern: {pattern}", self.download_log)
            return None
            
        except Exception as e:
            self.log(f"ERROR: Failed to fetch release info: {e}", self.download_log)
            return None
            
    def download_file(self, url: str, dest: str) -> bool:
        """Download file with progress"""
        try:
            self.log(f"Downloading from: {url}", self.download_log)
            self.log(f"Saving to: {dest}", self.download_log)
            
            def show_progress(block_num, block_size, total_size):
                downloaded = block_num * block_size
                percent = min(100, (downloaded * 100) // total_size) if total_size > 0 else 0
                self.log(f"Progress: {percent}%", self.download_log)
                
            urllib.request.urlretrieve(url, dest, show_progress)
            self.log("Download complete!", self.download_log)
            return True
            
        except Exception as e:
            self.log(f"ERROR: Download failed: {e}", self.download_log)
            return False
            
    def start_download(self):
        """Start download in background thread"""
        self.download_btn.config(state=tk.DISABLED)
        self.progress.start()
        self.download_status.config(text="Downloading...")
        
        def download_thread():
            try:
                url = self.get_download_url()
                if not url:
                    self.log("ERROR: Could not determine download URL", self.download_log)
                    return
                    
                filename = os.path.basename(url.split("?")[0])
                self.download_path = os.path.join(DOWNLOADS_DIR, filename)
                
                if self.download_file(url, self.download_path):
                    self.download_status.config(text="Download complete!")
                    self.next_download_btn.config(state=tk.NORMAL)
                else:
                    self.download_status.config(text="Download failed")
                    self.download_btn.config(state=tk.NORMAL)
                    
            except Exception as e:
                self.log(f"ERROR: {e}", self.download_log)
                self.download_status.config(text="Download failed")
                self.download_btn.config(state=tk.NORMAL)
            finally:
                self.progress.stop()
                
        threading.Thread(target=download_thread, daemon=True).start()
        
    def generate_password(self):
        """Generate secure random password"""
        import secrets
        import string
        
        alphabet = string.ascii_letters + string.digits + "!@#$%^&*"
        password = ''.join(secrets.choice(alphabet) for _ in range(24))
        self.password_entry.delete(0, tk.END)
        self.password_entry.insert(0, password)
        
    def browse_backup_dir(self):
        """Browse for backup directory"""
        from tkinter import filedialog
        directory = filedialog.askdirectory(initialdir=self.backup_dir_entry.get())
        if directory:
            self.backup_dir_entry.delete(0, tk.END)
            self.backup_dir_entry.insert(0, directory)
            
    def start_installation(self):
        """Start installation in background thread"""
        self.install_btn.config(state=tk.DISABLED)
        self.install_progress.start()
        self.install_status.config(text="Installing...")
        
        # Get configuration values
        self.rpc_username = self.username_entry.get()
        self.rpc_password = self.password_entry.get()
        self.backup_enabled = self.backup_var.get()
        self.backup_dir = self.backup_dir_entry.get()
        
        def install_thread():
            try:
                self.install_juno_cash()
                self.install_status.config(text="Installation complete!")
                self.next_install_btn.config(state=tk.NORMAL)
            except Exception as e:
                self.log(f"ERROR: Installation failed: {e}", self.install_log)
                self.install_status.config(text="Installation failed")
                self.install_btn.config(state=tk.NORMAL)
            finally:
                self.install_progress.stop()
                
        threading.Thread(target=install_thread, daemon=True).start()
        
    def install_juno_cash(self):
        """Perform the actual installation"""
        os_type, arch = self.detect_platform_info()
        
        self.log(f"Installing for {os_type} {arch}...", self.install_log)
        
        # Create directories
        self.log("Creating directories...", self.install_log)
        os.makedirs(INSTALL_DIR, exist_ok=True)
        os.makedirs(BIN_DIR, exist_ok=True)
        os.makedirs(CONFIG_DIR, exist_ok=True)
        
        # Extract/install binaries based on platform
        if os_type == "Windows":
            self.install_windows()
        elif os_type == "Darwin":
            self.install_macos()
        else:  # Linux
            self.install_linux()
            
        # Create configuration
        self.create_config()
        
        # Setup PATH
        self.setup_path()
        
        # Setup backup if enabled
        if self.backup_enabled:
            self.setup_backup()
            
        # Start daemon
        self.start_daemon()
        
    def install_windows(self):
        """Install on Windows"""
        self.log("Extracting Windows binaries...", self.install_log)
        # Windows typically uses .exe or .zip files
        # Extract or copy binaries to BIN_DIR
        if self.download_path and self.download_path.endswith('.exe'):
            # Copy executable
            shutil.copy2(self.download_path, BIN_DIR)
        elif self.download_path and self.download_path.endswith('.zip'):
            import zipfile
            with zipfile.ZipFile(self.download_path, 'r') as zip_ref:
                zip_ref.extractall(INSTALL_DIR)
        self.log("Windows installation complete", self.install_log)
        
    def install_macos(self):
        """Install on macOS"""
        self.log("Mounting DMG...", self.install_log)
        # Mount DMG
        mount_cmd = ["hdiutil", "attach", self.download_path, "-nobrowse", "-quiet"]
        result = subprocess.run(mount_cmd, capture_output=True, text=True)
        
        if result.returncode != 0:
            raise Exception(f"Failed to mount DMG: {result.stderr}")
            
        # Find mount point
        mount_output = result.stdout
        mount_point = None
        for line in mount_output.split('\n'):
            if '/Volumes' in line:
                mount_point = line.split('\t')[-1].strip()
                break
                
        if not mount_point:
            raise Exception("Could not find DMG mount point")
            
        self.log(f"Mounted at: {mount_point}", self.install_log)
        
        try:
            # Copy binaries
            app_path = None
            for item in os.listdir(mount_point):
                if 'Juno' in item or 'junocash' in item.lower():
                    app_path = os.path.join(mount_point, item)
                    break
                    
            if app_path and os.path.isdir(app_path):
                # Look for bin directory inside app
                bin_src = os.path.join(app_path, "bin")
                if os.path.exists(bin_src):
                    self.log("Copying binaries...", self.install_log)
                    shutil.copytree(bin_src, BIN_DIR, dirs_exist_ok=True)
                else:
                    # Copy entire app
                    shutil.copytree(app_path, os.path.join(INSTALL_DIR, os.path.basename(app_path)), 
                                  dirs_exist_ok=True)
            else:
                # Look for bin directory directly
                bin_src = os.path.join(mount_point, "bin")
                if os.path.exists(bin_src):
                    shutil.copytree(bin_src, BIN_DIR, dirs_exist_ok=True)
                    
            # Remove quarantine attributes
            self.log("Removing quarantine attributes...", self.install_log)
            for root, dirs, files in os.walk(BIN_DIR):
                for file in files:
                    file_path = os.path.join(root, file)
                    subprocess.run(["xattr", "-d", "com.apple.quarantine", file_path], 
                                 capture_output=True)
                    
        finally:
            # Unmount DMG
            self.log("Unmounting DMG...", self.install_log)
            subprocess.run(["hdiutil", "detach", mount_point, "-quiet"], 
                         capture_output=True)
                         
        self.log("macOS installation complete", self.install_log)
        
    def install_linux(self):
        """Install on Linux"""
        self.log("Extracting Linux archive...", self.install_log)
        if self.download_path and self.download_path.endswith('.tar.gz'):
            import tarfile
            with tarfile.open(self.download_path, 'r:gz') as tar:
                tar.extractall(INSTALL_DIR)
        self.log("Linux installation complete", self.install_log)
        
    def create_config(self):
        """Create junocashd.conf"""
        self.log("Creating configuration file...", self.install_log)
        
        config_content = f"""# Juno Cash Configuration File
# Generated by Installation Wizard

# Data directory
datadir={CONFIG_DIR}

# RPC Configuration
server=1
rpcuser={self.rpc_username}
rpcpassword={self.rpc_password}
rpcport=8332
rpcbind=127.0.0.1
rpcallowip=127.0.0.1

# Network
testnet=0

# Additional options
daemon=1
"""
        
        with open(CONFIG_FILE, 'w') as f:
            f.write(config_content)
            
        # Set permissions (Unix-like)
        if self.os_type != "Windows":
            os.chmod(CONFIG_FILE, 0o600)
            
        self.log(f"Configuration saved to: {CONFIG_FILE}", self.install_log)
        
    def setup_path(self):
        """Add to PATH"""
        self.log("Setting up PATH...", self.install_log)
        
        if self.os_type == "Windows":
            # Add to user PATH via registry or environment
            # This is complex on Windows, may need admin rights
            self.log("Note: You may need to add to PATH manually on Windows", self.install_log)
        elif self.os_type == "Darwin":
            # Add to ~/.zshrc or ~/.bash_profile
            shell_rc = os.path.expanduser("~/.zshrc")
            if not os.path.exists(shell_rc):
                shell_rc = os.path.expanduser("~/.bash_profile")
                
            path_line = f'export PATH="$PATH:{BIN_DIR}"'
            
            with open(shell_rc, 'a') as f:
                f.write(f"\n# Juno Cash\n{path_line}\n")
            self.log(f"Added to PATH in {shell_rc}", self.install_log)
        else:  # Linux
            # Add to ~/.bashrc or ~/.profile
            shell_rc = os.path.expanduser("~/.bashrc")
            if not os.path.exists(shell_rc):
                shell_rc = os.path.expanduser("~/.profile")
                
            path_line = f'export PATH="$PATH:{BIN_DIR}"'
            
            with open(shell_rc, 'a') as f:
                f.write(f"\n# Juno Cash\n{path_line}\n")
            self.log(f"Added to PATH in {shell_rc}", self.install_log)
            
    def setup_backup(self):
        """Setup automatic backups"""
        self.log("Setting up automatic backups...", self.install_log)
        os.makedirs(self.backup_dir, exist_ok=True)
        
        # Create backup script
        backup_script = self.create_backup_script()
        script_path = os.path.join(INSTALL_DIR, "backup-wallet.sh")
        
        with open(script_path, 'w') as f:
            f.write(backup_script)
            
        if self.os_type != "Windows":
            os.chmod(script_path, 0o755)
            
        # Schedule backups (platform-specific)
        if self.os_type == "Darwin":
            self.setup_macos_backup(script_path)
        elif self.os_type != "Windows":
            self.setup_linux_backup(script_path)
        else:
            self.log("Windows backup scheduling requires Task Scheduler setup", self.install_log)
            
    def create_backup_script(self) -> str:
        """Create backup script content"""
        return f"""#!/bin/bash
# Juno Cash Wallet Backup Script

BACKUP_DIR="{self.backup_dir}"
CONFIG_DIR="{CONFIG_DIR}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="$BACKUP_DIR/wallet_backup_$TIMESTAMP.tar.gz"

mkdir -p "$BACKUP_DIR"

tar -czf "$BACKUP_FILE" \\
    "$CONFIG_DIR/wallet.dat" \\
    "$CONFIG_DIR/junocashd.conf" \\
    "$CONFIG_DIR/.rpc_credentials" 2>/dev/null

echo "Backup created: $BACKUP_FILE"
"""
        
    def setup_macos_backup(self, script_path: str):
        """Setup macOS launchd job"""
        plist_content = f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.junocash.backup</string>
    <key>ProgramArguments</key>
    <array>
        <string>{script_path}</string>
    </array>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Hour</key>
        <integer>2</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
</dict>
</plist>
"""
        
        plist_path = os.path.expanduser("~/Library/LaunchAgents/com.junocash.backup.plist")
        with open(plist_path, 'w') as f:
            f.write(plist_content)
            
        # Load launchd job
        subprocess.run(["launchctl", "load", plist_path], capture_output=True)
        self.log("macOS backup scheduled", self.install_log)
        
    def setup_linux_backup(self, script_path: str):
        """Setup Linux cron job"""
        cron_line = f"0 2 * * * {script_path}"
        
        # Try to add to crontab
        try:
            result = subprocess.run(["crontab", "-l"], capture_output=True, text=True)
            current_cron = result.stdout if result.returncode == 0 else ""
            
            if cron_line not in current_cron:
                new_cron = current_cron + "\n" + cron_line + "\n"
                process = subprocess.Popen(["crontab", "-"], stdin=subprocess.PIPE, text=True)
                process.communicate(new_cron)
                self.log("Linux backup scheduled", self.install_log)
        except Exception as e:
            self.log(f"Could not setup cron: {e}", self.install_log)
            
    def start_daemon(self):
        """Start Juno Cash daemon"""
        self.log("Starting Juno Cash daemon...", self.install_log)
        
        if self.os_type == "Windows":
            daemon_exe = os.path.join(BIN_DIR, "junocashd.exe")
        else:
            daemon_exe = os.path.join(BIN_DIR, "junocashd")
            
        if not os.path.exists(daemon_exe):
            self.log(f"WARNING: Daemon not found at {daemon_exe}", self.install_log)
            return
            
        # Start daemon
        try:
            if self.os_type == "Windows":
                subprocess.Popen([daemon_exe], creationflags=subprocess.CREATE_NEW_CONSOLE)
            else:
                subprocess.Popen([daemon_exe], stdout=subprocess.DEVNULL, 
                               stderr=subprocess.DEVNULL)
            self.log("Daemon started", self.install_log)
        except Exception as e:
            self.log(f"WARNING: Could not start daemon: {e}", self.install_log)


def main():
    # Check Python version
    if sys.version_info < (3, 6):
        print("ERROR: Python 3.6 or higher is required")
        sys.exit(1)
        
    root = tk.Tk()
    app = InstallerWizard(root)
    root.mainloop()


if __name__ == "__main__":
    main()
