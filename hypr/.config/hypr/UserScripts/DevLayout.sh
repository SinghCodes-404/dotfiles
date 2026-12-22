#!/usr/bin/env bash
# Launch dev layout: terminal on ws1, browser on ws2 (SUPER SHIFT D)
# Windows open on whichever workspace is active, so wait for each one to appear before moving on.

window_count() { hyprctl clients -j | jq length; }

# wait until there are more windows than $1, for at most 10 seconds
wait_for_window() {
  local before="$1"
  for _ in {1..50}; do
    (($(window_count) > before)) && return 0
    sleep 0.2
  done
  return 1
}

hyprctl dispatch workspace 1
before=$(window_count)
alacritty &
wait_for_window "$before"

hyprctl dispatch workspace 2
before=$(window_count)
xdg-open "about:blank" &
wait_for_window "$before"

hyprctl dispatch workspace 1
