alias mp="docker compose --env-file $MP_DIR/config/.env -f $MP_DIR/config/compose.yaml --profile sl-instance"
alias mp-cli='mp exec -it cli'
alias mp-up='mp up -d --build'
alias mp-down='mp down'
alias mp-r='mp-up --force-recreate'

BASE_CONTAINERS='redis cli migrations'
LISTENERS_CONTAINERS='i-server-info i-clients-listeners i-clients-migrations i-datasets-listeners i-nats-listeners c-nats-listeners i-support-listeners i-wb-unit-calc-worker'
SERVICES_CONTAINERS='data-loader wb-loader ozon-loader ss-updater ss-loader data-processor currencies-rates-parser support-jobs'
HEARTBEAT_CONTAINERS='i-server-heartbeat'

alias mp-base-up="mp-up $BASE_CONTAINERS"
alias mp-listeners-up="mp-up $LISTENERS_CONTAINERS"
alias mp-services-up="mp-up $SERVICES_CONTAINERS"
alias mp-heartbeat-up="mp-up $HEARTBEAT_CONTAINERS"

alias mp-base-down="mp-down $BASE_CONTAINERS"
alias mp-listeners-down="mp-down $LISTENERS_CONTAINERS"
alias mp-services-down="mp-down $SERVICES_CONTAINERS"
alias mp-heartbeat-down="mp-down $HEARTBEAT_CONTAINERS"
