# ---- Retro Orbit: readable username in the agnosterzak prompt ----
# agnosterzak draws "@user" in magenta on the yellow block, which washes out on
# the retro palettes. This keeps the same block but uses dark text (color 0).
# Remove the "Retro Orbit" source line from ~/.zshrc to undo.
if [[ "${ZSH_THEME:-}" == "agnosterzak" ]] && (( $+functions[prompt_segment] )); then
  prompt_context() {
    if [[ -n "$SSH_CLIENT" ]]; then
      prompt_segment magenta white "%{$fg_bold[white]%(!.%{%F{white}%}.)%}$USER@%m%{$fg_no_bold[white]%}"
    else
      prompt_segment yellow black "%{$fg_bold[black]%(!.%{%F{black}%}.)%}@$USER%{$fg_no_bold[black]%}"
    fi
  }
fi
