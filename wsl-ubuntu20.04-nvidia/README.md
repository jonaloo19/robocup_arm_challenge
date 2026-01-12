# Ubuntu 20.04 with NVIDIA GPU on Windows 11 (WSL2)

This guide provides a **step-by-step walkthrough** for deploying **Ubuntu 20.04.6 LTS with NVIDIA GPU acceleration** using **Windows Subsystem for Linux (WSL2)** on **Windows 11**.  
It is intended for users running **graphics-intensive Linux applications** (e.g. Gazebo, RViz, OpenGL tools, ROS) inside WSL.

---

## Machine Configuration Used

> The steps below are validated on the following hardware and software configuration.

- **Laptop:** Dell XPS 15 9510  
- **Host OS:** Windows 11 Pro (Build 26100)  
- **GPU:** NVIDIA GeForce RTX 3050 Ti (Laptop)  
- **NVIDIA Driver:** 591.74 (Windows)  
- **WSL Distribution:** Ubuntu 20.04.6 LTS  

> ⚠️ Other NVIDIA GPUs should work similarly, but behaviour may vary slightly depending on driver versions.

---

## Table of Contents

- [Step 1. Install NVIDIA GPU Driver on Windows 11](#step-1-install-nvidia-gpu-driver-on-windows-11)
- [Step 2. Install WSL](#step-2-install-wsl)
- [Step 3. Install Ubuntu 20.04](#step-3-install-ubuntu-2004)
- [Step 4. Configure NVIDIA GPU Support inside WSL](#step-4-configure-nvidia-gpu-support-inside-wsl)


---

## Step 1. Install NVIDIA GPU Driver on Windows 11

> **Only required if your machine has an NVIDIA GPU.**  
> WSL GPU acceleration relies entirely on the **Windows-side NVIDIA driver**.

1. Visit the official NVIDIA driver download page:  
   https://www.nvidia.com/Download/index.aspx

2. Download and install the latest recommended driver.

![NVIDIA Download](image1.png)

4. Reboot Windows after installation completes.

---

## Step 2. Install WSL

1. Open **PowerShell or Windows Terminal as Administrator**  
   (Right-click Start → *Terminal (Admin)*)

2. Run:
```bash
wsl --install
```

3. Restart your system when prompted.

For more details, see the official documentation:  
https://learn.microsoft.com/en-us/windows/wsl/install

---

## Step 3. Install Ubuntu 20.04

Run the install command:

```bash
wsl --install -d Ubuntu-20.04
```

Alternative Web Download:
```bash
wsl --install --web-download -d Ubuntu-20.04
```

4. Launch Ubuntu and complete the initial user setup.

5. I have also configured Ubuntu 22.04.5 LTS to use the high-performance NVIDIA GeForce RTX 3050 Ti laptop GPU within the Windows 11 Graphics settings menu under System > Display > Graphic....see the screen below for detail.

![High-performance NVIDIA access](image2.png)

---

## Step 4. Configure NVIDIA GPU Support inside WSL

When running Ubuntu inside **WSL2**, Linux applications **do not access the NVIDIA GPU directly**.  
Instead, GPU acceleration is provided via a **Windows-managed passthrough stack**.

### WSL GPU Rendering Architecture

```text
Linux OpenGL application (e.g. Gazebo, RViz, glxinfo)
        ↓
Mesa OpenGL driver (Linux user space)
        ↓
Mesa D3D12 backend
        ↓
Direct3D 12 (Windows)
        ↓
NVIDIA Windows GPU driver
        ↓
Physical NVIDIA GPU
```

---

### 4.1 Verify GPU Access from Ubuntu

Install Mesa utilities:

```bash
sudo apt update
sudo apt install mesa-utils -y
```

Check GPU visibility and the D3D12 bridge:

```bash
nvidia-smi
ls /usr/lib/wsl/lib/libd3d12.so
glxinfo | grep -E "OpenGL vendor|OpenGL renderer|OpenGL version"
```

![D3D12 Bridge](image3.png)

---

### 4.2 Check the OpenGL core profile

```bash
glxinfo -B
```
![OpenGL Core Profile](image4.png)

### 4.2 Set Mesa to Use the NVIDIA Adapter and the OpenGL version

Add the following to your `~/.bashrc`:

```bash
# ---- WSL2 NVIDIA / Mesa D3D12 configuration ----

# Set Mesa to use the D3D12 backend
export MESA_LOADER_DRIVER_OVERRIDE=d3d12
export MESA_D3D12_DEFAULT_ADAPTER_NAME=NVIDIA

# Disable software rendering fallback
export LIBGL_ALWAYS_SOFTWARE=0
export LIBGL_ALWAYS_INDIRECT=0

# Match Mesa-reported OpenGL capabilities
export MESA_GL_VERSION_OVERRIDE=3.3
export MESA_GLSL_VERSION_OVERRIDE=330

glxinfo -B | grep "Device"

```

Reload and verify:

Run:
```bash
source ~/.bashrc
```

You should see:
```text
Device: D3D12 (NVIDIA GeForce RTX 3050 Ti Laptop GPU) (0xffffffff)
```

---

## Notes

- **Do NOT install NVIDIA Linux drivers inside WSL**
- All GPU support is provided by **Windows drivers + WSL D3D12**
- This setup works for **OpenGL-based tools** (Gazebo, RViz, GLX apps)
- CUDA workloads are supported separately via `nvidia-smi` passthrough

---
