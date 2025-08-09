#!/bin/bash
set -e

# Change hostname to MASTER
hostnamectl set-hostname SLAVE
echo "SLAVE" >> /etc/hosts

# Update packages
apt-get update -y

sudo apt install -y openjdk-17-jdk