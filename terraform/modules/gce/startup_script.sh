#!/bin/bash
sudo apt-get update
sudo apt -y install wget git python3 

curl https://raw.githubusercontent.com/GoogleCloudPlatform/compute-gpu-installation/main/linux/install_gpu_driver.py --output install_gpu_driver.py
sudo python3 install_gpu_driver.py

sudo apt -y install python3-venv python3-pip
sudo apt-get install -y python3-opencv

git clone  https://github.com/AUTOMATIC1111/stable-diffusion-webui.git

stable-diffusion-webui/webui.sh --listen --xformers 
