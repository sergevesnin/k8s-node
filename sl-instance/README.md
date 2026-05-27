Search...
No results
qqq
Aa
dddf 
Analize chart sl-instance

Thought for 2.8s



Continue viewed the repository map
Continue read sl-instance/Chart.yaml
Continue read sl-instance/values.yaml
Continue read sl-instance/templates/global-secret.yml
Continue read sl-instance/templates/global-configmap.yaml
Continue read sl-instance/values.dev.yaml
Continue read sl-instance/values.qa.yaml
Continue read sl-instance/values.prod.yaml
Continue read sl-instance/aes_crypt.sh
Continue listed files in sl-instance/files
Thought for 2.8s



Continue read sl-instance/.helmignore
Thought for 2.3s



Continue listed files in sl-instance/charts/library/templates
Continue read sl-instance/charts/library/templates/_helpers.tpl
Continue read sl-instance/charts/library/templates/_deployment.yaml
Continue read sl-instance/charts/library/templates/_service.yaml
Continue read sl-instance/charts/library/templates/_ingress.yaml
Continue read sl-instance/charts/library/templates/_serviceaccount.yaml
Continue read sl-instance/charts/library/templates/_hpa.yaml
Continue read sl-instance/charts/library/templates/_pdb.yml
Thought for 0.5s



Continue read sl-instance/charts/data-loader/templates/deployment.yaml
Continue read sl-instance/charts/data-loader/templates/service.yaml
Continue read sl-instance/charts/data-loader/templates/_helpers.tpl
Continue read sl-instance/charts/ss-loader/templates/deployment.yaml
Thought for 1.8s



Continue read sl-instance/charts/library/Chart.yaml
Thought for 1.7s



Continue read sl-instance/charts/data-loader/values.yaml
Thought for 2.6s



Continue read sl-instance/charts/ozon-loader/values.yaml
Continue read sl-instance/charts/ozon-loader/templates/configmap.yaml
Continue read sl-instance/charts/ss-loader/values.yaml
Continue read sl-instance/charts/i-nats-listeners/values.yaml
Thought for 1.4s



Continue listed files in sl-instance/charts/support-jobs/templates
Continue read sl-instance/charts/support-jobs/templates/deployment.yaml
Thought for 2.0s



Continue searched for "enabled:\s*(true|false)|i-nats-listeners|ss-loader|data-loader|wb-loader"
Thought for 3.1s



Continue read Deploy-app.md
Thought for 55.5s



























Continue searched for "sl-instance/values.yaml|i-nats-listeners.enabled|ss-loader.enabled|data-loader.enabled"
Thought for 7.2s





Continue read sl-instance/jobs/migration.yaml
Thought for 3.9s



Continue read .gitlab-ci.yml
Thought for 0.9s



Continue tried to read sl-instance/files/prod/.env
Thought for 61.5s























Here’s a concise, practical analysis of the Helm umbrella chart sl-instance and its subcharts, with concrete findings and fixes.

What this chart does

sl-instance is an umbrella Helm chart (type: application) that deploys a suite of Node.js microservices using a shared “library” chart for common templates.
A global ConfigMap and a global Secret are rendered at the umbrella level and injected into every subchart via envFrom:
ConfigMap: templates/global-configmap.yaml reads files/prod/.env (KEY=VALUE lines).
Secret: templates/global-secret.yml reads files/prod/secret.yaml (KEY=VALUE lines), base64-encoding the values.
Subcharts (e.g., data-loader, ss-loader, ozon-loader, listeners, etc.) render Deployments/Services/Ingress/HPA/PDB by including templates from charts/library (library.deployment, library.service, etc.).
Release-to-namespace convention: manifests explicitly set namespace: {{ .Release.Name }} so you deploy to a namespace with the same name as the release (GitLab job uses -n "$NAMESPACE" and equalizes release/namespace to e.g. sl-100).
Structure highlights

sl-instance/Chart.yaml defines subcharts as dependencies, each conditioned by .enabled.
sl-instance/templates/global-configmap.yaml and sl-instance/templates/global-secret.yml define global resources shared by all subcharts.
sl-instance/charts/library is a Helm library chart providing:
library.deployment, library.service, library.ingress, library.hpa, library.pdb, library.serviceaccount
These templates parameterize image, probes, resources, env, volumes, and include envFrom with the global configmap and secret.
sl-instance/files/prod/.env is the source for app config; sl-instance/files/prod/secret.yaml.enc contains encrypted secrets (decrypted in CI before render).
GitLab CI (.gitlab-ci.yml) decrypts files/prod/secret.yaml.enc with aes_crypt.sh into files/prod/secret.yaml, then does helm template/upgrade for the umbrella chart.
Key issues and concrete fixes

Subchart enabling is missing at the umbrella level
Chart.yaml uses conditions like i-nats-listeners.enabled, ss-loader.enabled, etc. But I don’t see these flags set in sl-instance/values*.yaml.
Without enabling flags at the umbrella values path, Helm will consider these dependencies disabled (condition evaluates falsey if not present).
Fix: set enabled for each subchart you want deployed in the umbrella values (prod/qa/dev or master values). Example:

Apply
i-nats-listeners:
enabled: true
i-clients-migrations:
enabled: true
ss-loader:
enabled: true
data-loader:
enabled: true
data-processor:
enabled: true
ozon-loader:
enabled: true
support-jobs:
enabled: true
wb-loader:
enabled: true
i-datasets-listeners:
enabled: true
c-nats-listeners:
enabled: true
i-clients-listeners:
enabled: true
cli:
enabled: true
i-server-heartbeat:
enabled: true
i-server-info:
enabled: true
i-support-listeners:
enabled: true
currencies-rates-parser:
enabled: true
ss-updater:
enabled: true
i-wb-unit-calc-worker:
enabled: true
library:
enabled: true
Pod template annotations bug in library.deployment
Problem: checksum annotations are wrapped inside a with .Values.podAnnotations block. If podAnnotations is empty (common), no annotations block is produced and checksum changes won’t trigger rollouts.
Fix: always render annotations and then merge user annotations:

Apply
# ... existing code ...
metadata:
annotations:
checksum/secret: {{ include (print $.Template.BasePath "/global-secret.yml") . | sha256sum }}
checksum/config: {{ include (print $.Template.BasePath "/global-configmap.yaml") . | sha256sum }}
{{- with .Values.podAnnotations }}
{{- toYaml . | nindent 4 }}
{{- end }}
labels:
{{- include ".Chart.Name.labels" . | nindent 4 }}
# ... existing code ...
Wrong filename in checksum/config include
Problem: library.deployment references "/global-configmap.yml" but the actual file is global-configmap.yaml.
Fix included above (use /global-configmap.yaml).
Global files are hardcoded to prod
Both global templates reference files/prod (ConfigMap: .env; Secret: secret.yaml).
You likely want to parameterize by environment (prod/qa/dev) instead of hardcoding.
Fix: use a value like .Values.global.ENV_NAME (already present) to select folder:

Apply
# ... existing code ...
{{- $env := .Values.global.ENV_NAME | default "prod" -}}
{{- $file := .Files.Get (printf "files/%s/.env" $env) }}
{{- range $line := splitList "\n" $file }}
# ... existing code ...

# ... existing code ...
data:
{{- $env := .Values.global.ENV_NAME | default "prod" -}}
{{- range .Files.Lines (printf "files/%s/secret.yaml" $env) }}
# ... existing code ...
imagePullSecrets placement and type consistency
library.deployment expects .Values.global.imagePullSecrets to be a list of objects with name: fields and renders via toYaml.
sl-instance/values.yaml defines: global.imagePullSecrets:
name: regcred That’s correct.
sl-instance/values.prod.yaml has imagePullSecrets: regcred at the root (not global; and not a list). That won’t override the library’s path and will be ignored.
Fix:
Keep imagePullSecrets only under global, as a list of { name: ... }, and remove/ignore the root-level one to avoid confusion.
Namespace handling
All manifests hardcode metadata.namespace: {{ .Release.Name }}, and CI sets -n "$NAMESPACE" where release == namespace.
This is workable but not idiomatic; Helm installs into .Release.Namespace regardless. Hardcoding namespace can lead to surprises when release and namespace differ.
Recommendation: rely on the target namespace (remove metadata.namespace from manifests) unless you purposely enforce the “namespace == release name” convention.
Migration job is not templatized and is outside Helm
sl-instance/jobs/migration.yaml is a static manifest with hardcoded namespace, image tag, PG_HOST, etc., and not part of the chart’s templates tree.
Recommendation:
Move it under sl-instance/templates/migration.yaml and templatize name, namespace, image, env, and database host.
Optionally turn it into a Helm hook (pre-upgrade/post-install) if migrations should run on deploy. Or keep it opt-in via a values flag.
library chart condition
The umbrella Chart.yaml sets a condition: library.enabled.
Since all subcharts include templates from library.*, disabling the library would break renders. Either:
Always set library.enabled: true (see point 1), or
Remove the condition to make library always present.
Per-service images vs global image
library.deployment uses .Values.global.image.repository/tag for all services.
If that’s intended (single universal image with different commands/args), fine.
If you need per-service images, add overrides to each subchart values and adapt library.deployment to fall back to global only when the per-service image is unset.
Minor nits
charts/library/templates/_helpers.tpl defines "common.*" helpers that aren’t used by the library includes; you can remove or align naming to avoid confusion.
Service port name is “int-api” while container port name is “local”; not harmful (targetPort uses numeric value), but you could align naming for clarity.
Operational notes

Secrets: The CI decrypts files/prod/secret.yaml.enc into files/prod/secret.yaml using aes_crypt.sh and AES_KEY; that matches the Secret template’s expectation.
.env content: Ensure the file uses KEY=VALUE (no quotes in keys; values with quotes/spaces are fine because the template quotes them). Lines with multiple = will split at the first =.
Ordering: Some services (e.g., data-loader/ozon-loader) mount a “wbloader” ConfigMap. It’s created by ozon-loader and/or wb-loader subcharts. Since all resources are in the same release/namespace, creation order at apply-time is generally okay; still, if you ever see mount timing issues, consider merging that config into the global ConfigMap or creating a separate dedicated chart for shared config.
Would you like me to prepare a small MR that:

Fixes the checksum/annotations and filename in library.deployment,
Adds a default enabled: true set for the subcharts you want,
Adds environment selection for files/,
And templatizes the migration Job?









