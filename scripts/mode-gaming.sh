#!/bin/sh
ps -aux \
  | grep -e "/usr/bin/gnome-calendar\|/usr/bin/gnome-software\|/usr/bin/gnome-clocks\|/usr/bin/nautilus" \
  | grep -v "grep" \
  | awk '{print $2}' \
  | xargs kill -15
