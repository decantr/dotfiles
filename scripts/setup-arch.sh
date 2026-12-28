#!/bin/sh
#
# Updates Arch and installs the basics.

sudo pacman -Syu

sudo pacman -Sy \
	openssh \
	\
	mise \
	tmux \
	vim \
	btop \
	nnn
