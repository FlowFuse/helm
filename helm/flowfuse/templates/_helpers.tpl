{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "forge.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "forge.labels" -}}
helm.sh/chart: {{ include "forge.chart" . }}
{{ include "forge.commonSelectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/* 
Common Selector Labels
*/}}
{{- define "forge.commonSelectorLabels" -}}
app.kubernetes.io/name: "flowforge"
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Forge Selector labels
*/}}
{{- define "forge.forgeSelectorLabels" -}}
{{/*
{{ include "forge.commonSelectorLabels" . }}
app.kubernetes.io/component: "forge"
*/}}
app: flowforge
{{- end }}

{{/*
Broker Selector labels
*/}}

{{- define "forge.brokerSelectorLabels" -}}
{{/*
{{ include "forge.commonSelectorLabels" . }}
app.kubernetes.io/component: "broker"
*/}}
apps.emqx.io/db-role: core
apps.emqx.io/instance: emqx
apps.emqx.io/managed-by: emqx-operator
{{- end }}

{{/*
FileStore Selector labels
*/}}
{{- define "forge.fileStoreSelectorLabels" -}}
{{/*
{{ include "forge.commonSelectorLabels" . }}
app.kubernetes.io/component: "file-server"
*/}}
app: flowforge-file
{{- end }}

{{/*
emqx-exporter Selector labels
*/}}
{{- define "forge.emqxExporterSelectorLabels" -}}
{{ include "forge.commonSelectorLabels" . }}
app.kubernetes.io/component: "emqx-exporter"
{{- end -}}

{{/*
Get the postgresql secret object name.
*/}}
{{- define "forge.secretName" -}}
{{- if .Values.postgresql.auth.existingSecret -}}
    {{- tpl .Values.postgresql.auth.existingSecret $ -}}
{{- else -}}
    {{- printf "%s-%s" (tpl .Release.Name .) "postgresql" -}}
{{- end -}}
{{- end -}}

{{/*
Get the flowfuse secret object name.
*/}}
{{- define "forge.applicationSecretName" -}}
{{- if .Values.postgresql.auth.existingSecret -}}
    {{- tpl .Values.postgresql.auth.existingSecret $ -}}
{{- else -}}
    {{- printf "flowfuse-secrets" -}}
{{- end -}}
{{- end -}}

{{/*
Get the database host name.
*/}}
{{- define "forge.databaseHost" -}}
{{- if not .Values.postgresql.host -}}
    {{- printf "%s-%s" .Release.Name "postgresql" }}
{{- else -}}
    {{- .Values.postgresql.host }}
{{- end -}}
{{- end -}}

{{/*
Get the secret object name with smtp password.
*/}}
{{- define "forge.smtpSecretName" -}}
{{- if and .Values.forge.email .Values.forge.email.smtp .Values.forge.email.smtp.existingSecret -}}
    {{- tpl .Values.forge.email.smtp.existingSecret $ -}}
{{- else -}}
    {{- printf "flowfuse-secrets" -}}
{{- end -}}
{{- end -}}

{{/*
Define if secret object should be created

Note: The value for key .Values.postgresql.auth.existingSecret is inherited from sub-chart.
*/}}

{{- define "forge.createSecret" -}}
{{- if not (and .Values.postgresql.auth.existingSecret
    (not (and .Values.forge.email ((and .Values.forge.email.smtp (not .Values.forge.email.smtp.existingSecret)))))
    (not ((.Values.forge.assistant).enabled))
    (not ((.Values.forge.expert).enabled))
    (not (include "forge.teamBrokerApiUsesCustomKey" .))) -}}
true
{{- else -}}
false
{{- end -}}
{{- end -}}

{{/*
Get the secret object name with assistant token.
*/}}
{{- define "forge.assistantSecretName" -}}
{{- if (.Values.forge.assistant).enabled -}}
    {{- printf "flowfuse-secrets" -}}
{{- end -}}
{{- end -}}

{{/*
Create SMTP password 
*/}}
{{- define "forge.smtpPassword" -}}
{{- if and ( hasKey .Values.forge "email" ) (hasKey .Values.forge.email "smtp") .Values.forge.email.smtp.password -}}
smtp-password: {{ .Values.forge.email.smtp.password | b64enc | quote}}
{{- end -}}
{{- end -}}

{{/*
Create PostgreSQL passwords
*/}}
{{- define "forge.postgresqlPasswords" -}}
{{- if not .Values.postgresql.auth.existingSecret -}}
password: {{ .Values.postgresql.auth.password | b64enc | quote }}
postgres-password: {{ .Values.postgresql.auth.postgresPassword | b64enc | quote }}
{{- end -}}
{{- end -}}

{{/*
Create assistant token
*/}}
{{/*
{{- define "forge.assistantToken" -}}
{{- if ((.Values.forge.assistant).service).token -}}
token: {{ .Values.forge.assistant.service.token | b64enc | quote }}
{{- end -}}
{{- end -}}
*/}}
{{- define "forge.assistantToken" -}}
{{- if (.Values.forge.assistant).enabled -}}
{{- $token := required "A valid .Values.forge.assistant.service.token is required!" ((.Values.forge.assistant).service).token -}}
token: {{ $token | b64enc | quote }}
{{- end -}}
{{- end -}}

{{/*
Get the secret object name with expert token.
*/}}
{{- define "forge.expertSecretName" -}}
{{- if (.Values.forge.expert).enabled -}}
    {{- printf "flowfuse-secrets" -}}
{{- end -}}
{{- end -}}

{{/*
Create expert token
*/}}
{{- define "forge.expertToken" -}}
{{- if (.Values.forge.expert).enabled -}}
{{- $token := required "A valid .Values.forge.expert.service.token is required!" ((.Values.forge.expert).service).token -}}
expertToken: {{ $token | b64enc | quote }}
{{- end -}}
{{- end -}}

{{/*
Configure broker domain
*/}}
{{- define "forge.brokerDomain" -}}
{{- if (((.Values.forge).broker).hostname) -}}
    {{ .Values.forge.broker.hostname }}
{{- else -}}
    {{ printf "%s.%s" "mqtt" .Values.forge.domain }}
{{- end -}}
{{- end -}}

{{/*
Team Broker default Hostname
*/}}
{{- define "forge.teamBrokerHost" -}}
{{- if (.Values.broker).hostname  -}}
    {{ .Values.broker.hostname }}
{{- else -}}
    {{ printf "%s.%s" "broker" .Values.forge.domain }}
{{- end -}}
{{- end -}}

{{/*
Configure emqx bootstrap api secret
*/}}
{{- define "emqx.bootstrapApiKeySecret" -}}
{{- $secretName := "emqx-config-secrets" }}
{{- $existingSecret := (lookup "v1" "Secret" .Release.Namespace $secretName) | default dict }}
{{- if and $existingSecret.data (hasKey $existingSecret.data "api_key_secret") }}
{{- printf $existingSecret.data.api_key_secret | b64dec }}
{{- else }}
{{- randAlphaNum 32 -}}
{{- end }}
{{- end }}

{{/*
Generate NPM registry admin password if not provided
*/}}
{{- define "forge.npmRegistryAdminPassword" -}}
{{- if and (hasKey .Values.forge "npmRegistry") (hasKey .Values.forge.npmRegistry "admin") (hasKey .Values.forge.npmRegistry.admin "password") }}
{{- .Values.forge.npmRegistry.admin.password }}
{{- else }}
{{- $seed := printf "%s-%s-%s" .Release.Name .Release.Namespace "npm-registry-secret" }}
{{- sha256sum $seed | trunc 25 }}
{{- end }}
{{- end -}}

{{/*
Check if cert-manager is enabled by detecting cert-manager annotations in ingress.annotations
Usage: {{ if include "forge.certManagerEnabled" . }}
*/}}
{{- define "forge.certManagerEnabled" -}}
{{- $certManagerDetected := false -}}
{{- if .Values.ingress.certManagerIssuer -}}
  {{- $certManagerDetected = true -}}
{{- else if .Values.ingress.annotations -}}
  {{- range $key, $value := .Values.ingress.annotations -}}
    {{- if hasPrefix "cert-manager.io/" $key -}}
      {{- $certManagerDetected = true -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- if $certManagerDetected -}}
true
{{- end -}}
{{- end -}}

{{/*
Check if cert-manager is enabled by detecting cert-manager annotations in broker ingress annotations
Usage: {{ if include "forge.brokerCertManagerEnabled" . }}
*/}}
{{- define "forge.brokerCertManagerEnabled" -}}
{{- $certManagerDetected := false -}}
{{- if and .Values.forge.broker.enabled .Values.ingress.certManagerIssuer -}}
  {{- $certManagerDetected = true -}}
{{- else if and .Values.forge.broker.enabled ((.Values.forge.broker).ingress).annotations -}}
  {{- range $key, $value := .Values.forge.broker.ingress.annotations -}}
    {{- if hasPrefix "cert-manager.io/" $key -}}
      {{- $certManagerDetected = true -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- if $certManagerDetected -}}
true
{{- end -}}
{{- end -}}

{{/*
Filter ingress annotations to remove cert-manager.io annotations when certManagerIssuer is set
Usage: {{ include "forge.filteredIngressAnnotations" . }}
*/}}
{{- define "forge.filteredIngressAnnotations" -}}
{{- $filtered := dict -}}
{{- if .Values.ingress.annotations -}}
  {{- range $key, $value := .Values.ingress.annotations -}}
    {{- if not (and $.Values.ingress.certManagerIssuer (hasPrefix "cert-manager.io/" $key)) -}}
      {{- $_ := set $filtered $key $value -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- if $filtered -}}
{{- toYaml $filtered -}}
{{- end -}}
{{- end -}}

{{/*
Filter broker ingress annotations to remove cert-manager.io annotations when certManagerIssuer is set
Usage: {{ include "forge.filteredBrokerIngressAnnotations" . }}
*/}}
{{- define "forge.filteredBrokerIngressAnnotations" -}}
{{- $filtered := dict -}}
{{- if and .Values.forge.broker.enabled ((.Values.forge.broker).ingress).annotations -}}
  {{- range $key, $value := (.Values.forge.broker).ingress.annotations -}}
    {{- if not (and $.Values.ingress.certManagerIssuer (hasPrefix "cert-manager.io/" $key)) -}}
      {{- $_ := set $filtered $key $value -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- if $filtered -}}
{{- toYaml $filtered -}}
{{- end -}}
{{- end -}}

{{/*
Get the valkey host name.
*/}}
{{- define "forge.valkeyHost" -}}
{{- if not .Values.valkey.host -}}
    {{- printf "%s-%s" .Release.Name "valkey" }}
{{- else -}}
    {{- .Values.valkey.host }}
{{- end -}}
{{- end -}}

{{/*
Get the valkey port number.
*/}}
{{- define "forge.valkeyPort" -}}
{{- if not .Values.valkey.host -}}
    6379
{{- else -}}
    {{- .Values.valkey.port }}
{{- end -}}
{{- end -}}

{{/*
Get the name from the release name.
*/}}
{{- define "forge.name" -}}
{{- .Release.Name -}}
{{- end -}}

{{/*
Determine whether the Team Broker API uses a dedicated, user-supplied credential
(forge.broker.teamBroker.api.key + api.secret) instead of the shared EMQX bootstrap key.
Returns "true" only when both api.key and api.secret are provided.
*/}}
{{- define "forge.teamBrokerApiUsesCustomKey" -}}
{{- if and ((.Values.forge.broker.teamBroker).api).key ((.Values.forge.broker.teamBroker).api).secret -}}
true
{{- end -}}
{{- end -}}

{{/*
Resolve the Team Broker API key name. Defaults to the shared EMQX bootstrap API key name
("flowfuse"); when a dedicated credential is supplied, uses forge.broker.teamBroker.api.key.
*/}}
{{- define "forge.teamBrokerApiKey" -}}
{{- if ((.Values.forge.broker.teamBroker).api).key -}}
    {{- .Values.forge.broker.teamBroker.api.key -}}
{{- else -}}
    {{- printf "flowfuse" -}}
{{- end -}}
{{- end -}}

{{/*
Name of the secret the Team Broker API secret is read from.
- Dedicated credential: the chart-managed flowfuse-secrets.
- Shared bootstrap key: broker.existingSecret when provided, else emqx-config-secrets.
*/}}
{{- define "forge.teamBrokerApiSecretName" -}}
{{- if include "forge.teamBrokerApiUsesCustomKey" . -}}
    {{- printf "flowfuse-secrets" -}}
{{- else if .Values.broker.existingSecret -}}
    {{- .Values.broker.existingSecret -}}
{{- else -}}
    {{- printf "emqx-config-secrets" -}}
{{- end -}}
{{- end -}}

{{/*
Data key within the Team Broker API secret holding the secret value.
- Dedicated credential: teamBrokerApiSecret (in flowfuse-secrets).
- Shared bootstrap key: api_key_secret (in the EMQX secret).
*/}}
{{- define "forge.teamBrokerApiSecretKey" -}}
{{- if include "forge.teamBrokerApiUsesCustomKey" . -}}
    {{- printf "teamBrokerApiSecret" -}}
{{- else -}}
    {{- printf "api_key_secret" -}}
{{- end -}}
{{- end -}}

{{/*
Resolve Team Broker API URL: user-provided value, or default to the in-cluster EMQX dashboard service.
*/}}
{{- define "forge.teamBrokerApiUrl" -}}
{{- if ((.Values.forge.broker.teamBroker).api).url -}}
  {{- .Values.forge.broker.teamBroker.api.url -}}
{{- else -}}
  {{- printf "http://emqx-dashboard.%s:18083/api/v5" .Release.Namespace -}}
{{- end -}}
{{- end -}}

{{/*
Render the custom Team Broker API secret into flowfuse-secrets.
Created when a custom credential is supplied; api.key and api.secret are required together.
*/}}
{{- define "forge.teamBrokerApiSecret" -}}
{{- if (.Values.forge.broker.teamBroker).enabled -}}
{{- if or ((.Values.forge.broker.teamBroker).api).key ((.Values.forge.broker.teamBroker).api).secret -}}
{{- $_ := required "A valid .Values.forge.broker.teamBroker.api.key is required when api.secret is set!" ((.Values.forge.broker.teamBroker).api).key -}}
{{- $token := required "A valid .Values.forge.broker.teamBroker.api.secret is required when api.key is set!" ((.Values.forge.broker.teamBroker).api).secret -}}
teamBrokerApiSecret: {{ $token | b64enc | quote }}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Namespace that holds the per-team QuestDB servers
*/}}
{{- define "forge.timeseriesNamespace" -}}
{{- default "flowfuse-timeseries" .Values.forge.timeseries.namespace -}}
{{- end -}}

{{/*
"true" when the chart provisions the per-team QuestDB servers itself, i.e. timeseries
is enabled and no shared server has been configured
*/}}
{{- define "forge.timeseriesKubernetes" -}}
{{- $ts := .Values.forge.timeseries -}}
{{- if and $ts.enabled (not $ts.shared) -}}
true
{{- end -}}
{{- end -}}

{{/*
Platform-wide time-series settings, rendered as the top-level timeseries block of flowforge.yml
*/}}
{{- define "forge.timeseriesSettings" -}}
{{- $ts := .Values.forge.timeseries -}}
{{- $settings := dict "enabled" true "image" $ts.image "defaultTier" $ts.defaultTier "tiers" $ts.tiers -}}
{{- if ($ts.snapshots).enabled }}
{{- $_ := set $settings "snapshots" (dict "enabled" true) }}
{{- end }}
{{- $_ := set $settings "external" (dict "enabled" (($ts.external).enabled | default false) "allowPrivateNetworks" (($ts.external).allowPrivateNetworks | default false)) }}
{{- with $ts.shared }}
{{- $_ := set $settings "shared" . }}
{{- end }}
{{- toYaml $settings -}}
{{- end -}}

{{/*
Kubernetes driver settings for the time-series feature, rendered as driver.options.timeseries
*/}}
{{- define "forge.timeseriesDriverOptions" -}}
{{- $ts := .Values.forge.timeseries -}}
{{- $options := dict "namespace" (include "forge.timeseriesNamespace" .) "domain" (default (printf "ts.%s" .Values.forge.domain) $ts.domain) "instanceNamespace" (default .Values.forge.projectNamespace $ts.instanceNamespace) "forgeNamespace" (default .Release.Namespace $ts.forgeNamespace) -}}
{{- with (default .Values.ingress.className $ts.ingressClassName) }}
{{- $_ := set $options "ingressClass" . }}
{{- end }}
{{- with $ts.ingressAnnotations }}
{{- $_ := set $options "ingressAnnotations" . }}
{{- end }}
{{- with $ts.tlsSecretName }}
{{- $_ := set $options "tlsSecretName" . }}
{{- end }}
{{- with $ts.storageClass }}
{{- $_ := set $options "storageClass" . }}
{{- end }}
{{- with ($ts.snapshots).volumeSnapshotClass }}
{{- $_ := set $options "snapshotClass" . }}
{{- end }}
{{- with $ts.ingressNamespace }}
{{- $_ := set $options "ingressNamespace" . }}
{{- end }}
{{- with $ts.nodeSelector }}
{{- $_ := set $options "nodeSelector" . }}
{{- end }}
{{- with $ts.tolerations }}
{{- $_ := set $options "tolerations" . }}
{{- end }}
{{- toYaml $options -}}
{{- end -}}
