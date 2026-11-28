# ---- Retro Orbit: white username in the agnosterzak prompt ----
# Same yellow block as the stock theme; only the "@user" text is white.
# Remove the "Retro Orbit" source line from ~/.zshrc to undo.
if [[ "${ZSH_THEME:-}" == "agnosterzak" ]] && (( $+functions[prompt_segment] )); then
  prompt_context() {
    if [[ -n "$SSH_CLIENT" ]]; then
      prompt_segment magenta white "%{$fg_bold[white]%(!.%{%F{white}%}.)%}$USER@%m%{$fg_no_bold[white]%}"
    else
      prompt_segment yellow "#FFFFFF" "%B@$USER%b"
    fi
  }
fi
