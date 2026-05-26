## Копируем репозитории с кодом

Предполагается что репозитории данного проекта (config, back) будут находится в одной папке.

Создаем общую папку `mp` и клонируем в нее репозитории:

```bash
git clone git@github.com:lucard17/mp-config.git config
```

```bash
git clone git@github.com:lucard17/wb-plus-back.git back
```

```bash
git clone git@github.com:lucard17/wb-plus-back.git front
```

## Создаем docker сети проекта

```bash
docker network create --driver=bridge mp-api-net --subnet=178.20.0.0/16
```

## Конфигурация проекта

Конфигурация проекта разделена на несколько частей. Для этого используется набор довольно похожих compose файлов.
#### compose.main.yaml - отвечает за работу ведущего экземпляра приложения.
в него входят:
- m-nats-listeners - контейнер отвечающий за взаимодействия с nats:
    - serversServiceProxyController - получение массива имен серверов
    - usersServiceProxyController - работа с пользователями (добавление пользователей, удаление пользователей, создание клиентов через (clientsService))
- api
- ss-jobs - сервис создания гугл таблиц
- front - панель для менедженов

#### compose.instance.yaml - отвечает за работу приложения с конкретными клиентами.
в него входят:
- i-clients-migrations - контейнер отвечающий за миграции (main, wb, ozon) + миграции датасетов
- i-clients-listeners - контейнер отвечающий за
  - clientsService - работа с клиентами (получение данных, создание новых)
  - clientsWbCabinetsService - получение данных о связи (client_id, sid)
  - wbTokensService - работа с токенами wb через api (добавление токенов, удаление токенов)
  - ozonApiKeysService - работа с токенами ozon через api (добавление токенов, удаление токенов)
- i-datasets-listeners - контейнер отвечающий за получение данных датасетов конкретного клиента
- i-nats-listeners - контейнер отвечающий за остальные взаимодействия с nats
  - spreadsheetsService - работа с таблицами (api, ss-jobs)
  - ssDatasetsService - работа с датасетами (api, ss-jobs)
  - ssSheetsValuesModel - получение данных листов клиентских таблиц (телеграм бот)
  - ssRequestsService - работа с запросами на обновление клиентских таблиц (api)
  - serverInfoService - получение информации о сервере (при создании клиента, при трансфере данных клиента)
- c-nats-listeners - контейнер с сервисом управляющим support ролями

#### compose.wb-positions-parser.yaml - контейнер с парсером позиций wb
содержит сам парсер и сервис принимающий запросы на парсинг и выдающий позиции по запросу

#### compose.dt.yaml - контейнер для сервиса по переносу данных и трансферу клиентов между серверами
разворачиватеся в host сети сервера, будет находиться на отдельном сервере.
запуск трансфера либо вручную либо будет осуществляться через nats

#### compose.logs.yaml - контейнер с promtail и cadvicor

```sh
sudo nano /etc/profile.d/mp-aliases.sh
```

```sh
alias mp-back='cd /var/mp/back/'
alias mp-back-pull='mp-back && git pull --rebase --prune'

alias mp-config='cd /var/mp/config/'
alias mp-config-pull='mp-config && git pull --rebase --prune'

alias mp-m='mp-config && docker compose --env-file .env -f compose.main.yaml'
alias mp-m-r='mp-m up -d --build --force-recreate'

alias mp-i='mp-config && docker compose --env-file .env -f compose.instance.yaml'
alias mp-i-r='mp-i up -d --build --force-recreate'

alias mp-cli='mp-i exec -it cli'

alias wb-clusters-parser='mp-config && docker compose --env-file .env -f compose.wb-clusters-parser.yaml'

alias wb-positions-parser='mp-config && docker compose --env-file .env -f compose.wb-positions-parser.yaml'

alias mp-logs='mp-config && docker compose --env-file .env -f compose.logs.yaml'

alias mp-dt='mp-config && docker compose --env-file .env -f compose.dt.yaml'
alias mp-dt-r='mp-dt up -d --build --force-recreate'

alias mp-front='mp-config && docker compose --env-file .env -f compose.front.yaml'
```

```sh
sudo chmod +x /etc/profile.d/mp-aliases.sh
```

```sh
source /etc/profile.d/mp-aliases.sh
```

## Логгирование

Для передачи логов используется promtail

Для его корректной работы нужно насторить docker-engine

```sh
vim /etc/docker/daemon.json
```

```json
{
  "dns": ["8.8.8.8", "1.1.1.1"],
  "log-driver": "json-file",
  "log-opts": {
    "labels-regex": "^.+"
  }
}
```

Для запуска контейнеров с логами

```sh
mp-logs up -d
```