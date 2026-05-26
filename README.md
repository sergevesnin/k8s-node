kubectl create secret -n sl-101 docker-registry regcred     --docker-server=repo-docker.btlz-api.ru     --docker-username=develop     --docker-password=     --docker-email=svesnin@gmail.com

Migration job
kubectl apply -f migration.yaml

install REDIS with PV

Добавление клиента
node cli proxy:clients createClient --id 1 --server sl-100

# Инициализировать клиента (создаст схему, пользователя, права)

node cli service:clientsMigrations init --client-id 1

# Применить миграции для клиента

node cli service:clientsMigrations latest --type main --client-id 1

# Структура репозитория
files - копия mp-config

nats- Helm chart for NATS

pgbouncer - Helm chart for PgBouncer

redis - Helm chart for redis

sl-front- Umbrella chart fronted app

sl-instance Umbrella chart instance app

sl-main Umbrella chart main app


# 