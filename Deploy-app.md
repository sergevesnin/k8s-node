# Этот документ  покрывает полный жизненный цикл: от локальной разработки до production-деплоя через GitLab CI/CD с Helm.

```
Документация по запуску приложения в Kubernetes через GitLab CI/CD и Helm
```
## 1. Архитектура приложения

- **Микросервисы**: Node.js (несколько независимых сервисов)
- **База данных**: PostgreSQL
- **Кэш/брокер сообщений**: Redis
- **Брокер сообщений**: NATS
- **Оркестрация**: Kubernetes
- **Развертывание**: Helm charts
- **CI/CD**: GitLab CI/CD

## 2. Предварительные требования

### 2.1. Инфраструктурные
- Кластер Kubernetes (версия 1.24+)
- Установленный `kubectl` и `helm` (на CI-раннере)
- GitLab Runner с поддержкой Docker executor или Kubernetes executor
- Доступ к container registry (GitLab Container Registry или внешний)

### 2.2. Доступы и секреты
- `KUBECONFIG` для доступа к кластеру (сохранён в переменных GitLab CI/CD)
- `REGISTRY_USER` и `REGISTRY_PASSWORD` для push/pull образов
- Пароли/токены для PostgreSQL, Redis, NATS (хранятся в Kubernetes Secrets)

## 3. Структура репозитория
```
Timeweb Cloud Gateway (облачный шлюз)
    ↓
Kubernetes Cluster (sw-master-1 10.0.2.4/24, nodes - sw-node-1, sw-node-2, sw-node-3, sw-node-4, sw-node-5, sw-node-6, sw-node-7  )
├── SW Frontend Pods (Next.js) x3-10
├── SW Backend instance Pods (NestJS) x3-20
├── SW Backend main Pods (NestJS) x3-20
├── NATS StatefulSet x3 (опционально в K8s)
├── Redis StatefulSet x3 (опционально в K8s)
└── PostgreSQL (ВНEШНИЙ кластер, НЕ в K8s, 10.0.2.30, 10.0.2.31) ✅
    └── Opensearch (ВНЕШНИЙ, 10.0.2.18:5601)  
    └── ClickHouse (ВНЕШНИЙ, планируется) 

```

## 4. Структура umbrella charts
```diff
sl-instance
├──  files
 └── dev
+  └── .env
 └── prod
+  └── .env
 └── qa
+  └── .env
├── jobs
+    └── migration.yml
├── templates
+ └── global-configmap.yaml
+ └── global-secret.yaml
+├── values.dev.yaml
+├── values.prod.yaml
+├── values.qa.yaml
+├── Chart.yaml
├── charts
 ├── cli
 ├── currencies-rates-parser
 ├── data-loader
 ├── data-processor
 ├── i-clients-listeners
 ├── i-clients-migrations
 ├── i--datasets-listeners
 ├── i-nats-listeners
 ├── i-server-heartbeat
 ├── i-server-info
 ├── i-support-listeners
 ├── i-wb-unit-calc-worker
 ├── ozon-loader
 ├── ss-loader
 ├── ss-updater
 ├── support-jobs
 ├── wb-loader
 ├── library
 ├── c-nats-listeners
+  ├── Chart,yaml
+  ├── values.yaml
   └── templates
+    ├── _helpers.tpl
+    ├── deployment.yaml
+    ├── hpa.yaml
+    ├── ingress.yaml
+    ├── pdb.yaml
+    ├── service.yaml
+    └── serviceaccount.yaml
```

```markdown
Umberella chart включает в себя чарты для микросервисов и имеет свои values - values.prod.yaml 
values.dev.yaml и values.qa.yaml. Folder files содержит  переменные и сикреты, общие для всех микросервисов.

``` 

# 4.1 Global Helm chart 
```markdown


Global chart для обертывающей umbrella
Chart.yaml установлены ms ( микросервисы) как  зависимости , могут отключатся 
apiVersion: v2
name: sl-instance
description: A Helm chart for Kubernetes

# A chart can be either an 'application' or a 'library' chart.
#
# Application charts are a collection of templates that can be packaged into versioned archives
# to be deployed.
#
# Library charts provide useful utilities or functions for the chart developer. They're included as
# a dependency of application charts to inject those utilities and functions into the rendering
# pipeline. Library charts do not define any templates and therefore cannot be deployed.
type: application

# This is the chart version. This version number should be incremented each time you make changes
# to the chart and its templates, including the app version.
# Versions are expected to follow Semantic Versioning (https://semver.org/)
version: 0.1.0

# This is the version number of the application being deployed. This version number should be
# incremented each time you make changes to the application. Versions are not expected to
# follow Semantic Versioning. They should reflect the version the application is using.
# It is recommended to use it with quotes.
appVersion: "1.16.0"
dependencies:
- name: i-nats-listeners
  condition: i-nats-listeners.enables
- name: i-clients-migrations
  condition: i-clients-migrations.enavled
- name: ss-loader
  condition: ss-loader.enabled
- name: data-loader
  condition: data-loader.enabled
- name: data-processor
  condition: data-processor.enabled
- name: ozon-loader
  condition: ozon-loader.enabled
- name: support-jobs
  condition: support-jobs.enabled
- name: wb-loader
  condition: wb-loader.enabled
- name: i-datasets-listeners
  condition: i-datasets-listeners.enabled
- name: c-nats-listeners
  condition: c-nats-listeners.enabled
- name: i-clients-listeners
  condition: i-clients-listeners.enabled
- name: cli
  condition: cli.enabled
- name: i-server-heartbeat
  condition: i-server-heartbeat.enabled
- name: i-server-info
  condition: i-server-info.enabled
- name: i-support-listeners
  condition: i-support-listeners.enabled
- name: currencies-rates-parser
  condition: currencies-rates-parser.enabled
- name: ss-updater
  condition: ss-updater.enabled
- name: i-wb-unit-calc-worker
  condition: i-wb-unit-calc-worker.enabled
- name: library
  condition: library.enabled
  
  values.prod.yaml values.qa.yaml, values.dev.yaml
Описаны переменные, общие для всех мс. У нас репозиторий и таг имаджа 
- global:
  ENV_TYPE: prod
  namespace: sl-$SERVER_NAME
  imagePullSecrets: regcred

# Default values for back.
# This is a YAML-formatted file.
# Declare variables to be passed into your templates.

# This will set the replicaset count more information can be found here: https://kubernetes.io/docs/concepts/workloads/controllers/replicaset/
# This sets the container image more information can be found here: https://kubernetes.io/docs/concepts/containers/images/
image:
repository: repo-docker.btlz-api.ru/repository/back/back
# This sets the pull policy for images.
pullPolicy: IfNotPresent
# Overrides the image tag whose default is the chart appVersion.
tag: "656"

# This is for the secretes for pulling an image from a private repository more information can be found here: https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/

```
# 4.2 пример Helm charts для ms
```diff
├── c-nats-listeners
+  ├── Chart,yaml
+  ├── values.yaml
   └── templates
+    ├── _helpers.tpl
+    ├── deployment.yaml
+    ├── hpa.yaml
+    ├── ingress.yaml
+    ├── pdb.yaml
+    ├── service.yaml
+    └── serviceaccount.yaml
  
values.yaml - переменные характерные для конткретного ms
enabled: true
# Default values for c-nats-listeners.
# This is a YAML-formatted file.
# Declare variables to be passed into your templates.

# This will set the replicaset count more information can be found here: https://kubernetes.io/docs/concepts/workloads/controllers/replicaset/
replicaCount: 1


command:
- "/bin/sh"
  args:
- "-c"
- "node ./src/natsListeners/cNatsListeners.js"
  env:
- name: NATS_SERVERS
  value: nats://nats.nats:4222
- name: NATS_JETSTREAM_SERVERS
  value: nats://nats.nats:4222
- name: APPLICATION_NAME
  value: c-nats-listeners

# This sets the container image more information can be found here: https://kubernetes.io/docs/concepts/containers/images/
#image:
#  repository: nginx
# This sets the pull policy for images.
#  pullPolicy: IfNotPresent
# Overrides the image tag whose default is the chart appVersion.
#  tag: ""

# This is for the secretes for pulling an image from a private repository more information can be found here: https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/
#imagePullSecrets: []
# This is to override the chart name.
nameOverride: "c-nats-listeners"
fullnameOverride: "c-nats-listeners"

# This section builds out the service account more information can be found here: https://kubernetes.io/docs/concepts/security/service-accounts/
serviceAccount:
# Specifies whether a service account should be created
create: false
# Automatically mount a ServiceAccount's API credentials?
automount: false
# Annotations to add to the service account
annotations: {}
# The name of the service account to use.
# If not set and create is true, a name is generated using the fullname template
name: ""

# This is for setting Kubernetes Annotations to a Pod.
# For more information checkout: https://kubernetes.io/docs/concepts/overview/working-with-objects/annotations/
podAnnotations: {}
# This is for setting Kubernetes Labels to a Pod.
# For more information checkout: https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/
podLabels: {}

podSecurityContext: {}
# fsGroup: 2000

securityContext: {}
# capabilities:
#   drop:
#   - ALL
# readOnlyRootFilesystem: true
# runAsNonRoot: true
# runAsUser: 1000

# This is for setting up a service more information can be found here: https://kubernetes.io/docs/concepts/services-networking/service/
service:
enabled: false
# This sets the service type more information can be found here: https://kubernetes.io/docs/concepts/services-networking/service/#publishing-services-service-types
type: ClusterIP
# This sets the ports more information can be found here: https://kubernetes.io/docs/concepts/services-networking/service/#field-spec-ports
port: 5100

# This block is for setting up the ingress for more information can be found here: https://kubernetes.io/docs/concepts/services-networking/ingress/
ingress:
enabled: false
className: ""
annotations: {}
# kubernetes.io/ingress.class: nginx
# kubernetes.io/tls-acme: "true"
hosts:
- host: chart-example.local
paths:
- path: /
pathType: ImplementationSpecific
tls: []
#  - secretName: chart-example-tls
#    hosts:
#      - chart-example.local

resources:
# We usually recommend not to specify default resources and to leave this as a conscious
# choice for the user. This also increases chances charts run on environments with little
# resources, such as Minikube. If you do want to specify resources, uncomment the following
# lines, adjust them as necessary, and remove the curly braces after 'resources:'.
limits:
cpu: 500m
memory: 512Mi
requests:
cpu: 200m
memory: 128Mi

# This is to setup the liveness and readiness probes more information can be found here: https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/
livenessProbe:
exec:
command:
- node
- -e
- process.exit(0)
initialDelaySeconds: 30
periodSeconds: 10
readinessProbe:
exec:
command:
- node
- -e
- process.exit(0)
initialDelaySeconds: 5
periodSeconds: 5


#  httpGet:
#    path: /
#    port: http
#  httpGet:
#    path: /
#    port: http



# This section is for setting up autoscaling more information can be found here: https://kubernetes.io/docs/concepts/workloads/autoscaling/
autoscaling:
enabled: true
minReplicas: 1
maxReplicas: 10
targetCPUUtilizationPercentage: 80
targetMemoryUtilizationPercentage: 80


podDisruptionBudget:
enabled: true
# Specify either minAvailable or maxUnavailable, not both
minAvailable: 1        # can be number or percentage (e.g., "50%")
# maxUnavailable: 5    # alternative to minAvailable
# Additional volumes on the output Deployment definition.
volumes: []
# - name: foo
#   secret:
#     secretName: mysecret
#     optional: false

# Additional volumeMounts on the output Deployment definition.
volumeMounts: []
# - name: foo
#   mountPath: "/etc/foo"
#   readOnly: true

nodeSelector: {}

tolerations: []

affinity: {}

templates - содержит ссылки на шаблоны, размещенные в зависимоcти library, те одинаковые для всех ms.

``` 

## 5. GitLab CI/CD pipeline (.gitlab-ci.yml)

```
---
spec:
  inputs:
    profile:
      description: 'sl-instance, sl-main, mp-front'
      type: string
      default: 'sl-instance'
    release:
      description: 'namespace, release, SERVER_NAME'
      type: string
      default: 'sl-100'
    database:
      description: 'database, POSTGRES_HOST'
      type: string
      default: '10.0.2.30'
    namespace:
      description: 'sl-xxx, SERVER_NAME'
      type: string
      default: 'sl-100'      
---


variables:
  ANSIBLE_FORCE_COLOR: "true"
  RELEASE: $[[ inputs.release ]]
  PG_HOST:  $[[ inputs.database ]]
  PROFILE: $[[ inputs.profile ]]
  NAMESPACE: $[[ inputs.namespace ]]
workflow:
  rules:
    # Разрешить запуск только через веб-интерфейс или API
    - if: $CI_PIPELINE_SOURCE == "web" || $CI_PIPELINE_SOURCE == "api"
      when: always
    # Запретить все остальные источники (push, merge_request_event, schedule, и т.д.)
    - when: never


 
stages:
  - deploy

deploy-job:  
  stage: deploy
 # image: 
 #   name: dtzar/helm-kubectl # Use a container image that has kubectl installed
 #   entrypoint: [""]
  script:
    - sed -i  "s/SERVER_NAME/SERVER_NAME=${RELEASE}/g" ${PROFILE}/files/prod/.env
    - sed -i  "s/PG_HOST/PG_HOST=${PG_HOST}/g" ${PROFILE}/files/prod/.env    
    - cat ${PROFILE}/files/prod/.env
    - ls -al
    - echo "Current kubectl context:"
    - kubectl get namespace
    - kubectl get pods -n $NAMESPACE -o custom-columns=\
       NAME:.metadata.name,\
       NAMESPACE:.metadata.namespace,\
       CONTAINER:.spec.containers[*].name,\
       CPU_REQ:.spec.containers[*].resources.requests.cpu,\
       MEM_REQ:.spec.containers[*].resources.requests.memory,\
       CPU_LIM:.spec.containers[*].resources.limits.cpu,\
       MEM_LIM:.spec.containers[*].resources.limits.memory
#    - kubectl describe pods -A


#  - export KUBECONFIG=$KUBECONFIG
# Select the correct cluster context
    - helm lint "$PROFILE"/ 
    - helm template "$RELEASE"  "$PROFILE"/
    - helm upgrade --install  "$RELEASE" "$PROFILE"/ -n "$NAMESPACE"  --create-namespace
    - helm ls -A --debug -d 
    - kubectl    get pods -o wide -n "$NAMESPACE"
```
## 6. Переменные GitLab CI/CD (Settings → CI/CD → Variables)
```markdown
| Имя переменной        | Описание                  | Защищенная |
|-----------------------|---------------------------|------------|
| KUBECONFIG            | файл K8s                  |   да       |
| CI_REGISTRY           | Container Registry        |   да       |
| CI_REGISTRY_USER      | Пользователь для registry |   да       |
| CI_REGISTRY_PASSWORD  | Пароль/Токен              |   да       |
```
## 7. Конфигурация окружений
```markdown


Для разных окружений используйте файлы в global helm/values:

values.dev.yaml — разработка, минимальные ресурсы

values.st.yaml — предпродакшн, реплики=1-2

values.prod.yaml — продакшн, реплики=3+, persistence=true

Пример helm/values.prod.yaml:

yaml
infrastructure:
postgresql:
primary:
persistence:
size: 100Gi
redis:
master:
persistence:
size: 50Gi

Параметры приложений и сикреты для разных  окружений определяются в файлах
sl-instance
├──  files
└── dev
+  └── .env
+  └── secret
└── prod
+  └── .env
+  └── secret
└── qa
+  └── .env
+  └── secret
``` 

## 8. Безопасность
Все секреты передаются через envFrom.secretRef

Создайте Kubernetes Secret перед деплоем или используйте helm secrets (плагин)

В GitLab CI переменные типа Variable с флагом Protected и Masked

Пример создания Secret вручную:

## 9. Устранение неполадок
    Проблема	Решение
    Образ не загружается в registry	Проверьте CI_REGISTRY_USER и CI_REGISTRY_PASSWORD, права на проект
    Helm не видит кластер	Убедитесь, что переменная KUBECONFIG корректна и не истекла
    Микросервис не соединяется с PostgreSQL	Проверьте имена сервисов: <chart>-postgresql, используйте nslookup
    NATS connection refused	Убедитесь, что NATS StatefulSet запущен, проверьте порт 4222
    Out of memory	Настройте resources.limits.memory в values.yaml

## 10. Мониторинг и логи (опционально)
    Рекомендуется добавить в Helm-чарты:

Prometheus + Grafana (kube-prometheus-stack)

Opensearch + fluentbit для сбора логов

Tempo или Jaeger для трассировки (если микросервисы отправляют трассы)

## 11. Заключение
Данная конфигурация обеспечивает:

Автоматическую сборку и деплой при каждом изменении кода

Изолированные окружения для веток (myapp-main, myapp-develop)

Использование проверенных Helm-чартов для БД и брокеров

Простое масштабирование через изменение values

Для расширения добавьте в pipeline этапы линтинга, unit-тестов, интеграционных тестов с PostgreSQL/Redis/NATS в Kubernetes.