# Add this at start.
#!/bin/bash
#!/usr/bin/env bash


# Comment
#This is an inline Bash comment.
: '
This is a
very neat comment
in bash
'

# Variable
name="John"
name = "John"   # => Error (about space)

# Data
array
dict

# Loop
for
while

# condition
if

# functions
# arguments
# brace expansion
# shell execution / commands

• Section 1 – User Commands: Everyday programs and shell commands any normal user can run (such as ls(1), grep(1), or bash(1)).
• Section 2 – System Calls: Low-level functions provided directly by the Linux kernel for programmers (such as open(2) or fork(2)).
• Section 3 – Library Functions: Functions inside standard programming libraries like the C standard library (such as printf(3)).
• Section 4 – Special Files & Drivers: Device files usually found in /dev and hardware drivers (such as null(4) or tty(4)).
• Section 5 – File Formats & Configs: The structure and rules for configuration files (such as passwd(5) or fstab(5)).
• Section 6 – Games: Terminal games and screensavers.
• Section 7 – Miscellaneous: Overviews, conventions, protocols, and standards (such as regex(7) or ip(7)).
• Section 8 – System Administration: Commands and background services meant mainly for root or system administrators (such as tc-simple(8), iptables(8), or mount(8)).




