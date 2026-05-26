alias clr="printf '\033[2J\033[3J\033[1;1H'"
alias mp-back="cd $MP_DIR/back/"
alias mp-back-pull='mp-back && git pull --rebase --prune'

alias mp-config="cd $MP_DIR/config/"
alias mp-config-pull='mp-config && git pull --rebase --prune'

alias mp-logs="docker compose --env-file $MP_DIR/config/.env -f $MP_DIR/config/compose.logs.yaml"

alias mp-env="vim $MP_DIR/config/.env"