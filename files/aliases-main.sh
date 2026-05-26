alias mp="docker compose --env-file $MP_DIR/config/.env -f $MP_DIR/config/compose.yaml --profile sl-main"
alias mp-cli='mp exec -it cli'
alias mp-up='mp up -d --build'
alias mp-down='mp down'
alias mp-r='mp-up --force-recreate'