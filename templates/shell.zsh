# Written by fosforo, follows the wallpaper. home/zshrc reads it again when it changes.
ink=(accent '#{{accent}}' accent2 '#{{accent2}}' accent3 '#{{accent3}}' dim '#{{dim}}' line '#{{line}}' text '#{{text}}' alert '#{{alert}}' warn '#{{warn}}')

export FZF_DEFAULT_OPTS="--height=45% --layout=reverse --info=inline-right --no-separator --no-scrollbar --prompt='▸ ' --pointer='▸' --marker='+' --preview-window=border-left
--color=fg:#{{text}},fg+:#{{accent}}:bold,bg:-1,bg+:-1,gutter:-1,hl:#{{accent2}},hl+:#{{accent2}}:bold,query:#{{text}},prompt:#{{accent}},pointer:#{{accent}},marker:#{{warn}},info:#{{dim}},header:#{{dim}},spinner:#{{accent}},border:#{{line}},label:#{{dim}}"

typeset -gA ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES+=(
    command 'fg=#{{accent}}' builtin 'fg=#{{accent}}' alias 'fg=#{{accent}}' function 'fg=#{{accent}}' hashed-command 'fg=#{{accent}}'
    suffix-alias 'fg=#{{accent}}' autodirectory 'fg=#{{accent}},underline' precommand 'fg=#{{accent2}}' reserved-word 'fg=#{{accent2}}'
    unknown-token 'fg=#{{alert}}' path 'underline' globbing 'fg=#{{accent2}}' commandseparator 'fg=#{{dim}}' redirection 'fg=#{{dim}}'
    single-hyphen-option 'fg=#{{accent3}}' double-hyphen-option 'fg=#{{accent3}}' comment 'fg=#{{dim}}'
    single-quoted-argument 'fg=#{{warn}}' double-quoted-argument 'fg=#{{warn}}' dollar-quoted-argument 'fg=#{{warn}}'
)
HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND='fg=#{{on_accent}},bg=#{{accent}}'
HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND='fg=#{{alert}}'

() {
    local a='38;2;{{accent.rgb}}' b='38;2;{{accent2.rgb}}' c='38;2;{{accent3.rgb}}' d='38;2;{{dim.rgb}}'
    export LS_COLORS="di=1;${a//,/;}:ln=${c//,/;}:ex=${b//,/;}"
    export EZA_COLORS="$LS_COLORS:da=${d//,/;}:uu=${d//,/;}:gu=${d//,/;}:sn=${c//,/;}:sb=${c//,/;}"
    zstyle ':fzf-tab:*' group-colors $'\e['${d//,/;}m $'\e['${c//,/;}m $'\e['${b//,/;}m $'\e['${a//,/;}m
    zstyle ':fzf-tab:*' default-color $'\e[39m'
}
