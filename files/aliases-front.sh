alias mp-front-dir='cd /var/mp/front/'
alias mp-front-pull='mp-front-dir && git pull --rebase --prune'
alias mp-front="docker compose --env-file $MP_DIR/config/.env -f $MP_DIR/config/compose.front.yaml"
