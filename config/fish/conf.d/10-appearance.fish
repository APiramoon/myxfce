# Syntax highlighting and completion colours: restrained palette matching the desktop.
# Requires an interactive shell only.
status is-interactive; or return

set -g fish_color_normal e5e9f0
set -g fish_color_command 4cc9f0
set -g fish_color_keyword 7fdcf7
set -g fish_color_param c8ceda
set -g fish_color_option 8ec0ff
set -g fish_color_quote 9fd39a
set -g fish_color_redirection a78bfa
set -g fish_color_end a78bfa
set -g fish_color_operator a78bfa
set -g fish_color_error e27c8e
set -g fish_color_comment 6b7385
set -g fish_color_escape 7fdcf7
set -g fish_color_autosuggestion 6b7385
set -g fish_color_cancel --reverse
set -g fish_color_search_match --background=2a3442
set -g fish_color_selection --background=2a3442
set -g fish_color_valid_path --underline
set -g fish_color_cwd 4cc9f0
set -g fish_color_cwd_root e27c8e

set -g fish_pager_color_progress 6b7385
set -g fish_pager_color_prefix 4cc9f0
set -g fish_pager_color_completion e5e9f0
set -g fish_pager_color_description 8a92a3
set -g fish_pager_color_selected_background --background=2a3442
set -g fish_pager_color_selected_prefix 4cc9f0
set -g fish_pager_color_selected_completion e5e9f0
